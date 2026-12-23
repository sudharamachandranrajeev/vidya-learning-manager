import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart' show dismissAllToasts;
import 'package:vidya/domain/book.dart';
import 'package:vidya/domain/practice.dart';

import 'app_harness.dart';
import 'practice_test.dart' show lawfulChoices;

const rtt = 'NHS referral to treatment (RTT) in depth';

Future<void> seed(LearningBook b) async {
  await b.addProgram(rtt, 'Learn the 18-week rules', today: '2026-12-16');
  await b.addProgram('Data analyst', 'Learn SQL', today: '2026-12-16');
}

Future<SavedPlay> underWay(AppHarness app) async =>
    (await app.tester.runAsync(() => app.book.practiceStanding('rtt-clock')))!.unfinished!;

/// Makes [ids] in the run page; practice runs show feedback after each.
Future<void> play(AppHarness app, List<String> ids, {required bool feedback}) async {
  for (final id in ids) {
    expect(find.byKey(const Key('practice-step')), findsOneWidget);
    await app.tap(find.byKey(Key('choice-$id')));
    if (feedback) {
      expect(find.byKey(const Key('practice-feedback')), findsOneWidget);
      await app.tap(find.byKey(const Key('practice-next')));
    } else {
      expect(find.byKey(const Key('practice-feedback')), findsNothing);
    }
  }
}

void main() {
  testWidgets('only the RTT program offers the game', (tester) async {
    final app = AppHarness(tester)..desktop();
    await app.open(seed: seed);
    await app.run();
    await app.go('All courses');
    await app.tapText('Data analyst');
    expect(find.byKey(const Key('practice-tile-rtt-clock')), findsNothing);
    await app.close();
  });

  testWidgets('starting check, a practice run with feedback, reflection to notes, continue after a restart', (
    tester,
  ) async {
    final app = AppHarness(tester)..phone();
    await app.open(seed: seed);
    await app.run();
    await app.go('All courses');
    await app.tapText(rtt);
    await app.tap(find.byKey(const Key('practice-tile-rtt-clock')));
    expect(find.text('No finished runs yet.'), findsOneWidget);

    // The starting check: the ready screen, then no hints.
    await app.tap(find.text('Take the starting check'));
    expect(find.byKey(const Key('practice-goal')), findsOneWidget);
    expect(find.text('Rule 1a: A referral to a consultant-led service starts the clock'), findsOneWidget);
    await app.tap(find.byKey(const Key('practice-begin')));
    final check = await underWay(app);
    expect(check.isCheck, isTrue);
    await play(app, lawfulChoices(check.scenario), feedback: false);
    expect(find.text('Every record matches the rules.'), findsOneWidget);
    expect(find.byKey(const Key('case-result-0')), findsOneWidget);
    await app.tap(find.byKey(const Key('reflect-skip')));
    await app.tap(find.byKey(const Key('practice-done')));
    expect(find.textContaining('Starting check: 100%'), findsOneWidget);
    expect(find.textContaining('Next check after 3 more practice runs.'), findsOneWidget);

    // A practice run: feedback after each choice, then a reflection.
    await app.tap(find.text('Start a practice run'));
    await app.tap(find.byKey(const Key('practice-begin')));
    final run = await underWay(app);
    expect(run.isCheck, isFalse);
    final lawful = lawfulChoices(run.scenario);
    await play(app, lawful.take(1).toList(), feedback: true);

    // The app closes and opens again: the run can be continued.
    await tester.pumpWidget(const SizedBox());
    await app.run();
    await app.go('All courses');
    await app.tapText(rtt);
    await app.tap(find.byKey(const Key('practice-tile-rtt-clock')));
    expect(find.textContaining('1 of ${run.stepCount} choices made'), findsOneWidget);
    await app.tap(find.byKey(const Key('practice-continue')));
    await play(app, lawful.skip(1).toList(), feedback: true);
    expect(find.byKey(const Key('practice-result')), findsOneWidget);
    await app.enter('Your answer', 'The admission date stops the clock.');
    await app.tap(find.byKey(const Key('reflect-save')));
    final notes = await tester.runAsync(() => app.book.db.select(app.book.db.learnNotes).get());
    expect(notes!.single.title, 'Practice journal: RTT clock');
    expect(notes.single.body, contains('The admission date stops the clock.'));
    expect(find.text('Saved to your notes.'), findsOneWidget);
    // The toast sits over the button on a phone; it closes by itself.
    dismissAllToasts();
    await app.settle();
    await app.tap(find.byKey(const Key('practice-done')));
    expect(find.textContaining('Practice run ·'), findsOneWidget);
    expect(find.textContaining('Check ·'), findsOneWidget);

    // Restart asks first; Cancel keeps the run, Restart drops it and starts a fresh variant.
    await app.tap(find.text('Start a practice run'));
    await app.tap(find.byKey(const Key('practice-begin')));
    final first = await underWay(app);
    await play(app, lawfulChoices(first.scenario).take(1).toList(), feedback: true);
    await tester.pageBack();
    await app.settle();
    await app.tap(find.byKey(const Key('practice-restart')));
    expect(find.text('Restart?'), findsOneWidget);
    expect(find.text('Your 1 choice will be lost.'), findsOneWidget);
    await app.tapText('Cancel');
    expect((await underWay(app)).row.id, first.row.id);
    expect(find.byKey(const Key('practice-continue')), findsOneWidget);
    await app.tap(find.byKey(const Key('practice-restart')));
    await app.tap(find.widgetWithText(FilledButton, 'Restart'));
    final second = await underWay(app);
    expect(second.row.id, isNot(first.row.id));
    expect(second.row.seed, isNot(first.row.seed));
    expect(await tester.runAsync(() => app.book.savedPlay(first.row.id)), isNull);
    expect(find.byKey(const Key('practice-begin')), findsOneWidget);
    await app.close();
  });

  testWidgets('a run finished or restarted elsewhere is not saved over; the page goes back', (tester) async {
    final app = AppHarness(tester)..desktop();
    await app.open(seed: seed);
    await app.run();
    await app.go('All courses');
    await app.tapText(rtt);
    await app.tap(find.byKey(const Key('practice-tile-rtt-clock')));
    await app.tap(find.text('Take the starting check'));
    await app.tap(find.byKey(const Key('practice-begin')));
    final run = await underWay(app);
    // Another device restarts the run; this screen has not heard yet.
    await tester.runAsync(() => app.book.discardPlay(run.row.id));
    await app.tap(find.byKey(Key('choice-${lawfulChoices(run.scenario).first}')));
    expect(find.text('This run changed on another device.'), findsOneWidget);
    expect(find.byKey(const Key('practice-run')), findsNothing);
    expect(find.byKey(const Key('practice-game')), findsOneWidget);
    expect(await tester.runAsync(() => app.book.savedPlay(run.row.id)), isNull);
    await app.close();
  });
}
