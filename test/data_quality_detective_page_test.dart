import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidya/domain/book.dart';
import 'package:vidya/domain/data_quality_detective.dart';
import 'package:vidya/domain/practice.dart';

import 'app_harness.dart';
import 'data_quality_detective_test.dart' show lawfulDataQualityChoices;

const dataSkills = 'Data skills at work: Excel, Power BI and SQL';
const digital = 'NHS and HSC digital roles';
const epr = 'EPR systems and becoming a digital trainer';

Future<void> seed(LearningBook b) async {
  await b.addProgram(dataSkills, 'Master data quality', today: '2026-12-26');
  await b.addProgram(digital, 'Move into NHS digital', today: '2026-12-26');
  await b.addProgram(epr, 'Support EPR go-lives', today: '2026-12-26');
}

Future<SavedPlay> underWay(AppHarness app) async =>
    (await app.tester.runAsync(() => app.book.practiceStanding('data-quality-detective')))!.unfinished!;

void main() {
  testWidgets('a check, then a practice run with a data quality mistake and reflection', (tester) async {
    final app = AppHarness(tester)..phone();
    await app.open(seed: seed);
    await app.run();
    await app.go('All courses');
    await app.tapText(dataSkills);
    expect(find.byKey(const Key('practice-tile-data-quality-detective')), findsOneWidget);
    await app.tap(find.byKey(const Key('practice-tile-data-quality-detective')));
    expect(find.textContaining('a short check of 3 made-up datasets'), findsOneWidget);

    await app.tap(find.text('Take the starting check'));
    expect(
      find.text('Dimension 1: Measure completeness and follow up missing values—never drop rows'),
      findsOneWidget,
    );
    expect(find.textContaining('This check has 3 made-up datasets and 9 choices.'), findsOneWidget);
    await app.tap(find.byKey(const Key('practice-begin')));
    expect(find.text('What do you do?'), findsOneWidget);
    expect(find.text('Dataset 1 of 3 · choice 1 of 9'), findsOneWidget);
    for (final id in lawfulDataQualityChoices((await underWay(app)).scenario)) {
      await app.tap(find.byKey(Key('choice-$id')));
      expect(find.byKey(const Key('practice-feedback')), findsNothing);
    }
    expect(find.text('Every data-quality issue was diagnosed and handled safely.'), findsOneWidget);
    await app.tap(find.byKey(const Key('reflect-skip')));
    await app.tap(find.byKey(const Key('practice-done')));

    // Start a practice run and pick one harmful mistake.
    await app.tap(find.text('Start a practice run'));
    await app.tap(find.byKey(const Key('practice-begin')));
    final s = (await underWay(app)).scenario;
    final lawful = lawfulDataQualityChoices(s);
    const badOps = {
      DataQualityOp.deleteIncompleteRows,
      DataQualityOp.treatValidAsAccurate,
      DataQualityOp.dedupOriginalNoBackup,
      DataQualityOp.keepFutureDatesReport,
      DataQualityOp.publishStaleSnapshot,
      DataQualityOp.deleteBothContradicting,
      DataQualityOp.cleanOriginalDirectly,
      DataQualityOp.replaceMismatchesUnknown,
      DataQualityOp.sumTextAsZeroPublish,
      DataQualityOp.mixStaleMonthRows,
      DataQualityOp.inventAcronymExpansion,
      DataQualityOp.blindRemoveKeepFirst,
    };
    var pickedWrong = false;
    for (final (i, x) in s.steps.indexed) {
      final wrong = !pickedWrong ? x.$2.choices.where((c) => badOps.contains(c.op)).firstOrNull : null;
      if (wrong != null) {
        pickedWrong = true;
        await app.tap(find.byKey(Key('choice-${wrong.id}')));
        expect(find.text('That is not what the rules say.'), findsOneWidget);
      } else {
        await app.tap(find.byKey(Key('choice-${lawful[i]}')));
        expect(find.text('That matches the rules.'), findsOneWidget);
      }
      await app.tap(find.byKey(const Key('practice-next')));
    }
    expect(pickedWrong, isTrue);
    await app.tap(find.byKey(const Key('reflect-skip')));
    await app.tap(find.byKey(const Key('practice-done')));
    expect(find.textContaining('Data was lost, corrupted or used out of date.'), findsOneWidget);
    expect(find.textContaining('Next check after 2 more practice runs.'), findsOneWidget);
    await app.close();
  });

  testWidgets('the game tile appears on the digital and EPR trainer program pages', (tester) async {
    final app = AppHarness(tester)..phone();
    await app.open(seed: seed);
    await app.run();
    await app.go('All courses');
    await app.tapText(digital);
    expect(find.byKey(const Key('practice-tile-data-quality-detective')), findsOneWidget);
    await app.go('All courses');
    await app.tapText(epr);
    expect(find.byKey(const Key('practice-tile-data-quality-detective')), findsOneWidget);
    await app.close();
  });
}
