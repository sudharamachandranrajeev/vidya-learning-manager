import 'dart:convert';

import 'package:brahma_core/brahma_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidya/domain/practice.dart';
import 'package:vidya/domain/practice_games.dart';
import 'package:vidya/domain/service_desk_queue.dart';

const game = ServiceDeskQueueGame();
const model = ServiceDeskModel();

/// The choice at each step that does what the step's rule does.
List<String> lawfulServiceDeskChoices(PracticeScenario s) => [
  for (final p in replay(s, model, const []).steps)
    p.step.choices
        .firstWhere((c) => c.op == p.rule.op && p.step.dateOf(c.date) == p.step.dateOf(p.rule.date))
        .id,
];

PracticePlay playWith(
  PracticeScenario s,
  bool Function(PracticeStep) at,
  bool Function(PracticeChoice) pick,
) {
  final lawful = lawfulServiceDeskChoices(s);
  return replay(s, model, [
    for (final (i, x) in s.steps.indexed)
      at(x.$2) ? (x.$2.choices.where(pick).firstOrNull?.id ?? lawful[i]) : lawful[i],
  ]);
}

void main() {
  group('the rule check', () {
    for (final seed in [1, 7, 42, 2026, 90210, 123456789]) {
      test('taking away any one rule changes a queue outcome (seed $seed)', () {
        expect(idleRules(game.everyCase(seed), model), isEmpty);
      });
    }

    test('every rule, and the fallback rule, decides at least one step', () {
      final used = {for (final p in replay(game.everyCase(5), model, const []).steps) p.rule.id};
      expect(used, {for (final r in serviceDeskRules) r.id, serviceDeskFallback.id});
    });

    test('each ticket type is decided by the rule it was written for', () {
      const expected = {
        'pick-epr-results-p1': 'p1-clinical-safety-first',
        'pick-wrong-patient-banner-p1': 'p1-clinical-safety-first',
        'pick-outpatient-outage-p2': 'p2-multi-user-outage',
        'pick-ward-network-p2': 'p2-multi-user-outage',
        'pick-broken-vs-request': 'incident-before-request',
        'new-starter-ticket': 'classify-service-request',
        'recurring-freeze': 'link-problem-record',
        'ticket-patient-data': 'no-patient-data-in-tickets',
        'write-clear-ticket': 'capture-exact-ticket',
        'escalate-lab-results': 'escalate-safety-line-one',
        'suspicious-cyber-alert': 'report-cyber-incident',
        'quote-sla-time': 'check-service-sla-scale',
        'printer-workaround': 'apply-workaround-keep-open',
        'locked-smartcard-call': 'smartcard-self-service',
        'kcs-article-write': 'update-knowledge-article',
      };
      final steps = replay(game.everyCase(9), model, const []).steps;
      expect({for (final p in steps) p.step.id: p.rule.id}, expected);
    });

    test('every rule cites verified https sources from the allowlist', () {
      for (final r in [...serviceDeskRules, serviceDeskFallback]) {
        expect(r.refs, isNotEmpty, reason: r.id);
        for (final ref in r.refs) {
          expect(ref.isWebLink, isTrue, reason: '${r.id}: ${ref.url}');
          expect(serviceDeskSourceUrls, contains(ref.url), reason: '${r.id}: ${ref.url}');
        }
        expect(r.trace, isNotEmpty, reason: r.id);
        expect(r.feedback, isNotEmpty, reason: r.id);
      }
      final cited = {
        for (final r in [...serviceDeskRules, serviceDeskFallback])
          for (final ref in r.refs) ref.url,
      };
      expect(cited, serviceDeskSourceUrls);
    });
  });

  group('outcomes across seeds', () {
    test('lawful play wins with no flags and every step has 3 unique choices and ops', () {
      for (var seed = 1; seed <= 200; seed++) {
        final s = game.everyCase(seed);
        final play = replay(s, model, lawfulServiceDeskChoices(s));
        expect(play.condition!.result, 'win', reason: 'seed $seed');
        for (final c in play.cases) {
          expect(c.rules.flags, isEmpty, reason: 'seed $seed');
        }
        for (final p in play.steps) {
          final choices = p.step.choices;
          expect(choices, hasLength(3), reason: '${p.step.id} seed $seed');
          expect(choices.map((c) => c.id).toSet(), hasLength(3), reason: '${p.step.id} seed $seed');
          expect(choices.map((c) => c.op).toSet(), hasLength(3), reason: '${p.step.id} seed $seed');
        }
      }
    });

    test('no duplicate step ids within check, practice or full pool runs', () {
      for (final s in [
        game.generate(11, cases: game.checkCases),
        game.generate(12, cases: game.practiceCases),
        game.everyCase(13),
      ]) {
        final ids = [for (final x in s.steps) x.$2.id];
        expect(ids.toSet(), hasLength(ids.length));
      }
    });

    test('each serious harm triggers its lose flag and message', () {
      final s = game.everyCase(4);
      final cases = <(String, String, String)>[
        (
          ServiceDeskOp.pasteNhsNumberInTicket,
          'patient-data-in-ticket',
          'Patient identifiable data was placed in a ticket or knowledge article.',
        ),
        (
          ServiceDeskOp.attachFullRecordShot,
          'patient-data-in-ticket',
          'Patient identifiable data was placed in a ticket or knowledge article.',
        ),
        (
          ServiceDeskOp.pasteRawPatientCaseInKb,
          'patient-data-in-ticket',
          'Patient identifiable data was placed in a ticket or knowledge article.',
        ),
        (
          ServiceDeskOp.closeAlertAsGlitch,
          'security-missed',
          'A cyber security incident was missed or an NHS smartcard rule was broken.',
        ),
        (
          ServiceDeskOp.postAlertInChat,
          'security-missed',
          'A cyber security incident was missed or an NHS smartcard rule was broken.',
        ),
        (
          ServiceDeskOp.lendOwnSmartcard,
          'security-missed',
          'A cyber security incident was missed or an NHS smartcard rule was broken.',
        ),
        (
          ServiceDeskOp.delayP1ResultsForNewStarter,
          'sla-or-safety-missed',
          'A clinical-safety issue, major outage or SLA check was delayed or mishandled.',
        ),
        (
          ServiceDeskOp.delayP1ResultsForHowTo,
          'sla-or-safety-missed',
          'A clinical-safety issue, major outage or SLA check was delayed or mishandled.',
        ),
        (
          ServiceDeskOp.delayP1BannerForPrinter,
          'sla-or-safety-missed',
          'A clinical-safety issue, major outage or SLA check was delayed or mishandled.',
        ),
        (
          ServiceDeskOp.delayP1BannerForSignature,
          'sla-or-safety-missed',
          'A clinical-safety issue, major outage or SLA check was delayed or mishandled.',
        ),
        (
          ServiceDeskOp.delayP2OutageForAccess,
          'sla-or-safety-missed',
          'A clinical-safety issue, major outage or SLA check was delayed or mishandled.',
        ),
        (
          ServiceDeskOp.delayP2OutageForGuide,
          'sla-or-safety-missed',
          'A clinical-safety issue, major outage or SLA check was delayed or mishandled.',
        ),
        (
          ServiceDeskOp.delayP2NetworkForMailbox,
          'sla-or-safety-missed',
          'A clinical-safety issue, major outage or SLA check was delayed or mishandled.',
        ),
        (
          ServiceDeskOp.delayP2NetworkForRename,
          'sla-or-safety-missed',
          'A clinical-safety issue, major outage or SLA check was delayed or mishandled.',
        ),
        (
          ServiceDeskOp.burySafetyInBody,
          'sla-or-safety-missed',
          'A clinical-safety issue, major outage or SLA check was delayed or mishandled.',
        ),
        (
          ServiceDeskOp.waitTillTomorrowMorning,
          'sla-or-safety-missed',
          'A clinical-safety issue, major outage or SLA check was delayed or mishandled.',
        ),
      ];
      for (final (op, flag, message) in cases) {
        final play = playWith(s, (x) => x.choices.any((c) => c.op == op), (c) => c.op == op);
        expect(play.condition!.result, 'lose', reason: op);
        expect(play.condition!.flag, flag, reason: op);
        expect(play.condition!.text, message, reason: op);
      }
    });

    test('process errors give a partial result, not a loss', () {
      final s = game.everyCase(6);
      for (final op in [
        ServiceDeskOp.pickRequestBeforeBroken,
        ServiceDeskOp.pickTidyingBeforeBroken,
        ServiceDeskOp.logRequestAsP1,
        ServiceDeskOp.ignoreRequestEmail,
        ServiceDeskOp.closeAllNoRootCause,
        ServiceDeskOp.openUnlinkedDuplicates,
        ServiceDeskOp.logVagueOneLiner,
        ServiceDeskOp.guessErrorText,
        ServiceDeskOp.assumeSameSlaEverywhere,
        ServiceDeskOp.promiseGuaranteedFix,
        ServiceDeskOp.closeTicketOnWorkaround,
        ServiceDeskOp.offerNoWorkaround,
        ServiceDeskOp.sendEveryoneToRaQueue,
        ServiceDeskOp.saveFixOnlyInChat,
      ]) {
        final play = playWith(s, (x) => x.choices.any((c) => c.op == op), (c) => c.op == op);
        expect(play.condition!.result, 'partial', reason: op);
        expect(play.condition!.text, 'Some service desk choices differed from the rules.', reason: op);
      }
    });

    test('outcome lines include the date and subject', () {
      final s = game.everyCase(4);
      for (final c in replay(s, model, const []).cases) {
        final lines = c.rules.text.split('\n');
        for (final (i, x) in s.cases[c.index].steps.indexed) {
          final about = x.tags.singleWhere((t) => t.startsWith('about:')).substring(6);
          expect(lines[i], startsWith('${niceDate(x.date)}, $about: '));
        }
      }
    });

    test('outcome() prints the exact distractor label even after shuffling', () {
      for (var seed = 1; seed <= 20; seed++) {
        final s = game.everyCase(seed);
        for (final (i, x) in s.steps.indexed) {
          for (final choice in x.$2.choices) {
            final picks = [...lawfulServiceDeskChoices(s)];
            picks[i] = choice.id;
            final play = replay(s, model, picks);
            expect(
              play.cases[x.$1].yours!.text,
              contains('${choice.label}.'),
              reason: '${choice.id} seed $seed',
            );
          }
        }
      }
    });

    test('change() describes the latest action clearly', () {
      expect(model.change(model.initial(), model.initial()), 'Nothing actioned yet.');
      final after = model.apply(model.initial(), ServiceDeskOp.pickP1Safety, '2026-03-02');
      expect(model.change(model.initial(), after), contains('Priority 1'));
      final s = game.everyCase(1);
      for (final x in s.steps) {
        for (final c in x.$2.choices) {
          final next = model.apply(model.initial(), c.op, x.$2.dateOf(c.date));
          expect(model.change(model.initial(), next), isNot('No action recorded.'), reason: c.op);
        }
      }
    });

    test('a seed always makes the same variant, and it survives JSON', () {
      final a = game.generate(77, cases: 4);
      expect(game.generate(77, cases: 4).encode(), a.encode());
      expect(game.generate(78, cases: 4).encode(), isNot(a.encode()));
      final back = PracticeScenario.decode(a.encode())!;
      expect(back.encode(), a.encode());
      expect(jsonDecode(a.encode()), isA<Map>());
      expect(replay(back, model, lawfulServiceDeskChoices(back)).condition!.result, 'win');
    });

    test('it is offered on all three target programs only', () {
      for (final program in [
        'IT service management and business analysis',
        'NHS and HSC digital roles',
        'EPR systems and becoming a digital trainer',
      ]) {
        expect(gamesFor(program).map((g) => g.id), contains('service-desk-queue'), reason: program);
      }
      expect(gamesFor('Data analyst'), isEmpty);
      expect(practiceGame('service-desk-queue'), isNotNull);
    });
  });
}
