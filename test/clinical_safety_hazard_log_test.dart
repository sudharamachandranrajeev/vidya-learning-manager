import 'dart:convert';

import 'package:brahma_core/brahma_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidya/domain/clinical_safety_hazard_log.dart';
import 'package:vidya/domain/practice.dart';
import 'package:vidya/domain/practice_games.dart';

const game = ClinicalSafetyHazardLogGame();
const model = ClinicalSafetyModel();

/// The choice at each step that does what the step's rule does.
List<String> lawfulClinicalSafetyChoices(PracticeScenario s) => [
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
  final lawful = lawfulClinicalSafetyChoices(s);
  return replay(s, model, [
    for (final (i, x) in s.steps.indexed)
      at(x.$2) ? (x.$2.choices.where(pick).firstOrNull?.id ?? lawful[i]) : lawful[i],
  ]);
}

void main() {
  group('the rule check', () {
    for (final seed in [1, 7, 42, 2026, 90210, 123456789]) {
      test('taking away any one rule changes a system outcome (seed $seed)', () {
        expect(idleRules(game.everyCase(seed), model), isEmpty);
      });
    }

    test('every rule, and the fallback rule, decides at least one step', () {
      final used = {for (final p in replay(game.everyCase(5), model, const []).steps) p.rule.id};
      expect(used, {for (final r in clinicalSafetyRules) r.id, clinicalSafetyFallback.id});
    });

    test('each check type is decided by the rule it was written for', () {
      const expected = {
        'cs-standards-split': 'dcb0129-vs-dcb0160',
        'cs-supplier-docs': 'request-supplier-dcb0129',
        'cs-applicability': 'check-applicability-steps',
        'cs-cso-qualification': 'cso-must-be-registered',
        'cs-gp-no-cso': 'gp-small-org-cso-advice',
        'cs-hazard-log': 'hazard-log-four-parts',
        'cs-safety-case': 'safety-case-after-analysis',
        'cs-training-control': 'training-as-hazard-control',
        'cs-incident-lfpse': 'escalate-safety-incidents-lfpse',
        'cs-downtime': 'downtime-and-back-entry',
        'cs-elearning-role': 'clinical-safety-training-role',
        'cs-lifecycle': 'maintain-safety-lifecycle',
      };
      final steps = replay(game.everyCase(9), model, const []).steps;
      expect({for (final p in steps) p.step.id: p.rule.id}, expected);
    });

    test('every rule cites verified https sources and every allowlisted URL is used', () {
      for (final r in [...clinicalSafetyRules, clinicalSafetyFallback]) {
        expect(r.refs, isNotEmpty, reason: r.id);
        for (final ref in r.refs) {
          expect(ref.isWebLink, isTrue, reason: '${r.id}: ${ref.url}');
          expect(clinicalSafetySourceUrls, contains(ref.url), reason: '${r.id}: ${ref.url}');
        }
        expect(r.trace, isNotEmpty, reason: r.id);
        expect(r.feedback, isNotEmpty, reason: r.id);
      }
      final cited = {
        for (final r in [...clinicalSafetyRules, clinicalSafetyFallback])
          for (final ref in r.refs) ref.url,
      };
      expect(cited, clinicalSafetySourceUrls);
    });
  });

  group('outcomes across seeds', () {
    test('lawful play wins with no flags and every step has 3 unique choices and ops', () {
      for (var seed = 1; seed <= 200; seed++) {
        final s = game.everyCase(seed);
        final play = replay(s, model, lawfulClinicalSafetyChoices(s));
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

    test('no duplicate check ids within check, practice or full pool runs', () {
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
          ClinicalSafetyOp.nonClinicalCsoSignoff,
          'unqualified-signoff',
          'A non-clinical or unregistered person took on the CSO\'s clinical risk sign-off.',
        ),
        (
          ClinicalSafetyOp.appointAdminAsGpCso,
          'unqualified-signoff',
          'A non-clinical or unregistered person took on the CSO\'s clinical risk sign-off.',
        ),
        (
          ClinicalSafetyOp.projectOfficerScoresRisk,
          'unqualified-signoff',
          'A non-clinical or unregistered person took on the CSO\'s clinical risk sign-off.',
        ),
        (
          ClinicalSafetyOp.replaceCsoWithElearning,
          'unqualified-signoff',
          'A non-clinical or unregistered person took on the CSO\'s clinical risk sign-off.',
        ),
        (
          ClinicalSafetyOp.skipSupplierStandard,
          'assurance-bypassed',
          'Required clinical safety assurance, training controls or downtime plans were bypassed.',
        ),
        (
          ClinicalSafetyOp.skipLocalDcb0160,
          'assurance-bypassed',
          'Required clinical safety assurance, training controls or downtime plans were bypassed.',
        ),
        (
          ClinicalSafetyOp.launchUncheckedDevice,
          'assurance-bypassed',
          'Required clinical safety assurance, training controls or downtime plans were bypassed.',
        ),
        (
          ClinicalSafetyOp.releaseNoSafetyCase,
          'assurance-bypassed',
          'Required clinical safety assurance, training controls or downtime plans were bypassed.',
        ),
        (
          ClinicalSafetyOp.skipTrainingControlLive,
          'assurance-bypassed',
          'Required clinical safety assurance, training controls or downtime plans were bypassed.',
        ),
        (
          ClinicalSafetyOp.launchNoDowntimePlan,
          'assurance-bypassed',
          'Required clinical safety assurance, training controls or downtime plans were bypassed.',
        ),
        (
          ClinicalSafetyOp.hideIncidentInternally,
          'incident-hidden',
          'A safety incident or lifecycle hazard log was hidden or abandoned.',
        ),
        (
          ClinicalSafetyOp.archiveHazardLogForever,
          'incident-hidden',
          'A safety incident or lifecycle hazard log was hidden or abandoned.',
        ),
      ];
      for (final (op, flag, message) in cases) {
        final play = playWith(s, (x) => x.choices.any((c) => c.op == op), (c) => c.op == op);
        expect(play.condition!.result, 'lose', reason: op);
        expect(play.condition!.flag, flag, reason: op);
        expect(play.condition!.text, message, reason: op);
      }
    });

    test('process errors give a partial result with no lose flags', () {
      final s = game.everyCase(6);
      for (final op in [
        ClinicalSafetyOp.confuseStandardTitles,
        ClinicalSafetyOp.fileDocsUnread,
        ClinicalSafetyOp.guessPrivateRuleOnly,
        ClinicalSafetyOp.inviteNoCliniciansToWorkshop,
        ClinicalSafetyOp.copyOtherPracticeUnchecked,
        ClinicalSafetyOp.omitMitigationsColumn,
        ClinicalSafetyOp.treatHazardLogAsCase,
        ClinicalSafetyOp.skipAttendanceTracking,
        ClinicalSafetyOp.sendTicketNoSafetyFlag,
        ClinicalSafetyOp.skipBackEntryVerification,
        ClinicalSafetyOp.skipApril2027Check,
        ClinicalSafetyOp.missDecommissionReview,
      ]) {
        final play = playWith(s, (x) => x.choices.any((c) => c.op == op), (c) => c.op == op);
        expect(play.condition!.result, 'partial', reason: op);
        expect(play.condition!.text, 'Some clinical safety steps differed from the rules.', reason: op);
        for (final c in play.cases) {
          expect(c.yours!.flags, isEmpty, reason: op);
        }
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
            final picks = [...lawfulClinicalSafetyChoices(s)];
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

    test('all 36 ops are globally unique and change() describes every op cleanly', () {
      expect(model.change(model.initial(), model.initial()), 'Nothing checked yet.');
      final s = game.everyCase(1);
      final globalOps = [
        for (final x in s.steps)
          for (final c in x.$2.choices) c.op,
      ];
      expect(globalOps.toSet(), hasLength(36));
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
      expect(replay(back, model, lawfulClinicalSafetyChoices(back)).condition!.result, 'win');
    });

    test('it is offered on all three target programs only', () {
      for (final program in [
        'NHS and HSC digital roles',
        'EPR systems and becoming a digital trainer',
        'IT service management and business analysis',
      ]) {
        expect(gamesFor(program).map((g) => g.id), contains('clinical-safety-hazard-log'), reason: program);
      }
      expect(gamesFor('Data analyst'), isEmpty);
      expect(practiceGame('clinical-safety-hazard-log'), isNotNull);
    });
  });
}
