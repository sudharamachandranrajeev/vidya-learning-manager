import 'dart:convert';

import 'package:brahma_core/brahma_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidya/domain/clean_the_list.dart';
import 'package:vidya/domain/practice.dart';
import 'package:vidya/domain/practice_games.dart';

const game = CleanTheListGame();
const model = CleanListModel();

/// The choice at each step that does what the step's rule does.
List<String> lawfulCleanListChoices(PracticeScenario s) => [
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
  final lawful = lawfulCleanListChoices(s);
  return replay(s, model, [
    for (final (i, x) in s.steps.indexed)
      at(x.$2) ? (x.$2.choices.where(pick).firstOrNull?.id ?? lawful[i]) : lawful[i],
  ]);
}

void main() {
  group('the rule check', () {
    for (final seed in [1, 7, 42, 2026, 90210, 123456789]) {
      test('taking away any one rule changes a list outcome (seed $seed)', () {
        expect(idleRules(game.everyCase(seed), model), isEmpty);
      });
    }

    test('every rule, and the fallback rule, decides at least one step', () {
      final used = {for (final p in replay(game.everyCase(5), model, const []).steps) p.rule.id};
      expect(used, {for (final r in cleanListRules) r.id, cleanListFallback.id});
    });

    test('each issue type is decided by the rule it was written for', () {
      const expected = {
        'sort-one-column': 'sort-expand-selection',
        'nhs-number-sci': 'nhs-number-format',
        'duplicate-row': 'duplicate-patient-rows',
        'filter-specialty': 'filter-vs-delete',
        'priority-typos': 'validate-dropdowns',
        'stale-sum-range': 'audit-formula-totals',
        'xlookup-na': 'xlookup-no-match',
        'dna-prior-notice': 'dna-vs-cancel-code',
        'hidden-columns-export': 'strip-hidden-columns',
        'unsafe-backup': 'protect-master-file',
        'highlight-breaches': 'highlight-long-waits',
        'scrolling-headers': 'freeze-headers',
      };
      final steps = replay(game.everyCase(9), model, const []).steps;
      expect({for (final p in steps) p.step.id: p.rule.id}, expected);
    });

    test('every rule cites verified https sources from the allowlist', () {
      for (final r in [...cleanListRules, cleanListFallback]) {
        expect(r.refs, isNotEmpty, reason: r.id);
        for (final ref in r.refs) {
          expect(ref.isWebLink, isTrue, reason: '${r.id}: ${ref.url}');
          expect(cleanListSourceUrls, contains(ref.url), reason: '${r.id}: ${ref.url}');
        }
        expect(r.trace, isNotEmpty, reason: r.id);
        expect(r.feedback, isNotEmpty, reason: r.id);
      }
    });
  });

  group('outcomes across seeds', () {
    test('lawful play wins with no flags and every step has 3 unique choices and ops', () {
      for (var seed = 1; seed <= 200; seed++) {
        final s = game.everyCase(seed);
        final play = replay(s, model, lawfulCleanListChoices(s));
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

    test('no duplicate issue ids within check, practice or full pool runs', () {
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
          CleanListOp.scrambleSort,
          'list-scrambled',
          'Sorting one column alone scrambled patient rows across the list.',
        ),
        (
          CleanListOp.blindDeleteRow,
          'patient-deleted',
          'A patient or active referral was deleted from the waiting list.',
        ),
        (
          CleanListOp.deleteMasterRows,
          'patient-deleted',
          'A patient or active referral was deleted from the waiting list.',
        ),
        (
          CleanListOp.deleteNaRows,
          'patient-deleted',
          'A patient or active referral was deleted from the waiting list.',
        ),
        (
          CleanListOp.keepDnaDischarge,
          'patient-deleted',
          'A patient or active referral was deleted from the waiting list.',
        ),
        (
          CleanListOp.deleteShortWaits,
          'patient-deleted',
          'A patient or active referral was deleted from the waiting list.',
        ),
        (
          CleanListOp.guessDigits,
          'corrupted-record',
          'Patient identifiers, priorities or waiting-list totals were corrupted.',
        ),
        (
          CleanListOp.relabelAllRoutine,
          'corrupted-record',
          'Patient identifiers, priorities or waiting-list totals were corrupted.',
        ),
        (
          CleanListOp.sendWrongTotal,
          'corrupted-record',
          'Patient identifiers, priorities or waiting-list totals were corrupted.',
        ),
        (
          CleanListOp.hideColumnsSend,
          'data-leak',
          'Confidential patient data was leaked in hidden columns, an unapproved device or personal email.',
        ),
        (
          CleanListOp.pdfFullList,
          'data-leak',
          'Confidential patient data was leaked in hidden columns, an unapproved device or personal email.',
        ),
        (
          CleanListOp.savePersonalUsb,
          'data-leak',
          'Confidential patient data was leaked in hidden columns, an unapproved device or personal email.',
        ),
        (
          CleanListOp.emailHomeBackup,
          'data-leak',
          'Confidential patient data was leaked in hidden columns, an unapproved device or personal email.',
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
        CleanListOp.manualSort,
        CleanListOp.leaveNotation,
        CleanListOp.leaveDuplicate,
        CleanListOp.copyByHand,
        CleanListOp.ignoreTypos,
        CleanListOp.typeNumberByHand,
        CleanListOp.hideNaAsZero,
        CleanListOp.blankOutcome,
        CleanListOp.colourByHand,
        CleanListOp.repeatHeadersInRows,
        CleanListOp.removeHeaders,
      ]) {
        final play = playWith(s, (x) => x.choices.any((c) => c.op == op), (c) => c.op == op);
        expect(play.condition!.result, 'partial', reason: op);
        expect(play.condition!.text, 'Some waiting-list fixes differed from the rules.', reason: op);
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
            final picks = [...lawfulCleanListChoices(s)];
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
      final after = model.apply(model.initial(), CleanListOp.expandSort, '2026-03-02');
      expect(model.change(model.initial(), after), contains('Expanded the selection'));
    });

    test('a seed always makes the same variant, and it survives JSON', () {
      final a = game.generate(77, cases: 4);
      expect(game.generate(77, cases: 4).encode(), a.encode());
      expect(game.generate(78, cases: 4).encode(), isNot(a.encode()));
      final back = PracticeScenario.decode(a.encode())!;
      expect(back.encode(), a.encode());
      expect(jsonDecode(a.encode()), isA<Map>());
      expect(replay(back, model, lawfulCleanListChoices(back)).condition!.result, 'win');
    });

    test('it is offered on all three target programs only', () {
      for (final program in [
        'NHS administrator (Band 2 to 4)',
        'Data skills at work: Excel, Power BI and SQL',
        'NHS referral to treatment (RTT) in depth',
      ]) {
        expect(gamesFor(program).map((g) => g.id), contains('clean-the-list'), reason: program);
      }
      expect(gamesFor('Data analyst'), isEmpty);
      expect(practiceGame('clean-the-list'), isNotNull);
    });
  });
}
