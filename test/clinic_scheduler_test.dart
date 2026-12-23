import 'dart:convert';

import 'package:brahma_core/brahma_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidya/domain/clinic_scheduler.dart';
import 'package:vidya/domain/practice.dart';
import 'package:vidya/domain/practice_games.dart';
import 'package:vidya/domain/rtt_clock.dart' show RttClockModel, accessPolicyUrl;

const game = ClinicSchedulerGame();
const model = ClinicModel();

/// The choice at each step that does what the step's rule does.
List<String> lawfulClinicChoices(PracticeScenario s) => [
  for (final p in replay(s, model, const []).steps)
    p.step.choices
        .firstWhere((c) => c.op == p.rule.op && p.step.dateOf(c.date) == p.step.dateOf(p.rule.date))
        .id,
];

/// [s] played by the rules, except [op] wherever [at] holds and offers it.
PracticePlay playWith(
  PracticeScenario s,
  bool Function(PracticeStep) at,
  bool Function(PracticeChoice) pick,
) {
  final lawful = lawfulClinicChoices(s);
  return replay(s, model, [
    for (final (i, x) in s.steps.indexed)
      at(x.$2) ? (x.$2.choices.where(pick).firstOrNull?.id ?? lawful[i]) : lawful[i],
  ]);
}

/// The steps of every kind, by step id (slots by their tag).
PracticeStep slotTagged(PracticeScenario s, String tag) =>
    s.steps.map((x) => x.$2).firstWhere((x) => x.kind == 'slot' && x.tags.contains(tag));

