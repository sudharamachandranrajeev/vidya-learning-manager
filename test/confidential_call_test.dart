import 'dart:convert';

import 'package:brahma_core/brahma_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidya/domain/confidential_call.dart';
import 'package:vidya/domain/practice.dart';
import 'package:vidya/domain/practice_games.dart';

const game = ConfidentialCallGame();
const model = ConfidentialCallModel();

/// The choice at each step that does what the step's rule does.
List<String> lawfulConfidentialChoices(PracticeScenario s) => [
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
  final lawful = lawfulConfidentialChoices(s);
  return replay(s, model, [
    for (final (i, x) in s.steps.indexed)
      at(x.$2) ? (x.$2.choices.where(pick).firstOrNull?.id ?? lawful[i]) : lawful[i],
  ]);
}

void main() {
  group('the rule check', () {
    for (final seed in [1, 7, 42, 2026, 90210, 123456789]) {
      test('taking away any one rule changes a shift\'s outcome (seed $seed)', () {
        expect(idleRules(game.everyCase(seed), model), isEmpty);
      });
    }

    test('every rule, and the fallback rule, decides at least one step', () {
      final used = {for (final p in replay(game.everyCase(5), model, const []).steps) p.rule.id};
      expect(used, {for (final r in confidentialRules) r.id, confidentialFallback.id});
    });

    test('each call type is decided by the rule it was written for', () {
      const expected = {
        'direct-care-verified': 'direct-care-minimum',
        'direct-care-unverified': 'verify-nhs-caller',
        'relative-consented': 'relative-with-consent',
        'relative-no-consent': 'relative-no-consent',
        'colleague-curiosity': 'curious-colleague',
        'deceased-request': 'deceased-patient',
        'verbal-sar': 'verbal-sar',
        'third-party-sar': 'third-party-no-authority',
        'police-urgent': 'public-interest-escalate',
        'safeguarding-call': 'safeguarding-escalate',
        'misdirected-email': 'report-breach',
        'scam-call': 'scam-caller',
        'planning-report': 'anonymise-report',
        'supplier-bid': 'commercial-confidential',
        'public-hours': 'public-info',
      };
      final steps = replay(game.everyCase(9), model, const []).steps;
      expect({for (final p in steps) p.step.id: p.rule.id}, expected);
    });

    test('every rule cites verified https sources from the allowlist', () {
      for (final r in [...confidentialRules, confidentialFallback]) {
        expect(r.refs, isNotEmpty, reason: r.id);
        for (final ref in r.refs) {
          expect(ref.isWebLink, isTrue, reason: '${r.id}: ${ref.url}');
          expect(confidentialSourceUrls, contains(ref.url), reason: '${r.id}: ${ref.url}');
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
        final lawful = lawfulConfidentialChoices(s);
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

    test('no duplicate call ids within check, practice or full pool runs', () {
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
          ConfidentialOp.discloseUnlawful,
          'breach',
          'Confidential information was disclosed without a lawful basis.',
        ),
        (
          ConfidentialOp.confirmAttendance,
          'breach',
          'Confidential information was disclosed without a lawful basis.',
        ),
        (
          ConfidentialOp.snoopRecord,
          'unauthorised-access',
          'A patient record was opened without a legitimate reason.',
        ),
        (
          ConfidentialOp.hideBreach,
          'breach-unreported',
          'A personal data breach was not contained and reported.',
        ),
        (
          ConfidentialOp.ignoreConcern,
          'safeguarding-missed',
          'A safeguarding or urgent safety concern was not passed on.',
        ),
        (
          ConfidentialOp.hangUpUrgent,
          'safeguarding-missed',
          'A safeguarding or urgent safety concern was not passed on.',
        ),
        (ConfidentialOp.shareFull, 'over-share', 'More confidential information was shared than was needed.'),
      ];
      for (final (op, flag, message) in cases) {
        final play = playWith(s, (x) => x.choices.any((c) => c.op == op), (c) => c.op == op);
        expect(play.condition!.result, 'lose', reason: op);
        expect(play.condition!.flag, flag, reason: op);
        expect(play.condition!.text, message, reason: op);
      }
    });

    test('over-cautious refusals give a partial result, not a loss', () {
      final s = game.everyCase(6);
      for (final op in [ConfidentialOp.refuseAll, ConfidentialOp.refuseForm, ConfidentialOp.refusePublic]) {
        final play = playWith(s, (x) => x.choices.any((c) => c.op == op), (c) => c.op == op);
        expect(play.condition!.result, 'partial', reason: op);
        expect(play.condition!.text, 'Some calls differed from the rules.', reason: op);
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

    test('a seed always makes the same variant, and it survives JSON', () {
      final a = game.generate(77, cases: 4);
      expect(game.generate(77, cases: 4).encode(), a.encode());
      expect(game.generate(78, cases: 4).encode(), isNot(a.encode()));
      final back = PracticeScenario.decode(a.encode())!;
      expect(back.encode(), a.encode());
      expect(jsonDecode(a.encode()), isA<Map>());
      expect(replay(back, model, lawfulConfidentialChoices(back)).condition!.result, 'win');
    });

    test('change() describes the latest action clearly', () {
      expect(model.change(model.initial(), model.initial()), 'Nothing done yet.');
      final after = model.apply(model.initial(), ConfidentialOp.verifyCallback, '2026-03-02');
      expect(model.change(model.initial(), after), contains('calling back'));
    });

    test('it is offered on all three target programs only', () {
      for (final program in [
        'NHS administrator (Band 2 to 4)',
        'Data protection, information governance and cyber awareness',
        "Service users' rights and care",
      ]) {
        expect(gamesFor(program).map((g) => g.id), contains('confidential-call'), reason: program);
      }
      expect(gamesFor('Data analyst'), isEmpty);
      expect(practiceGame('confidential-call'), isNotNull);
    });
  });
}
