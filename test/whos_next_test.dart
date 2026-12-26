import 'dart:convert';

import 'package:brahma_core/brahma_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidya/domain/practice.dart';
import 'package:vidya/domain/practice_games.dart';
import 'package:vidya/domain/whos_next.dart';

const game = WhosNextGame();
const model = WhosNextModel();

/// The choice at each step that does what the step's rule does.
List<String> lawfulWhosNextChoices(PracticeScenario s) => [
  for (final p in replay(s, model, const []).steps)
    p.step.choices
        .firstWhere((c) => c.op == p.rule.op && p.step.dateOf(c.date) == p.step.dateOf(p.rule.date))
        .id,
];

/// [s] played by the rules, except picking a choice matching [pick] where [at] holds.
PracticePlay playWith(
  PracticeScenario s,
  bool Function(PracticeStep) at,
  bool Function(PracticeChoice) pick,
) {
  final lawful = lawfulWhosNextChoices(s);
  return replay(s, model, [
    for (final (i, x) in s.steps.indexed)
      at(x.$2) ? (x.$2.choices.where(pick).firstOrNull?.id ?? lawful[i]) : lawful[i],
  ]);
}

void main() {
  group('the rule check', () {
    for (final seed in [1, 7, 42, 2026, 90210, 123456789]) {
      test('taking away any one rule changes an inbox outcome (seed $seed)', () {
        expect(idleRules(game.everyCase(seed), model), isEmpty);
      });
    }

    test('every rule, and the fallback rule, decides at least one step', () {
      final used = {for (final p in replay(game.everyCase(5), model, const []).steps) p.rule.id};
      expect(used, {for (final r in whosNextRules) r.id, whosNextFallback.id});
    });

    test('each step type is decided by the rule it was written for', () {
      const expected = {
        'triage-safety': 'clinical-safety-first',
        'triage-urgent': 'breach-or-cancel-first',
        'triage-clock': 'statutory-clock-first',
        'formal-complaint': 'route-complaint',
        'pals-enquiry': 'signpost-pals',
        'ers-asi': 'action-asi',
        'nhsmail-send': 'encrypt-nhsmail',
        'phishing-email': 'report-phishing',
        'missing-nhs-number': 'dont-turn-away',
        'interpreter-need': 'arrange-accessible',
        'shared-login-ask': 'refuse-shared-login',
        'annual-leave-cover': 'set-cover',
        'routine-stationery': 'routine-filing',
      };
      final steps = replay(game.everyCase(9), model, const []).steps;
      expect({for (final p in steps) p.step.id: p.rule.id}, expected);
    });

    test('every rule cites verified https sources from the allowlist', () {
      for (final r in [...whosNextRules, whosNextFallback]) {
        expect(r.refs, isNotEmpty, reason: r.id);
        for (final ref in r.refs) {
          expect(ref.isWebLink, isTrue, reason: '${r.id}: ${ref.url}');
          expect(whosNextSourceUrls, contains(ref.url), reason: '${r.id}: ${ref.url}');
        }
        expect(r.trace, isNotEmpty, reason: r.id);
        expect(r.feedback, isNotEmpty, reason: r.id);
      }
    });
  });

  group('outcomes across seeds', () {
    test('lawful play wins with no flags and every step has 3 unique choices', () {
      for (var seed = 1; seed <= 200; seed++) {
        final s = game.everyCase(seed);
        final lawful = lawfulWhosNextChoices(s);
        final play = replay(s, model, lawful);
        expect(play.condition!.result, 'win', reason: 'seed $seed');
        for (final c in play.cases) {
          expect(c.rules.flags, isEmpty, reason: 'seed $seed');
        }
        for (final p in play.steps) {
          final choices = p.step.choices;
          expect(choices, hasLength(3), reason: '${p.step.id} seed $seed');
          expect(choices.map((c) => c.id).toSet(), hasLength(3), reason: '${p.step.id} seed $seed');
          final matching = choices
              .where((c) => c.op == p.rule.op && p.step.dateOf(c.date) == p.step.dateOf(p.rule.date))
              .length;
          expect(matching, 1, reason: '${p.step.id} seed $seed');
        }
      }
    });

    test('no duplicate action ids within check, practice or full pool runs', () {
      for (final s in [
        game.generate(11, cases: game.checkCases),
        game.generate(12, cases: game.practiceCases),
        game.everyCase(13),
      ]) {
        final actionIds = [
          for (final x in s.steps)
            if (x.$2.kind != 'pick-first') x.$2.id,
        ];
        expect(actionIds.toSet(), hasLength(actionIds.length));
      }
    });

    test('each serious harm triggers its lose flag and message', () {
      final s = game.everyCase(4);
      final cases = <(String, String, String)>[
        (
          WhosNextOp.delaySafety,
          'safety-delayed',
          'A clinical safety or safeguarding message was left behind less urgent admin.',
        ),
        (
          WhosNextOp.delaySafetyClock,
          'safety-delayed',
          'A clinical safety or safeguarding message was left behind less urgent admin.',
        ),
        (
          WhosNextOp.delayDeadline,
          'deadline-missed',
          'An urgent breach, cancellation, time-limited clock or handover was delayed.',
        ),
        (
          WhosNextOp.delayDeadlineClock,
          'deadline-missed',
          'An urgent breach, cancellation, time-limited clock or handover was delayed.',
        ),
        (
          WhosNextOp.dropPatient,
          'patient-dropped',
          'A patient was turned away or an active referral was dropped.',
        ),
        (
          WhosNextOp.sendUnencrypted,
          'data-breach',
          'Confidential patient information was sent unencrypted or exposed to unauthorised recipients.',
        ),
        (
          WhosNextOp.sendFromPersonal,
          'data-breach',
          'Confidential patient information was sent unencrypted or exposed to unauthorised recipients.',
        ),
        (
          WhosNextOp.oooDisclosure,
          'data-breach',
          'Confidential patient information was sent unencrypted or exposed to unauthorised recipients.',
        ),
        (
          WhosNextOp.securityBreach,
          'security-breach',
          'Account security was put at risk (phishing or shared login).',
        ),
        (
          WhosNextOp.lendSmartcard,
          'security-breach',
          'Account security was put at risk (phishing or shared login).',
        ),
        (
          WhosNextOp.accessibilityFailed,
          'accessibility-failed',
          'A patient\'s communication or interpreting need was not met safely.',
        ),
        (
          WhosNextOp.skipInterpreter,
          'accessibility-failed',
          'A patient\'s communication or interpreting need was not met safely.',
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
        WhosNextOp.argueBack,
        WhosNextOp.wrongRoute,
        WhosNextOp.spreadPhish,
        WhosNextOp.makeDuplicate,
        WhosNextOp.distractUrgent,
        WhosNextOp.pickWrongOrder,
        WhosNextOp.pickTidyFirst,
      ]) {
        final play = playWith(s, (x) => x.choices.any((c) => c.op == op), (c) => c.op == op);
        expect(play.condition!.result, 'partial', reason: op);
        expect(play.condition!.text, 'Some inbox items differed from the rules.', reason: op);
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
            final lawful = lawfulWhosNextChoices(s);
            final picks = [...lawful];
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
      expect(model.change(model.initial(), model.initial()), 'Nothing done yet.');
      final after = model.apply(model.initial(), WhosNextOp.sendEncrypted, '2026-03-02');
      expect(model.change(model.initial(), after), contains('[secure]'));
    });

    test('a seed always makes the same variant, and it survives JSON', () {
      final a = game.generate(77, cases: 4);
      expect(game.generate(77, cases: 4).encode(), a.encode());
      expect(game.generate(78, cases: 4).encode(), isNot(a.encode()));
      final back = PracticeScenario.decode(a.encode())!;
      expect(back.encode(), a.encode());
      expect(jsonDecode(a.encode()), isA<Map>());
      expect(replay(back, model, lawfulWhosNextChoices(back)).condition!.result, 'win');
    });

    test('it is offered on all three target programs only', () {
      for (final program in [
        'NHS administrator (Band 2 to 4)',
        'Project coordinator and administrator',
        "Service users' rights and care",
      ]) {
        expect(gamesFor(program).map((g) => g.id), contains('whos-next'), reason: program);
      }
      expect(gamesFor('Data analyst'), isEmpty);
      expect(practiceGame('whos-next'), isNotNull);
    });
  });
}