void main() {
  group('the rule check', () {
    for (final seed in [1, 7, 42, 2026, 90210, 123456789]) {
      test('taking away any one rule changes a clinic\'s outcome (seed $seed)', () {
        expect(idleRules(game.everyCase(seed), model), isEmpty);
      });
    }

    test('every rule, and the no-change rule, decides at least one step', () {
      final used = {for (final p in replay(game.everyCase(5), model, const []).steps) p.rule.id};
      expect(used, {for (final r in clinicRules) r.id, clinicNoChange.id});
    });

    test('each step is decided by the rule it was written for', () {
      const expected = {
        'offer': 'reasonable-offer',
        'short-notice-yes': 'short-notice-yes',
        'short-notice-no': 'short-notice-no',
        'declined-twice': 'two-declines',
        'cancel': 'cancel',
        'late-cancel': 'late-cancel',
        'second-cancel': 'second-cancel',
        'hospital-cancels': 'hospital-cancel',
        'missed-child': 'missed-child',
        'missed': 'missed',
        'letter': 'format',
        'request': 'no-change',
      };
      final steps = replay(game.everyCase(9), model, const []).steps.where((p) => p.step.kind != 'slot');
      expect({for (final p in steps) p.step.id: p.rule.id}, expected);
    });

    test('every rule cites a section of the national policy', () {
      for (final r in [...clinicRules, clinicNoChange]) {
        expect(r.refs, isNotEmpty, reason: r.id);
        for (final ref in r.refs) {
          expect(ref.url, accessPolicyUrl, reason: r.id);
          expect(ref.isWebLink, isTrue);
          expect(ref.title, matches(RegExp(r', section \d\.\d+$')), reason: r.id);
        }
        expect(r.trace, startsWith('policy section'), reason: r.id);
        expect(r.feedback, isNotEmpty);
      }
    });
  });

  group('who gets the slot', () {
    test('the right patient, across 200 seeds', () {
      for (var seed = 1; seed <= 200; seed++) {
        for (final p in replay(game.everyCase(seed), model, const []).steps) {
          final s = p.step;
          if (s.kind != 'slot') continue;
          final starts = {
            for (final k in ['longest', 'middle', 'newest', 'soon', 'veteran'])
              if (s.dates.containsKey(k)) k: s.dates[k]!,
          };
          expect(starts, hasLength(3));
          expect(starts.values.toSet(), hasLength(3), reason: 'different dates, seed $seed');
          final earliest = starts.values.reduce((a, b) => a.compareTo(b) < 0 ? a : b);
          expect(starts['longest'], earliest);
          expect(s.dateOf(p.rule.date), starts['soon'] ?? starts['veteran'] ?? earliest);
          // Everyone was referred before the day the slot is filled.
          expect(starts.values.every((d) => d.compareTo(s.date) < 0), isTrue, reason: 'seed $seed');
        }
      }
    });

    test('by the rules nobody goes over 18 weeks; passing over the longest wait makes a breach', () {
      for (var seed = 1; seed <= 200; seed++) {
        final s = game.everyCase(seed);
        for (final c in replay(s, model, const []).cases) {
          expect(c.rules.flags, isEmpty, reason: 'seed $seed');
        }
        final wrong = playWith(
          s,
          (x) => x.kind == 'slot' && x.dates.containsKey('newest'),
          (c) => c.date == 'newest',
        );
        expect(wrong.condition!.flag, 'breach', reason: 'seed $seed');
        expect(wrong.condition!.result, 'lose');
        for (final c in wrong.cases) {
          final byOrder = s.cases[c.index].steps.first.dates.containsKey('newest');
          expect(c.flags, byOrder ? {'breach'} : isEmpty, reason: 'seed $seed');
        }
      }
    });

    test('a patient marked soon left behind a longer wait loses the run', () {
      final s = game.everyCase(3);
      final play = playWith(s, (x) => x.tags.contains('soon'), (c) => c.date == 'longest');
      expect(play.condition!.flag, 'soon-waits');
      final i = s.cases.indexWhere((c) => c.steps.first.tags.contains('soon'));
      expect(play.cases[i].yours!.text, contains('gets the slot on'));
      expect(play.cases[i].yours!.text, contains('waits for'));
    });

    test('exactly 126 days is within 18 weeks and 127 is over', () {
      PracticeOutcome at(int days) {
        const clinic = '2026-06-01';
        final step = PracticeStep(
          id: 'slot',
          kind: 'slot',
          text: '',
          dates: {
            'event': '2026-05-01',
            'clinic': clinic,
            'next': '2026-06-29',
            'longest': addDays(clinic, -days),
          },
          choices: const [
            PracticeChoice(id: 'a', label: 'Give the slot to Mr Test', op: ClinicOp.give, date: 'longest'),
          ],
        );
        final c = PracticeCase(id: 'c', title: 'Clinic', steps: [step], end: '2026-06-29');
        return model.outcome(model.apply(model.initial(), ClinicOp.give, step.dateOf('longest')), c);
      }

      expect(at(126).flags, isEmpty);
      expect(at(126).text, 'Mr Test gets the slot on 1 Jun 2026: 126 days (18 weeks).');
      expect(at(127).flags, {'breach'});
      expect(at(127).text, contains('Over 18 weeks: a breach.'));
    });
  });

  group('runs', () {
    test('discharging or stopping a clock without a clinical decision loses', () {
      final s = game.everyCase(11);
      final dropped = playWith(s, (x) => x.id == 'missed', (c) => c.op == ClinicOp.discharge);
      expect((dropped.condition!.result, dropped.condition!.flag), ('lose', 'dropped'));
      final stopped = playWith(s, (x) => x.id == 'hospital-cancels', (c) => c.op == ClinicOp.stopClock);
      expect((stopped.condition!.result, stopped.condition!.flag), ('lose', 'clock-stopped'));
      final small = playWith(s, (x) => x.id == 'letter', (c) => c.op == ClinicOp.standard);
      expect(small.condition!.result, 'partial');
    });

    test('a perfect run is possible in every variant, on real clinic days, in date order', () {
      for (var seed = 1; seed <= 300; seed++) {
        for (final s in [
          game.generate(seed, cases: game.practiceCases),
          game.generate(seed, cases: game.checkCases),
          if (seed <= 20) game.everyCase(seed),
        ]) {
          final play = replay(s, model, lawfulClinicChoices(s));
          expect(play.condition!.result, 'win', reason: 'seed $seed');
          expect(play.agreed, play.steps.length);
          for (final c in s.cases) {
            expect({for (final x in c.steps) x.id}, hasLength(3), reason: 'seed $seed');
            final days = [for (final x in c.steps) x.date];
            expect([...days]..sort(), days, reason: 'dates in order, seed $seed');
            for (final x in c.steps) {
              expect({for (final y in x.choices) y.id}, hasLength(3), reason: x.id);
              expect({for (final y in x.choices) y.label}, hasLength(3), reason: x.id);
              for (final k in [
                'event',
                'clinic',
                'next',
                'slot',
                'fair',
                'later',
                'appointment',
                'first',
                'before',
                'second',
              ]) {
                final d = x.dates[k];
                if (d != null) expect(clinicDay(d), isTrue, reason: '${x.id} $k $d, seed $seed');
              }
              if (x.id == 'offer') {
                expect(RttClockModel.days(x.date, x.dates['fair']!), greaterThanOrEqualTo(21));
                expect(RttClockModel.days(x.date, x.dates['soon']!), lessThan(21));
              }
              if (x.kind == 'short-notice') {
                expect(RttClockModel.days(x.date, x.dates['slot']!), lessThan(21));
              }
              if (x.id == 'declined-twice') {
                expect(RttClockModel.days(x.date, x.dates['first']!), greaterThanOrEqualTo(21));
                expect(RttClockModel.days(x.dates['before']!, x.date), inInclusiveRange(1, 42));
              }
              if (x.id == 'cancel' || x.id == 'second-cancel') {
                expect(RttClockModel.days(x.date, x.dates['appointment']!), greaterThan(2));
              }
              if (x.kind == 'slot') {
                expect(RttClockModel.days(x.date, x.dates['clinic']!), greaterThanOrEqualTo(21));
              }
            }
          }
        }
      }
    });

    test('a practice run has four different kinds of slot and eight different events', () {
      final s = game.generate(21, cases: game.practiceCases);
      final ids = [
        for (final x in s.steps)
          if (x.$2.kind != 'slot') x.$2.id,
      ];
      expect(ids, hasLength(8));
      expect(ids.toSet(), hasLength(8));
      expect({for (final c in s.cases) c.title}, hasLength(4));
      expect(slotTagged(s, 'soon'), isNotNull);
      expect(slotTagged(s, 'service-linked'), isNotNull);
    });

    test('the results name the patient each event was about', () {
      final s = game.everyCase(4);
      for (final c in replay(s, model, const []).cases) {
        final lines = c.rules.text.split('\n');
        for (final (i, x) in s.cases[c.index].steps.skip(1).indexed) {
          final who = x.tags.singleWhere((t) => t.startsWith('patient:')).substring(8);
          expect(x.text, contains(who));
          expect(lines[3 + i], startsWith('${niceDate(x.date)}, $who: '));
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
      expect(replay(back, model, lawfulClinicChoices(back)).condition!.result, 'win');
    });

    test('it is offered on the NHS administrator and RTT programs only', () {
      expect(gamesFor('NHS administrator (Band 2 to 4)').map((g) => g.id), ['rtt-clock', 'clinic-scheduler']);
      expect(
        gamesFor('NHS referral to treatment (RTT) in depth').map((g) => g.id),
        contains('clinic-scheduler'),
      );
      expect(gamesFor('Data analyst'), isEmpty);
      expect(practiceGame('clinic-scheduler'), isNotNull);
    });
  });
}
