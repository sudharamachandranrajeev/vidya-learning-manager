import 'dart:convert';
import 'dart:io';

import 'package:brahma_core/brahma_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidya/domain/book.dart';
import 'package:vidya/domain/built_in.dart';
import 'package:vidya/domain/daily.dart';
import 'package:vidya/domain/pathways.dart';

import 'support.dart';

/// A Wednesday.
const today = '2027-03-10';

void main() {
  late LearningBook book;
  setUp(() async => book = LearningBook(await Store.open(memoryDatabase())));
  tearDown(() => book.db.close());

  group('daily check-in', () {
    test('one thing per line: list marks and blanks dropped, repeats kept once', () {
      expect(learnedLines('- What a pre-mortem is\n\n2. Green Book options\n* what a pre-mortem is\n  '), [
        'What a pre-mortem is',
        'Green Book options',
      ]);
    });

    test('saves each line as a learned note, skipping lines already noted today', () async {
      expect(await book.addLearned(['SPC charts', 'Run charts'], today: today), 2);
      expect(await book.addLearned(['spc charts', 'Pareto'], today: today), 1);
      final s = await book.stats(today);
      expect(learnedOn(s.notes, today).map((n) => n.title).toSet(), {'SPC charts', 'Run charts', 'Pareto'});
      expect(s.quests.where((q) => q.id == 'note').single.done, isTrue);
    });

    test('the weekly review counts Monday to today and lists quizzes under 70%', () async {
      await book.addLearned(['Monday thing'], today: '2027-03-08');
      await book.addLearned(['Last week thing'], today: '2027-03-07');
      await book.addLearned(['Today thing'], today: today);
      final c = await book.addCourse('Course', today: today);
      final weak = await book.addTopic(c, 'Weak topic');
      final strong = await book.addTopic(c, 'Strong topic');
      await book.addAssessment('Quiz', 5, 10, today: '2027-03-09', topicId: weak);
      await book.addAssessment('Quiz', 9, 10, today: '2027-03-09', topicId: strong);
      final w = WeekReview(await book.stats(today));
      expect(w.from, '2027-03-08');
      expect(w.learnedCount, 2);
      expect(w.weak.map((x) => (x.topic.title, x.percent)), [('Weak topic', 50)]);
      final md = w.markdown();
      expect(md, contains('# Week of 2027-03-08'));
      expect(md, contains('- Monday thing'));
      expect(md, isNot(contains('Last week thing')));
      expect(md, contains('- Weak topic: 50%'));
    });

    test('the retake quest appears for a weak quiz and is done by passing it today', () async {
      final c = await book.addCourse('Course', today: today);
      final t = await book.addTopic(c, 'Weak topic');
      expect((await book.stats(today)).quests.where((q) => q.id == 'retry'), isEmpty);
      await book.addAssessment('Quiz', 4, 10, today: '2027-03-09', topicId: t);
      var quest = (await book.stats(today)).quests.singleWhere((q) => q.id == 'retry');
      expect(quest.done, isFalse);
      await book.addAssessment('Quiz', 6, 10, today: today, topicId: t);
      quest = (await book.stats(today)).quests.singleWhere((q) => q.id == 'retry');
      expect(quest.done, isFalse, reason: '60% is still under the bar');
      await book.addAssessment('Quiz', 8, 10, today: today, topicId: t);
      quest = (await book.stats(today)).quests.singleWhere((q) => q.id == 'retry');
      expect(quest.done, isTrue);
    });
  });

  group('career pathways', () {
    test('every stage is a built-in course, and each path matches the roadmap table', () async {
      final titles = {for (final b in builtInCourses) b.title};
      // The roadmap's own tables, read from its bundled module.
      final roadmap = jsonDecode(File('assets/plans/career-roadmap/module-2.json').readAsStringSync()) as Map;
      final text = [
        for (final c in roadmap['courses'] as List)
          for (final t in (c as Map)['topics'] as List) (t as Map)['details'] as String? ?? '',
      ].join('\n');
      for (final p in careerPaths) {
        for (final c in p.courses) {
          expect(titles, contains(c), reason: 'Path ${p.id}: $c');
        }
        final start = text.indexOf(RegExp('Path ${p.id}: '));
        expect(start, isNonNegative, reason: 'Path ${p.id} not in the roadmap');
        final section = text.substring(start).split(RegExp(r'\nTotal: '))[0];
        final steps = [
          for (final m in RegExp(r'^\| \d+ \| \*(.+?)\* \|', multiLine: true).allMatches(section)) m.group(1),
        ];
        expect(steps, p.courses, reason: 'Path ${p.id} order');
      }
    });

    test('a built-in course\'s program takes the course title, so stages can find it', () async {
      for (final b in builtInCourses) {
        final plans = await loadBuiltIn(b, (a) => File(a).readAsString());
        expect(plans.first.title, b.title);
      }
    });

    test('stages: done, under way, then the first missing one is next', () async {
      final path = pathById('C')!;
      final a = await book.addProgram(path.courses[0], '', today: today);
      await book.addProgram(path.courses[1], '', today: today);
      final s = await book.stats(today);
      final stages = pathStages(path, s.programs, (p) => p.id == a ? 1 : 0.25);
      expect(stages.map((x) => x.state), [
        StageState.done,
        StageState.doing,
        StageState.next,
        StageState.later,
        StageState.later,
        StageState.later,
        StageState.later,
      ]);
      expect(pathSummary(stages), 'Stage 2 of 7: ${path.courses[1]}');
    });

    test('the chosen path is kept, and can be cleared', () async {
      expect(await book.chosenPath(), isNull);
      await book.setChosenPath(pathById('B'));
      expect((await book.chosenPath())?.id, 'B');
      await book.setChosenPath(null);
      expect(await book.chosenPath(), isNull);
    });
  });
}
