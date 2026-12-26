import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidya/domain/book.dart';
import 'package:vidya/domain/practice.dart';
import 'package:vidya/domain/whos_next.dart';

import 'app_harness.dart';
import 'whos_next_test.dart' show lawfulWhosNextChoices;

const admin = 'NHS administrator (Band 2 to 4)';
const project = 'Project coordinator and administrator';

Future<void> seed(LearningBook b) async {
  await b.addProgram(admin, 'Learn the job', today: '2026-12-26');
  await b.addProgram(project, 'Coordinate projects', today: '2026-12-26');
}

Future<SavedPlay> underWay(AppHarness app) async =>
    (await app.tester.runAsync(() => app.book.practiceStanding('whos-next')))!.unfinished!;

void main() {
  testWidgets('a check, then a practice run with a triage mistake and reflection', (tester) async {
    final app = AppHarness(tester)..phone();
    await app.open(seed: seed);
    await app.run();
    await app.go('All courses');
    await app.tapText(admin);
    expect(find.byKey(const Key('practice-tile-whos-next')), findsOneWidget);
    await app.tap(find.byKey(const Key('practice-tile-whos-next')));
    expect(find.textContaining('a short check of 3 made-up inboxes'), findsOneWidget);

    await app.tap(find.text('Take the starting check'));
    expect(find.text('Order 1: Clinical safety and safeguarding always go first'), findsOneWidget);
    expect(find.textContaining('This check has 3 made-up inboxes and 9 choices.'), findsOneWidget);
    await app.tap(find.byKey(const Key('practice-begin')));
    expect(find.text('What do you do?'), findsOneWidget);
    expect(find.text('Inbox 1 of 3 · choice 1 of 9'), findsOneWidget);
    for (final id in lawfulWhosNextChoices((await underWay(app)).scenario)) {
      await app.tap(find.byKey(Key('choice-$id')));
      expect(find.byKey(const Key('practice-feedback')), findsNothing);
    }
    expect(find.text('Every inbox item was triaged and handled right.'), findsOneWidget);
    await app.tap(find.byKey(const Key('reflect-skip')));
    await app.tap(find.byKey(const Key('practice-done')));

    // Start a practice run and pick one harmful mistake to inspect feedback and loss summary.
    await app.tap(find.text('Start a practice run'));
    await app.tap(find.byKey(const Key('practice-begin')));
    final s = (await underWay(app)).scenario;
    final lawful = lawfulWhosNextChoices(s);
    var pickedWrong = false;
    for (final (i, x) in s.steps.indexed) {
      final wrong = !pickedWrong
          ? x.$2.choices
                .where(
                  (c) =>
                      c.op == WhosNextOp.delaySafety ||
                      c.op == WhosNextOp.delaySafetyClock ||
                      c.op == WhosNextOp.delayDeadline ||
                      c.op == WhosNextOp.delayDeadlineClock ||
                      c.op == WhosNextOp.dropPatient ||
                      c.op == WhosNextOp.sendUnencrypted ||
                      c.op == WhosNextOp.sendFromPersonal ||
                      c.op == WhosNextOp.oooDisclosure ||
                      c.op == WhosNextOp.securityBreach ||
                      c.op == WhosNextOp.lendSmartcard ||
                      c.op == WhosNextOp.accessibilityFailed ||
                      c.op == WhosNextOp.skipInterpreter,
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
    expect(find.textContaining('Care, a deadline, security or access was put at risk.'), findsOneWidget);
    expect(find.textContaining('Next check after 2 more practice runs.'), findsOneWidget);
    await app.close();
  });

  testWidgets('the game tile appears on the Project coordinator program page', (tester) async {
    final app = AppHarness(tester)..phone();
    await app.open(seed: seed);
    await app.run();
    await app.go('All courses');
    await app.tapText(project);
    expect(find.byKey(const Key('practice-tile-whos-next')), findsOneWidget);
    await app.close();
  });
}
