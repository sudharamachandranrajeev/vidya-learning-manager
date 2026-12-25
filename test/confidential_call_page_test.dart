import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidya/domain/book.dart';
import 'package:vidya/domain/confidential_call.dart';
import 'package:vidya/domain/practice.dart';

import 'app_harness.dart';
import 'confidential_call_test.dart' show lawfulConfidentialChoices;

const admin = 'NHS administrator (Band 2 to 4)';
const infoGov = 'Data protection, information governance and cyber awareness';

Future<void> seed(LearningBook b) async {
  await b.addProgram(admin, 'Learn the job', today: '2026-12-25');
  await b.addProgram(infoGov, 'Protect patient data', today: '2026-12-25');
}

Future<SavedPlay> underWay(AppHarness app) async =>
    (await app.tester.runAsync(() => app.book.practiceStanding('confidential-call')))!.unfinished!;

void main() {
  testWidgets('a check, then a practice run with a confidentiality error and reflection', (tester) async {
    final app = AppHarness(tester)..phone();
    await app.open(seed: seed);
    await app.run();
    await app.go('All courses');
    await app.tapText(admin);
    expect(find.byKey(const Key('practice-tile-confidential-call')), findsOneWidget);
    await app.tap(find.byKey(const Key('practice-tile-confidential-call')));
    expect(find.textContaining('a short check of 3 made-up shifts'), findsOneWidget);

    await app.tap(find.text('Take the starting check'));
    expect(find.text('Care 1: Share only the minimum needed for direct care'), findsOneWidget);
    expect(find.textContaining('This check has 3 made-up shifts and 9 choices.'), findsOneWidget);
    await app.tap(find.byKey(const Key('practice-begin')));
    expect(find.text('What do you do?'), findsOneWidget);
    expect(find.text('Shift 1 of 3 · choice 1 of 9'), findsOneWidget);
    for (final id in lawfulConfidentialChoices((await underWay(app)).scenario)) {
      await app.tap(find.byKey(Key('choice-$id')));
      expect(find.byKey(const Key('practice-feedback')), findsNothing);
    }
    expect(find.text('Every call was handled safely and lawfully.'), findsOneWidget);
    await app.tap(find.byKey(const Key('reflect-skip')));
    await app.tap(find.byKey(const Key('practice-done')));

    // Start a practice run and pick one wrong choice to inspect feedback and loss summary.
    await app.tap(find.text('Start a practice run'));
    await app.tap(find.byKey(const Key('practice-begin')));
    final s = (await underWay(app)).scenario;
    final lawful = lawfulConfidentialChoices(s);
    var pickedWrong = false;
    for (final (i, x) in s.steps.indexed) {
      final wrong = !pickedWrong
          ? x.$2.choices
                .where(
                  (c) =>
                      c.op == ConfidentialOp.discloseUnlawful ||
                      c.op == ConfidentialOp.confirmAttendance ||
                      c.op == ConfidentialOp.snoopRecord ||
                      c.op == ConfidentialOp.hideBreach ||
                      c.op == ConfidentialOp.ignoreConcern ||
                      c.op == ConfidentialOp.hangUpUrgent ||
                      c.op == ConfidentialOp.shareFull,
                )
                .firstOrNull
          : null;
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
    expect(find.textContaining('Confidentiality or safety was put at risk.'), findsOneWidget);
    expect(find.textContaining('Next check after 2 more practice runs.'), findsOneWidget);
    await app.close();
  });

  testWidgets('the game tile appears on the Information Governance program page', (tester) async {
    final app = AppHarness(tester)..phone();
    await app.open(seed: seed);
    await app.run();
    await app.go('All courses');
    await app.tapText(infoGov);
    expect(find.byKey(const Key('practice-tile-confidential-call')), findsOneWidget);
    await app.close();
  });
}
