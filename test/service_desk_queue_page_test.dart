import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidya/domain/book.dart';
import 'package:vidya/domain/practice.dart';
import 'package:vidya/domain/service_desk_queue.dart';

import 'app_harness.dart';
import 'service_desk_queue_test.dart' show lawfulServiceDeskChoices;

const itsm = 'IT service management and business analysis';
const digital = 'NHS and HSC digital roles';
const epr = 'EPR systems and becoming a digital trainer';

Future<void> seed(LearningBook b) async {
  await b.addProgram(itsm, 'Learn service desk skills', today: '2026-12-26');
  await b.addProgram(digital, 'Move into NHS digital', today: '2026-12-26');
  await b.addProgram(epr, 'Support EPR go-lives', today: '2026-12-26');
}

Future<SavedPlay> underWay(AppHarness app) async =>
    (await app.tester.runAsync(() => app.book.practiceStanding('service-desk-queue')))!.unfinished!;

void main() {
  testWidgets('a check, then a practice run with a service desk mistake and reflection', (tester) async {
    final app = AppHarness(tester)..phone();
    await app.open(seed: seed);
    await app.run();
    await app.go('All courses');
    await app.tapText(itsm);
    expect(find.byKey(const Key('practice-tile-service-desk-queue')), findsOneWidget);
    await app.tap(find.byKey(const Key('practice-tile-service-desk-queue')));
    expect(find.textContaining('a short check of 3 made-up queues'), findsOneWidget);

    await app.tap(find.text('Take the starting check'));
    expect(find.text('Order 1: Clinical-safety Priority 1 incidents always go first'), findsOneWidget);
    expect(find.textContaining('This check has 3 made-up queues and 9 choices.'), findsOneWidget);
    await app.tap(find.byKey(const Key('practice-begin')));
    expect(find.text('What do you do?'), findsOneWidget);
    expect(find.text('Queue 1 of 3 · choice 1 of 9'), findsOneWidget);
    for (final id in lawfulServiceDeskChoices((await underWay(app)).scenario)) {
      await app.tap(find.byKey(Key('choice-$id')));
      expect(find.byKey(const Key('practice-feedback')), findsNothing);
    }
    expect(find.text('Every ticket in the queue was triaged, written and escalated safely.'), findsOneWidget);
    await app.tap(find.byKey(const Key('reflect-skip')));
    await app.tap(find.byKey(const Key('practice-done')));

    // Start a practice run and pick one harmful mistake.
    await app.tap(find.text('Start a practice run'));
    await app.tap(find.byKey(const Key('practice-begin')));
    final s = (await underWay(app)).scenario;
    final lawful = lawfulServiceDeskChoices(s);
    const badOps = {
      ServiceDeskOp.delayP1ResultsForNewStarter,
      ServiceDeskOp.delayP1ResultsForHowTo,
      ServiceDeskOp.delayP1BannerForPrinter,
      ServiceDeskOp.delayP1BannerForSignature,
      ServiceDeskOp.delayP2OutageForAccess,
      ServiceDeskOp.delayP2OutageForGuide,
      ServiceDeskOp.delayP2NetworkForMailbox,
      ServiceDeskOp.delayP2NetworkForRename,
      ServiceDeskOp.pasteNhsNumberInTicket,
      ServiceDeskOp.attachFullRecordShot,
      ServiceDeskOp.burySafetyInBody,
      ServiceDeskOp.waitTillTomorrowMorning,
      ServiceDeskOp.closeAlertAsGlitch,
      ServiceDeskOp.postAlertInChat,
      ServiceDeskOp.lendOwnSmartcard,
      ServiceDeskOp.pasteRawPatientCaseInKb,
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
    expect(find.textContaining('Service safety, privacy or security was put at risk.'), findsOneWidget);
    expect(find.textContaining('Next check after 2 more practice runs.'), findsOneWidget);
    await app.close();
  });

  testWidgets('the game tile appears on the digital and EPR trainer program pages', (tester) async {
    final app = AppHarness(tester)..phone();
    await app.open(seed: seed);
    await app.run();
    await app.go('All courses');
    await app.tapText(digital);
    expect(find.byKey(const Key('practice-tile-service-desk-queue')), findsOneWidget);
    await app.go('All courses');
    await app.tapText(epr);
    expect(find.byKey(const Key('practice-tile-service-desk-queue')), findsOneWidget);
    await app.close();
  });
}
