import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidya/domain/book.dart';
import 'package:vidya/domain/clinical_safety_hazard_log.dart';
import 'package:vidya/domain/practice.dart';

import 'app_harness.dart';
import 'clinical_safety_hazard_log_test.dart' show lawfulClinicalSafetyChoices;

const digital = 'NHS and HSC digital roles';
const epr = 'EPR systems and becoming a digital trainer';
const itsm = 'IT service management and business analysis';

Future<void> seed(LearningBook b) async {
  await b.addProgram(digital, 'Move into NHS digital', today: '2026-12-26');
  await b.addProgram(epr, 'Support EPR go-lives', today: '2026-12-26');
  await b.addProgram(itsm, 'Learn service management', today: '2026-12-26');
}

Future<SavedPlay> underWay(AppHarness app) async =>
    (await app.tester.runAsync(() => app.book.practiceStanding('clinical-safety-hazard-log')))!.unfinished!;

void main() {
  testWidgets('a check, then a practice run with a clinical safety mistake and reflection', (tester) async {
    final app = AppHarness(tester)..phone();
    await app.open(seed: seed);
    await app.run();
    await app.go('All courses');
    await app.tapText(digital);
    expect(find.byKey(const Key('practice-tile-clinical-safety-hazard-log')), findsOneWidget);
    await app.tap(find.byKey(const Key('practice-tile-clinical-safety-hazard-log')));
    expect(find.textContaining('a short check of 3 made-up systems'), findsOneWidget);

    await app.tap(find.text('Take the starting check'));
    expect(
      find.text('Standards 1: DCB0129 covers manufacturers; DCB0160 covers deploying organisations'),
      findsOneWidget,
    );
    expect(find.textContaining('This check has 3 made-up systems and 9 choices.'), findsOneWidget);
    await app.tap(find.byKey(const Key('practice-begin')));
    expect(find.text('What do you do?'), findsOneWidget);
    expect(find.text('System 1 of 3 · choice 1 of 9'), findsOneWidget);
    for (final id in lawfulClinicalSafetyChoices((await underWay(app)).scenario)) {
      await app.tap(find.byKey(Key('choice-$id')));
      expect(find.byKey(const Key('practice-feedback')), findsNothing);
    }
    expect(
      find.text('Every clinical safety decision followed DCB0129, DCB0160 and CSO governance.'),
      findsOneWidget,
    );
    await app.tap(find.byKey(const Key('reflect-skip')));
    await app.tap(find.byKey(const Key('practice-done')));

    // Start a practice run and pick one harmful mistake.
    await app.tap(find.text('Start a practice run'));
    await app.tap(find.byKey(const Key('practice-begin')));
    final s = (await underWay(app)).scenario;
    final lawful = lawfulClinicalSafetyChoices(s);
    const badOps = {
      ClinicalSafetyOp.skipSupplierStandard,
      ClinicalSafetyOp.skipLocalDcb0160,
      ClinicalSafetyOp.launchUncheckedDevice,
      ClinicalSafetyOp.nonClinicalCsoSignoff,
      ClinicalSafetyOp.appointAdminAsGpCso,
      ClinicalSafetyOp.projectOfficerScoresRisk,
      ClinicalSafetyOp.releaseNoSafetyCase,
      ClinicalSafetyOp.skipTrainingControlLive,
      ClinicalSafetyOp.hideIncidentInternally,
      ClinicalSafetyOp.launchNoDowntimePlan,
      ClinicalSafetyOp.replaceCsoWithElearning,
      ClinicalSafetyOp.archiveHazardLogForever,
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
    expect(
      find.textContaining('Clinical safety assurance or patient safety was compromised.'),
      findsOneWidget,
    );
    expect(find.textContaining('Next check after 2 more practice runs.'), findsOneWidget);
    await app.close();
  });

  testWidgets('the game tile appears on the EPR trainer and ITSM program pages', (tester) async {
    final app = AppHarness(tester)..phone();
    await app.open(seed: seed);
    await app.run();
    await app.go('All courses');
    await app.tapText(epr);
    expect(find.byKey(const Key('practice-tile-clinical-safety-hazard-log')), findsOneWidget);
    await app.go('All courses');
    await app.tapText(itsm);
    expect(find.byKey(const Key('practice-tile-clinical-safety-hazard-log')), findsOneWidget);
    await app.close();
  });
}
