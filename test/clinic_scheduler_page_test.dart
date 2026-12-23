import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidya/domain/book.dart';
import 'package:vidya/domain/practice.dart';

import 'app_harness.dart';
import 'clinic_scheduler_test.dart' show lawfulClinicChoices;

const admin = 'NHS administrator (Band 2 to 4)';

Future<void> seed(LearningBook b) async => b.addProgram(admin, 'Learn the job', today: '2026-12-22');

Future<SavedPlay> underWay(AppHarness app) async =>
    (await app.tester.runAsync(() => app.book.practiceStanding('clinic-scheduler')))!.unfinished!;

void main() {
  testWidgets('a check, then a practice run where a patient loses out, in the game\'s own words', (
    tester,
  ) async {
    final app = AppHarness(tester)..phone();
    await app.open(seed: seed);
    await app.run();
    await app.go('All courses');
    await app.tapText(admin);
    expect(find.byKey(const Key('practice-tile-rtt-clock')), findsOneWidget);
    await app.tap(find.byKey(const Key('practice-tile-clinic-scheduler')));
    expect(find.textContaining('a short check of 3 made-up clinics'), findsOneWidget);

    await app.tap(find.text('Take the starting check'));
    expect(find.text('Order 1: Clinical priority comes first'), findsOneWidget);
    expect(find.textContaining('This check has 3 made-up clinics and 9 choices.'), findsOneWidget);
    await app.tap(find.byKey(const Key('practice-begin')));
    expect(find.text('What do you do?'), findsOneWidget);
    expect(find.text('Clinic 1 of 3 · choice 1 of 9'), findsOneWidget);
    for (final id in lawfulClinicChoices((await underWay(app)).scenario)) {
      await app.tap(find.byKey(Key('choice-$id')));
      expect(find.byKey(const Key('practice-feedback')), findsNothing);
    }
    expect(find.text('Every choice matches the rules.'), findsOneWidget);
    await app.tap(find.byKey(const Key('reflect-skip')));
    await app.tap(find.byKey(const Key('practice-done')));

    // Give every slot to the wrong patient: a patient loses out.
    await app.tap(find.text('Start a practice run'));
    await app.tap(find.byKey(const Key('practice-begin')));
    final s = (await underWay(app)).scenario;
    final lawful = lawfulClinicChoices(s);
    for (final (i, x) in s.steps.indexed) {
      final slot = x.$2.kind == 'slot';
      await app.tap(find.byKey(Key('choice-${slot ? 'give-middle' : lawful[i]}')));
      expect(find.text(slot ? 'That is not what the rules say.' : 'That matches the rules.'), findsOneWidget);
      if (slot) expect(find.textContaining('The rules: The slot goes to'), findsOneWidget);
      await app.tap(find.byKey(const Key('practice-next')));
    }
    expect(find.text('A patient marked "soon" was left waiting behind a routine patient.'), findsOneWidget);
    expect(find.textContaining('Over 18 weeks: a breach.'), findsWidgets);
    await app.tap(find.byKey(const Key('reflect-skip')));
    await app.tap(find.byKey(const Key('practice-done')));
    expect(find.textContaining('A patient lost out.'), findsOneWidget);
    expect(find.textContaining('Next check after 2 more practice runs.'), findsOneWidget);
    await app.close();
  });
}
