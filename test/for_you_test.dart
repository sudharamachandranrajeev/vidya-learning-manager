import 'dart:convert';
import 'dart:io';

import 'package:brahma_core/brahma_core.dart' show Store;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidya/db/database.dart';
import 'package:vidya/domain/book.dart';
import 'package:vidya/domain/built_in.dart';
import 'package:vidya/domain/catalogue.dart';
import 'package:vidya/domain/course_words.dart';
import 'package:vidya/domain/for_you.dart';
import 'package:vidya/domain/inbox.dart';

import 'app_harness.dart';
import 'support.dart';

const _day = '2026-12-23';
const _now = '2026-12-23T10:00:00Z';

void main() {
  group('sharePlaces', () {
    List<int> share(int n, List<int> have) =>
        sharePlaces(n, {for (final g in PickGroup.values) g: have[g.index]}).values.toList();

    test('ten places are 4, 2, 2 and 2', () {
      expect([for (final g in PickGroup.values) g.weight], [40, 20, 20, 20]);
      expect(share(10, [9, 9, 9, 9]), [4, 2, 2, 2]);
      expect(share(5, [9, 9, 9, 9]), [2, 1, 1, 1]);
      expect(share(0, [9, 9, 9, 9]), [0, 0, 0, 0]);
    });

    test('an empty group shares its part in proportion', () {
      // 40:20:20 of ten is 5, 2.5 and 2.5.
      expect(share(10, [20, 20, 20, 0]), [5, 3, 2, 0]);
      expect(share(10, [0, 20, 20, 20]), [0, 4, 3, 3]);
      expect(share(9, [20, 0, 0, 20]), [6, 0, 0, 3]);
      expect(share(10, [0, 0, 0, 20]), [0, 0, 0, 10]);
    });

    test('a group that runs out gives the rest away, and never more than there is', () {
      expect(share(10, [1, 9, 9, 9]), [1, 3, 3, 3]);
      expect(share(10, [1, 1, 1, 1]), [1, 1, 1, 1]);
      expect(share(10, [0, 0, 0, 0]), [0, 0, 0, 0]);
      for (var n = 0; n <= 30; n++) {
        final got = share(n, [3, 7, 2, 11]);
        expect(got.reduce((a, b) => a + b), n < 23 ? n : 23);
      }
    });
  });

  group('forYou', () {
    late LearningBook book;
    setUp(() async => book = LearningBook(await Store.open(memoryDatabase())));
    tearDown(() => book.db.close());

    Future<void> add(String program, {int done = 0, int topics = 2}) async {
      final p = await book.addProgram(program, '', today: _day);
      final c = await book.addCourse('Module', today: _day, programId: p);
      final ids = [for (var i = 0; i < topics; i++) await book.addTopic(c, 'Topic $i')];
      final rows = await book.db.select(book.db.learnTopics).get();
      for (final t in rows.where((t) => ids.take(done).contains(t.id))) {
        await book.setTopicDone(t, true, today: _day);
      }
    }

    Future<List<Pick>> picks({
      Set<String> hidden = const {},
      List<String> pathway = const [],
      List<Candidate> web = const [],
      List<String> known = const [],
      int limit = 10,
    }) async {
      final s = await book.stats(_day);
      return forYou(
        s,
        catalogue(s, await book.db.select(book.db.learnItems).get()),
        [for (final b in builtInCourses) Candidate.vidya(b), ...web],
        hidden: hidden,
        known: known,
        pathway: pathway,
        limit: limit,
      );
    }

    Map<PickGroup, int> counts(List<Pick> p) => {
      for (final g in PickGroup.values) g: p.where((x) => x.group == g).length,
    };

    test('a new learner gets new subjects, one of each kind first', () async {
      final p = await picks();
      expect(p, hasLength(10));
      expect(p.every((x) => x.group == PickGroup.fresh), isTrue);
      expect({for (final x in p.take(6)) x.course.category}, builtInCategories.toSet());
      expect(p.first.because, 'A new subject for you: ${p.first.course.category}.');
    });

    test('finished, started, added and new give 4, 2, 2 and 2, each course once', () async {
      await add('NHS leadership', done: 2);
      await add('Data skills at work: Excel, Power BI and SQL', done: 1);
      await add('Quality improvement and Lean');
      final p = await picks();
      expect(counts(p), {
        PickGroup.completed: 4,
        PickGroup.started: 2,
        PickGroup.enrolled: 2,
        PickGroup.fresh: 2,
      });
      expect({for (final x in p) x.course.id}, hasLength(10));
      final have = {
        'NHS leadership',
        'Data skills at work: Excel, Power BI and SQL',
        'Quality improvement and Lean',
      };
      expect(p.where((x) => have.contains(x.course.title)), isEmpty);
      for (final x in p) {
        expect(
          x.because,
          startsWith(switch (x.group) {
            PickGroup.completed => 'Because you finished NHS leadership.',
            PickGroup.started => 'Like Data skills at work',
            PickGroup.enrolled => 'Goes with Quality improvement and Lean',
            PickGroup.fresh => 'A new subject for you:',
          }),
        );
      }
      // A new subject is one with nothing in it yet.
      final touched = {'NHS & healthcare', 'Data, AI & digital', 'Projects, operations & finance'};
      expect(p.where((x) => x.group == PickGroup.fresh && touched.contains(x.course.category)), isEmpty);
    });

    test('the most alike come first', () async {
      await add('NHS referral to treatment (RTT) in depth', done: 2);
      final p = await picks();
      expect(p.first.group, PickGroup.completed);
      expect(p.first.course.title, 'NHS administrator (Band 2 to 4)');
    });

    test("the learner's own course finds its subject from its words", () async {
      final p = await book.addProgram('German grammar', 'Speak German at work', today: _day);
      final c = await book.addCourse('German dates and numbers', today: _day, programId: p);
      await book.addTopic(c, 'Appointments and polite German');
      final got = await picks();
      final alike = got.where((x) => x.group == PickGroup.enrolled);
      expect(alike.map((x) => x.course.title), contains('German for work: first steps'));
    });

    test('hidden courses never show, and the pathway leads the new subjects', () async {
      final first = (await picks()).first.course;
      expect((await picks(hidden: {first.id})).map((x) => x.course.id), isNot(contains(first.id)));
      final p = await picks(pathway: ['Working in Germany', 'NHS leadership'], limit: 3);
      expect([for (final x in p.take(2)) x.course.title], ['Working in Germany', 'NHS leadership']);
      expect(p.first.because, 'On your career pathway.');
      expect(await picks(hidden: {for (final b in builtInCourses) courseSuggestionId(b.title)}), isEmpty);
    });

    test('a short course the learner made up still leads to courses like it', () async {
      Future<void> own(String title, List<String> topics) async {
        final c = await book.addCourse(title, today: _day);
        final ids = [for (final t in topics) await book.addTopic(c, t)];
        final rows = await book.db.select(book.db.learnTopics).get();
        await book.setTopicDone(rows.firstWhere((t) => t.id == ids.first), true, today: _day);
      }

      await own('Baking bread', ['Sourdough', 'Kneading', 'Proofing']);
      expect(counts(await picks())[PickGroup.fresh], 10);
      await own('Clinic administration', ['Clinic templates', 'Letters', 'Outcomes']);
      final like = (await picks()).where((x) => x.group == PickGroup.started).toList();
      expect(like, isNotEmpty);
      expect(like.first.course.title, 'NHS administrator (Band 2 to 4)');
      expect(like.first.because, 'Like Clinic administration, which you have started.');
      expect({for (final x in like) x.course.category}, {'NHS & healthcare'});
    });

    Candidate web(String title, {String url = '', String like = 'NHS leadership'}) => Candidate(
      id: 'web.$title.$url',
      title: title,
      about: '',
      category: builtInCourses.firstWhere((b) => b.title == like).category,
      words: subjectWords(title),
      related: {like},
      url: url.isEmpty ? 'https://example.org/${title.replaceAll(' ', '-')}' : url,
    );

    test("outside courses take turns with Vidya's own", () async {
      await add('NHS leadership', done: 2);
      final p = await picks(web: [for (var i = 0; i < 20; i++) web('NHS leadership online $i')]);
      final like = p.where((x) => x.group == PickGroup.completed).toList();
      expect(like.length, greaterThan(3));
      final own = like.where((x) => x.course.builtIn != null).length;
      expect((own - (like.length - own)).abs(), lessThanOrEqualTo(1));
    });

    test('the same course from two sources is picked once, and put away once', () async {
      await add('NHS leadership', done: 2);
      final a = web('Leading a team', url: 'https://learn.example.org/en-gb/team/');
      final b = web('Leading a team: path', url: 'https://learn.example.org/en-us/team?WT.mc_id=api');
      final c = web('Another', url: 'https://learn.example.org/play?id=7');
      final d = web('One more', url: 'https://learn.example.org/play?id=8');
      List<String> ids(List<Pick> p) => [
        for (final x in p)
          if (x.course.builtIn == null) x.course.id,
      ];
      expect(ids(await picks(web: [a, b, c, d])), unorderedEquals([a.id, c.id, d.id]));
      expect(ids(await picks(web: [a, b, c, d], hidden: {a.id})), unorderedEquals([c.id, d.id]));
    });

    test('an outside course already among the learner\'s is left out', () async {
      await add('NHS leadership', done: 2);
      final a = web('Module', url: 'https://learn.example.org/a');
      final b = web('Other', url: 'https://learn.example.org/b');
      final got = await picks(web: [a, b], known: ['https://learn.example.org/b?utm_source=x']);
      expect(got.where((x) => x.course.builtIn == null), isEmpty);
    });

    test('a link in an older encoding does not stop the picks', () async {
      const old = 'https://example.de/suche?q=M%FCnchen';
      final a = web('Module', url: '$old&utm_source=x');
      final b = web('Other', url: 'https://example.de/suche?q=K%F6ln');
      final got = await picks(web: [a, b], known: [old]);
      expect(got, isNotEmpty);
      expect(
        {
          for (final x in got)
            if (x.course.builtIn == null) x.course.id,
        },
        {b.id},
      );
    });

    test('a dropped course counts for nothing', () async {
      final id = await book.addCourse('NHS waiting lists', today: _day);
      final c = await (book.db.select(book.db.learnCourses)..where((x) => x.id.equals(id))).getSingle();
      await book.save(book.db.learnCourses, c.copyWith(status: 'dropped'), id);
      expect((await picks()).every((x) => x.group == PickGroup.fresh), isTrue);
    });
  });

  group('put away', () {
    late LearningBook book;
    setUp(() async => book = LearningBook(await Store.open(memoryDatabase())));
    tearDown(() => book.db.close());

    test('a pick put away is listed, holds back the daily check too, and can be undone', () async {
      const title = 'Working in Germany';
      final id = courseSuggestionId(title);
      await book.putAwayPick(id, title, now: _now);
      expect(await book.putAway(), [(id: id, title: title)]);
      await book.saveNote('Note', 'Moving to Germany', 'learned', today: _day);
      await book.refreshRuleSuggestions(today: _day, now: _now);
      expect((await book.pendingSuggestions()).map((r) => r.id), isNot(contains(id)));
      await book.bringBack(id, now: _now);
      expect(await book.putAway(), isEmpty);
      await book.refreshRuleSuggestions(today: _day, now: _now);
      expect((await book.pendingSuggestions()).map((r) => r.id), contains(id));
    });

    test('a suggestion put away comes back as it was', () async {
      await book.saveNote('Note', 'Moving to Germany', 'learned', today: _day);
      await book.refreshRuleSuggestions(today: _day, now: _now);
      final s = (await book.pendingSuggestions()).firstWhere((r) => r.actionPayload == 'Working in Germany');
      await book.rejectSuggestion(s.id, now: _now);
      expect(await book.putAway(), [(id: s.id, title: 'Working in Germany')]);
      await book.bringBack(s.id, now: _now);
      expect((await book.pendingSuggestions()).map((r) => r.id), contains(s.id));
      await book.refreshRuleSuggestions(today: _day, now: _now);
      expect(await book.putAway(), isEmpty);
    });

    test('an answer from an older version holds when a sync undoes it', () async {
      await book.saveNote('Note', 'Moving to Germany', 'learned', today: _day);
      await book.refreshRuleSuggestions(today: _day, now: _now);
      final s = (await book.pendingSuggestions()).firstWhere((r) => r.actionPayload == 'Working in Germany');
      Future<void> set(String status) =>
          book.save(book.db.learnSuggestions, s.copyWith(status: status), s.id);
      await set('rejected');
      await book.recordOldAnswers();
      await set('pending');
      expect((await book.pendingSuggestions()).map((r) => r.id), isNot(contains(s.id)));
      expect(await book.putAway(), [(id: s.id, title: 'Working in Germany')]);
    });

    test('a course added is not listed as put away', () async {
      await book.saveNote('Note', 'Moving to Germany', 'learned', today: _day);
      await book.refreshRuleSuggestions(today: _day, now: _now);
      final s = (await book.pendingSuggestions()).first;
      await book.approveSuggestion(s.id, today: _day, now: _now);
      expect(await book.putAway(), isEmpty);
    });
  });

  // Finding similar courses reads no files, so the words are kept in Dart.
  test('the course words match the course files', () {
    final fresh = {
      for (final b in builtInCourses)
        b.title: ({
          for (final m in b.modules)
            for (final c in (jsonDecode(File(m).readAsStringSync()) as Map)['courses'] as List) ...{
              ...subjectWords(c['title'] as String),
              for (final t in (c['topics'] as List? ?? const [])) ...subjectWords(t['title'] as String),
            },
        }.toList()..sort()).join(' '),
    };
    if (Platform.environment['VIDYA_WRITE_WORDS'] == '1') {
      final file = File('lib/domain/course_words.dart');
      final head = file.readAsStringSync().split('const courseWords').first;
      String quoted(String t) => t.contains("'") ? '"$t"' : "'$t'";
      file.writeAsStringSync(
        '${head}const courseWords = <String, String>{\n'
        '${[for (final e in fresh.entries) "  ${quoted(e.key)}:\n      '${e.value}',\n"].join()}};\n',
      );
      return;
    }
    expect(courseWords, fresh, reason: 'Run this test once with VIDYA_WRITE_WORDS=1 to make the list again.');
  });

  testWidgets('For you: add one, put one away and undo it', (tester) async {
    final app = AppHarness(tester)..phone();
    await app.open();
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await app.run();
    await app.go('For you');
    await app.waitFor(find.text('New subjects'));
    expect(find.text('Like the ones you finished'), findsNothing);
    final rows = find.byWidgetPredicate(
      (w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('pick-'),
    );
    expect(rows, findsNWidgets(10));
    // Half are Vidya's own, half from outside.
    expect(tester.widgetList(rows).where((w) => '${w.key}'.contains('pick-rule.course.')), hasLength(5));
    final s = await tester.runAsync(() => app.book.stats(_day));
    final first = forYou(s!, catalogue(s, const <StudyItem>[]), [
      for (final b in builtInCourses) Candidate.vidya(b),
    ]).first.course;

    List<String> order() => [for (final w in tester.widgetList(rows)) '${w.key}'];
    final before = order();
    await app.tap(find.byKey(Key('suggested-no-${first.id}')).last);
    await app.settle();
    // The others stay where they are; nothing takes its place on this visit.
    expect(rows, findsNWidgets(9));
    expect(order(), [
      for (final k in before)
        if (!k.contains(first.id)) k,
    ]);
    await app.tap(find.text('Not for me (1)'));
    await app.tap(find.byKey(ValueKey('undo-${first.id}')));
    await app.waitFor(find.byKey(ValueKey('pick-${first.id}')));
    expect(find.byKey(const Key('put-away')), findsNothing);
    expect(rows, findsNWidgets(10));

    await app.tap(find.byKey(Key('suggested-add-${first.id}')).last);
    await app.waitFor(find.textContaining('added. Open a topic'));
    await app.settle();
    expect(find.byKey(ValueKey('pick-${first.id}')), findsNothing);
    expect(tester.takeException(), isNull);
    await app.close();
  });
}
