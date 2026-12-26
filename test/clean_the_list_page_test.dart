import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidya/domain/book.dart';
import 'package:vidya/domain/clean_the_list.dart';
import 'package:vidya/domain/practice.dart';

import 'app_harness.dart';
import 'clean_the_list_test.dart' show lawfulCleanListChoices;

const admin = 'NHS administrator (Band 2 to 4)';
const dataSkills = 'Data skills at work: Excel, Power BI and SQL';

Future<void> seed(LearningBook b) async {
  await b.addProgram(admin, 'Learn the job', today: '2026-12-26');
  await b.addProgram(dataSkills, 'Master spreadsheets', today: '2026-12-26');
}

Future<SavedPlay> underWay(AppHarness app) async =>
    (await app.tester.runAsync(() => app.book.practiceStanding('clean-the-list')))!.unfinished!;

void main() {
  testWidgets('a check, then a practice run with a spreadsheet mistake and reflection', (tester) async {
    final app = AppHarness(tester)..phone();
    await app.open(seed: seed);
    await app.run();
    await app.go('All courses');
    await app.tapText(admin);
    expect(find.byKey(const Key('practice-tile-clean-the-list')), findsOneWidget);
    await app.tap(find.byKey(const Key('practice-tile-clean-the-list')));
    expect(find.textContaining('a short check of 3 made-up lists'), findsOneWidget);

    await app.tap(find.text('Take the starting check'));
    expect(find.text('Sorting 1: Always expand the selection when sorting a list'), findsOneWidget);
    expect(find.textContaining('This check has 3 made-up lists and 9 choices.'), findsOneWidget);
    await app.tap(find.byKey(const Key('practice-begin')));
    expect(find.text('What do you do?'), findsOneWidget);
    expect(find.text('List 1 of 3 · choice 1 of 9'), findsOneWidget);
    for (final id in lawfulCleanListChoices((await underWay(app)).scenario)) {
      await app.tap(find.byKey(Key('choice-$id')));
      expect(find.byKey(const Key('practice-feedback')), findsNothing);
    }
    expect(find.text('Every waiting-list issue was cleaned safely and accurately.'), findsOneWidget);
    await app.tap(find.byKey(const Key('reflect-skip')));
    await app.tap(find.byKey(const Key('practice-done')));

    // Start a practice run and pick one harmful mistake.
    await app.tap(find.text('Start a practice run'));
    await app.tap(find.byKey(const Key('practice-begin')));
    final s = (await underWay(app)).scenario;
    final lawful = lawfulCleanListChoices(s);
    const badOps = {
      CleanListOp.scrambleSort,
      CleanListOp.guessDigits,
      CleanListOp.blindDeleteRow,
      CleanListOp.deleteMasterRows,
      CleanListOp.relabelAllRoutine,
      CleanListOp.sendWrongTotal,
      CleanListOp.deleteNaRows,
      CleanListOp.keepDnaDischarge,
      CleanListOp.hideColumnsSend,
      CleanListOp.pdfFullList,
      CleanListOp.savePersonalUsb,
      CleanListOp.emailHomeBackup,
      CleanListOp.deleteShortWaits,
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
    expect(find.textContaining('The waiting list or patient privacy was put at risk.'), findsOneWidget);
    expect(find.textContaining('Next check after 2 more practice runs.'), findsOneWidget);
    await app.close();
  });

  testWidgets('the game tile appears on the Data skills program page', (tester) async {
    final app = AppHarness(tester)..phone();
    await app.open(seed: seed);
    await app.run();
    await app.go('All courses');
    await app.tapText(dataSkills);
    expect(find.byKey(const Key('practice-tile-clean-the-list')), findsOneWidget);
    await app.close();
  });
}
