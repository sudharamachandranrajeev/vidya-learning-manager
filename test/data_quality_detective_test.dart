import 'dart:convert';

import 'package:brahma_core/brahma_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidya/domain/data_quality_detective.dart';
import 'package:vidya/domain/practice.dart';
import 'package:vidya/domain/practice_games.dart';

const game = DataQualityDetectiveGame();
const model = DataQualityModel();

/// The choice at each step that does what the step's rule does.
List<String> lawfulDataQualityChoices(PracticeScenario s) => [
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
  final lawful = lawfulDataQualityChoices(s);
  return replay(s, model, [
    for (final (i, x) in s.steps.indexed)
      at(x.$2) ? (x.$2.choices.where(pick).firstOrNull?.id ?? lawful[i]) : lawful[i],
  ]);
}

void main() {
  group('the rule check', () {
    for (final seed in [1, 7, 42, 2026, 90210, 123456789]) {
      test('taking away any one rule changes a dataset outcome (seed $seed)', () {
        expect(idleRules(game.everyCase(seed), model), isEmpty);
      });
    }

    test('every rule, and the fallback rule, decides at least one step', () {
      final used = {for (final p in replay(game.everyCase(5), model, const []).steps) p.rule.id};
      expect(used, {for (final r in dataQualityRules) r.id, dataQualityFallback.id});
    });

    test('each issue type is decided by the rule it was written for', () {
      const expected = {
        'dq-completeness': 'dimension-completeness',
        'dq-accuracy': 'dimension-accuracy',
        'dq-uniqueness': 'dimension-uniqueness',
        'dq-validity': 'dimension-validity',
        'dq-timeliness': 'dimension-timeliness',
        'dq-consistency': 'dimension-consistency',
        'dq-backup': 'backup-before-cleaning',
        'dq-text-clean': 'trim-and-clean-text',
        'dq-text-numbers': 'numbers-stored-as-text',
        'dq-power-query': 'power-query-repeatable',
        'dq-acronyms': 'expand-record-acronyms',
        'dq-filter-unique': 'filter-unique-preview',
      };
      final steps = replay(game.everyCase(9), model, const []).steps;
      expect({for (final p in steps) p.step.id: p.rule.id}, expected);
    });

    test('every rule cites verified https sources and every allowlisted URL is used', () {
      for (final r in [...dataQualityRules, dataQualityFallback]) {
        expect(r.refs, isNotEmpty, reason: r.id);
        for (final ref in r.refs) {
          expect(ref.isWebLink, isTrue, reason: '${r.id}: ${ref.url}');
          expect(dataQualitySourceUrls, contains(ref.url), reason: '${r.id}: ${ref.url}');
        }
        expect(r.trace, isNotEmpty, reason: r.id);
        expect(r.feedback, isNotEmpty, reason: r.id);
      }
      final cited = {
        for (final r in [...dataQualityRules, dataQualityFallback])
          for (final ref in r.refs) ref.url,
      };
      expect(cited, dataQualitySourceUrls);
    });
  });

  group('outcomes across seeds', () {
    test('lawful play wins with no flags and every step has 3 unique choices and ops', () {
      for (var seed = 1; seed <= 200; seed++) {
        final s = game.everyCase(seed);
        final play = replay(s, model, lawfulDataQualityChoices(s));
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
          DataQualityOp.deleteIncompleteRows,
          'data-lost',
          'Original data or active rows were permanently deleted or overwritten.',
        ),
        (
          DataQualityOp.dedupOriginalNoBackup,
          'data-lost',
          'Original data or active rows were permanently deleted or overwritten.',
        ),
        (
          DataQualityOp.deleteBothContradicting,
          'data-lost',
          'Original data or active rows were permanently deleted or overwritten.',
        ),
        (
          DataQualityOp.cleanOriginalDirectly,
          'data-lost',
          'Original data or active rows were permanently deleted or overwritten.',
        ),
        (
          DataQualityOp.blindRemoveKeepFirst,
          'data-lost',
          'Original data or active rows were permanently deleted or overwritten.',
        ),
        (
          DataQualityOp.replaceMismatchesUnknown,
          'corrupted-data',
          'Values, totals or record text were silently corrupted.',
        ),
        (
          DataQualityOp.sumTextAsZeroPublish,
          'corrupted-data',
          'Values, totals or record text were silently corrupted.',
        ),
        (
          DataQualityOp.mixStaleMonthRows,
          'corrupted-data',
          'Values, totals or record text were silently corrupted.',
        ),
        (
          DataQualityOp.inventAcronymExpansion,
          'corrupted-data',
          'Values, totals or record text were silently corrupted.',
        ),
        (
          DataQualityOp.treatValidAsAccurate,
          'bad-decision',
          'Out-of-date, invalid or inaccurate data was published as reliable.',
        ),
        (
          DataQualityOp.keepFutureDatesReport,
          'bad-decision',
          'Out-of-date, invalid or inaccurate data was published as reliable.',
        ),
        (
          DataQualityOp.publishStaleSnapshot,
          'bad-decision',
          'Out-of-date, invalid or inaccurate data was published as reliable.',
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
        DataQualityOp.ignoreBlanksInReport,
        DataQualityOp.reformatOnlyNoCheck,
        DataQualityOp.leaveDuplicatesCounted,
        DataQualityOp.hideInvalidWithFilter,
        DataQualityOp.skipQualityNoteDate,
        DataQualityOp.pickFirstWithoutCheck,
        DataQualityOp.copyHalfwayThrough,
        DataQualityOp.trimOnlyIgnoreNbsp,
        DataQualityOp.leaveTextFlagged,
        DataQualityOp.recleanByHandWeekly,
        DataQualityOp.leaveUnexpandedAcronyms,
        DataQualityOp.sortAndEyeballOnly,
      ]) {
        final play = playWith(s, (x) => x.choices.any((c) => c.op == op), (c) => c.op == op);
        expect(play.condition!.result, 'partial', reason: op);
        expect(play.condition!.text, 'Some data-quality steps differed from the rules.', reason: op);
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
            final picks = [...lawfulDataQualityChoices(s)];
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

    test('change() describes every op cleanly', () {
      expect(model.change(model.initial(), model.initial()), 'Nothing checked yet.');
      final s = game.everyCase(1);
      final globalOps = [
        for (final x in s.steps)
          for (final c in x.$2.choices) c.op,
      ];
      expect(globalOps.toSet(), hasLength(globalOps.length));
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
      expect(replay(back, model, lawfulDataQualityChoices(back)).condition!.result, 'win');
    });

    test('it is offered on all three target programs only', () {
      for (final program in [
        'Data skills at work: Excel, Power BI and SQL',
        'NHS and HSC digital roles',
        'EPR systems and becoming a digital trainer',
      ]) {
        expect(gamesFor(program).map((g) => g.id), contains('data-quality-detective'), reason: program);
      }
      expect(gamesFor('Data analyst'), isEmpty);
      expect(practiceGame('data-quality-detective'), isNotNull);
    });
  });
}
