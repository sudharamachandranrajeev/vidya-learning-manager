import 'dart:convert';

import 'package:brahma_core/brahma_core.dart';
import 'package:drift/drift.dart' show BooleanExpressionOperators;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidya/db/database.dart';
import 'package:vidya/domain/book.dart';
import 'package:vidya/domain/curriculum.dart';
import 'package:vidya/domain/lesson.dart';
import 'package:vidya/domain/link_check.dart';
import 'package:vidya/domain/resources.dart';
import 'package:vidya/domain/study_items.dart';

import 'app_harness.dart';
import 'support.dart';

const today = '2026-12-16';

/// A made-up format 4 plan: a course for a job with one detailed lesson.
Map<String, Object?> detailedPlan({String notes = 'Full notes about **booking**.', int version = 4}) => {
  'format': 'vidya-curriculum',
  'version': version,
  'program': {
    'title': 'Clinic clerk',
    'overview': {
      'job': 'Clinic clerk, Band 3',
      'personSpec': ['Books appointments accurately', 'Keeps records confidential'],
      'entryLevel': 'No admin experience needed',
      'hours': 40,
      'schedule': '- Week 1: booking\n- Week 2: records',
      'afterJob': 'Mandatory training in the first month.',
      'ai': true,
    },
  },
  'courses': [
    {
      'title': '1. Booking',
      'topics': [
        {
          'id': 'm1-l1',
          'title': 'Booking appointments',
          'minutes': 60,
          'outcomes': ['Book a routine appointment', 'Explain a cancellation'],
          'details': notes,
          'keyTerms': [
            {'term': 'DNA', 'meaning': 'Did not attend.'},
            {'term': 'Slot', 'meaning': 'A time in a clinic list.'},
          ],
          'example': 'A caller asks to move a booking. **Check** their details first.',
          'ai': true,
          'items': [
            {
              'type': 'article',
              'title': 'Booking guide',
              'url': 'https://www.england.nhs.uk/booking-guide/',
              'source': 'NHS England',
              'section': 'Part 2',
              'cost': 'free',
              'checked': '2026-12-01',
              'required': true,
            },
            {
              'type': 'course',
              'title': 'Paid booking course',
              'url': 'https://example.org/course',
              'cost': '£150',
            },
            {'type': 'article', 'title': 'Unchecked page', 'url': 'https://example.org/page'},
          ],
          'quiz': [
            {'question': 'What is a DNA?', 'answer': 'Did not attend', 'explain': 'From the notes.'},
          ],
        },
      ],
    },
  ],
};

void main() {
  group('format 4 plans', () {
    test('read the overview, the lesson parts and the reference facts', () {
      final p = parseCurriculum(jsonEncode(detailedPlan()));
      final o = p.overview!;
      expect(o.job, 'Clinic clerk, Band 3');
      expect(o.personSpec, hasLength(2));
      expect(o.hours, 40);
      expect(o.ai, isTrue);
      final t = p.courses.single.topics.single;
      expect(t.lesson!.outcomes, ['Book a routine appointment', 'Explain a cancellation']);
      expect(t.lesson!.keyTerms.first, (term: 'DNA', meaning: 'Did not attend.'));
      expect(t.lesson!.example, contains('**Check**'));
      final guide = jsonDecode(t.items[0].content) as Map;
      expect(guide, {'section': 'Part 2', 'access': 'free', 'checked': '2026-12-01'});
      expect(jsonDecode(t.items[1].content), {'access': 'paid', 'price': '£150'});
      expect(t.items[2].content, '');
      // A lesson's notes go to its topic, not into a course study guide.
      expect(p.courses.single.hasGuide, isFalse);
    });

    test('long lesson notes are kept whole; a newer format is refused', () {
      final long = 'word ' * 3000;
      final p = parseCurriculum(jsonEncode(detailedPlan(notes: long)));
      expect(p.courses.single.topics.single.details.length, long.trim().length);
      expect(
        () => parseCurriculum(jsonEncode(detailedPlan(version: curriculumVersion + 1))),
        throwsA(isA<FormatException>()),
      );
    });

    test('a format 3 plan reads as before, with no lesson or overview', () {
      final p = parseCurriculum(
        jsonEncode({
          'format': 'vidya-curriculum',
          'version': 3,
          'program': {'title': 'Old plan'},
          'courses': [
            {
              'title': 'C',
              'topics': [
                {'title': 'T', 'details': 'Notes'},
              ],
            },
          ],
        }),
      );
      expect(p.overview, isNull);
      expect(p.courses.single.topics.single.lesson, isNull);
      expect(p.courses.single.hasGuide, isTrue);
    });

    test('costs: free, a price in pounds, or nothing', () {
      expect(costExtras('Free'), {'access': 'free'});
      expect(costExtras('£1,250.50'), {'access': 'paid', 'price': '£1,250.50'});
      expect(costExtras('free (IHI account needed)'), {'access': 'free', 'price': '(IHI account needed)'});
      expect(costExtras('£165 + VAT'), {'access': 'paid', 'price': '£165 + VAT'});
      expect(costExtras('\$434 exam, \$234 retake'), {'access': 'paid', 'price': '\$434 exam, \$234 retake'});
      expect(costExtras('Paid; see CIPS page (excl. VAT)'), {
        'access': 'paid',
        'price': 'see CIPS page (excl. VAT)',
      });
      expect(costExtras('See Microsoft page'), {'access': 'paid', 'price': 'See Microsoft page'});
      expect(costExtras('cheap'), isEmpty);
      expect(costExtras(null), isEmpty);
    });

    test('the checked library knows official hosts and their subdomains only', () {
      expect(isLibrarySource('https://www.england.nhs.uk/x'), isTrue);
      expect(isLibrarySource('https://portal.e-lfh.org.uk/'), isTrue);
      expect(isLibrarySource('https://www.gov.uk/guidance'), isTrue);
      expect(isLibrarySource('https://notgov.uk/'), isFalse);
      expect(isLibrarySource('https://example.org/'), isFalse);
    });
  });

  group('importing a detailed course', () {
    late LearningBook book;
    late AppDatabase db;
    setUp(() async {
      db = memoryDatabase();
      book = LearningBook(await Store.open(db));
    });
    tearDown(() => db.close());

    Future<Topic> topic() => (db.select(db.learnTopics)..where((t) => t.deleted.not())).getSingle();

    test('keeps the overview and the lesson, and the notes as the topic note', () async {
      final r = await book.importCurriculum(parseCurriculum(jsonEncode(detailedPlan())), today: today);
      final o = await book.overview(r.programId);
      expect(o!.job, 'Clinic clerk, Band 3');
      final t = await topic();
      final l = await book.lesson(t.id);
      expect(l!.keyTerms, hasLength(2));
      final note = await (db.select(db.learnNotes)..where((n) => n.id.equals(t.noteId))).getSingle();
      expect(note.body, contains('Full notes about **booking**.'));
      expect(note.body, isNot(contains('word')));
    });

    test('a plan note the learner never edited follows the plan; an edited one stays', () async {
      await book.importCurriculum(parseCurriculum(jsonEncode(detailedPlan())), today: today);
      await book.importCurriculum(
        parseCurriculum(jsonEncode(detailedPlan(notes: 'Updated notes.'))),
        today: today,
      );
      var t = await topic();
      Future<String> body() async =>
          (await (db.select(db.learnNotes)..where((n) => n.id.equals(t.noteId))).getSingle()).body;
      expect(await body(), contains('Updated notes.'));

      final course = await (db.select(db.learnCourses)).getSingle();
      await book.saveTopicNote(t, course.title, 'My own words.', today: today);
      await book.importCurriculum(parseCurriculum(jsonEncode(detailedPlan(notes: 'Third.'))), today: today);
      t = await topic();
      expect(await body(), 'My own words.');
    });
  });

  group('link check', () {
    late LearningBook book;
    late AppDatabase db;
    setUp(() async {
      db = memoryDatabase();
      book = LearningBook(await Store.open(db));
      await book.importCurriculum(parseCurriculum(jsonEncode(detailedPlan())), today: today);
    });
    tearDown(() => db.close());

    PoliteLimiter noWait() => PoliteLimiter(minGap: Duration.zero, sleep: (_) async {});

    test('titles match when one holds the other or most words agree', () {
      expect(titleMatches('Booking guide', 'Booking guide - NHS England'), isTrue);
      expect(
        titleMatches('The NHS Constitution for England', 'NHS Constitution for England - GOV.UK'),
        isTrue,
      );
      expect(titleMatches('Booking guide', 'Page not found'), isFalse);
      expect(titleMatches('', 'Anything'), isFalse);
    });

    test('checks each link once; a changed page and two failures in a row show', () async {
      final asked = <String>[];
      final progress = <(int, int)>[];
      Future<String> read(String url) async {
        asked.add(url);
        if (url.endsWith('/course')) throw const ResourceError('could not connect');
        if (url.endsWith('/page')) return 'Something else entirely';
        return 'Booking guide | NHS England';
      }

      var r = await book.checkLinks(
        read,
        today: today,
        limiter: noWait(),
        onProgress: (d, t) => progress.add((d, t)),
      );
      expect(asked, hasLength(3));
      expect(progress.last, (3, 3));
      expect(r, (checked: 3, dead: 0, changed: 1));
      var states = await book.linkStates();
      expect(states['https://www.england.nhs.uk/booking-guide/']!.ok, today);
      expect(states['https://example.org/course']!.fails, 1);
      expect(await book.lastLinkCheck(), today);

      r = await book.checkLinks(read, today: '2027-01-20', limiter: noWait());
      expect(r.dead, 1);
      states = await book.linkStates();
      expect(states['https://example.org/course']!.dead, isTrue);
      expect(linkCheckDue('2027-01-20', '2027-02-18'), isFalse);
      expect(linkCheckDue('2027-01-20', '2027-02-19'), isTrue);
      expect(linkCheckDue('', today), isTrue);
    });

    test('the reference line says what is known about a link', () {
      const guide = 'https://www.england.nhs.uk/booking-guide/';
      expect(referenceLine(guide, const {}, const {'checked': '2026-12-01'}), startsWith('Link checked'));
      expect(referenceLine(guide, const {}, const {}), 'UNVERIFIED: link not checked yet');
      expect(
        referenceLine('https://example.org/x', {
          'https://example.org/x': const LinkState(fails: 2, tried: today),
        }, const {}),
        startsWith('Unchecked source · Link not working'),
      );
      expect(
        referenceLine(guide, {guide: const LinkState(ok: today, tried: today, changed: true)}, const {}),
        startsWith('Page changed'),
      );
    });

    test('job adverts and the learner\'s non-web links are not checked', () async {
      final t = await (db.select(db.learnTopics)).getSingle();
      await book.addItem(t.id, 'note', 'My own note');
      final links = await book.courseLinks();
      expect(links.keys, hasLength(3));
      expect(links.keys.every((u) => !isJobAdvert(u)), isTrue);
    });
  });

  group('screens', () {
    Future<void> seed(LearningBook b) async {
      await b.importCurriculum(parseCurriculum(jsonEncode(detailedPlan())), today: today);
    }

    testWidgets('a lesson page shows outcomes, notes, key terms, the example and reference facts', (
      tester,
    ) async {
      final app = AppHarness(tester)..desktop();
      await app.open(seed: seed);
      await app.run();
      await app.go('All courses');
      await app.tapText('Clinic clerk');
      expect(find.text('For the job: Clinic clerk, Band 3'), findsOneWidget);
      await app.tapText('Weekly schedule');
      expect(find.textContaining('Week 1: booking'), findsOneWidget);
      await app.tapText('1. Booking');
      await app.tapText('Booking appointments');
      expect(find.text('By the end you can'), findsOneWidget);
      expect(find.text('• Book a routine appointment'), findsOneWidget);
      expect(find.text('Lesson notes'), findsOneWidget);
      expect(find.textContaining(aiCheckLine), findsWidgets);
      expect(find.text('Worked example'), findsOneWidget);
      await app.tapText('Key terms (2)');
      expect(find.textContaining('Did not attend.'), findsOneWidget);
      expect(find.text('Read and do'), findsOneWidget);
      expect(find.textContaining('Read: Part 2'), findsOneWidget);
      expect(find.textContaining('Link checked'), findsOneWidget);
      expect(find.textContaining('Paid £150'), findsOneWidget);
      expect(find.textContaining('Unchecked source · UNVERIFIED'), findsNWidgets(2));
      await app.close();
    });

    testWidgets('Settings shows the course link check, off without a reader in tests', (tester) async {
      final app = AppHarness(tester)..desktop();
      await app.open(seed: seed);
      await app.run();
      await app.go('Settings');
      await app.settle();
      expect(find.text('Check course links each month'), findsOneWidget);
      expect(find.textContaining('Not checked yet · 3 links'), findsOneWidget);
      final now = find.widgetWithText(TextButton, 'Check links now');
      expect(tester.widget<TextButton>(now).onPressed, isNull);
      await app.close();
    });
  });
}
