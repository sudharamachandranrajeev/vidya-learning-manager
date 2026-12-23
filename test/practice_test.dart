import 'dart:convert';
import 'dart:io';

import 'package:brahma_core/brahma_core.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidya/db/database.dart';
import 'package:vidya/domain/book.dart';
import 'package:vidya/domain/practice.dart';
import 'package:vidya/domain/practice_games.dart';
import 'package:vidya/domain/rtt_clock.dart';

import 'support.dart';

const game = RttClockGame();
const model = RttClockModel();

/// The choice at each step that does what the step's rule does.
List<String> lawfulChoices(PracticeScenario s) => [
  for (final p in replay(s, model, const []).steps)
    p.step.choices
        .firstWhere((c) => c.op == p.rule.op && p.step.dateOf(c.date) == p.step.dateOf(p.rule.date))
        .id,
];

/// A one-case scenario under the RTT rules.
PracticeScenario oneCase(List<PracticeStep> steps, {String end = '2027-01-01'}) => PracticeScenario(
  game: game.id,
  title: game.title,
  goal: RttClockGame.goal,
  seed: 1,
  rules: rttRules,
  fallback: rttNoPause,
  cases: [PracticeCase(id: 'c1', title: 'Mr Test', steps: steps, end: end)],
  conditions: rttConditions,
  prompts: rttPrompts,
);

PracticeStep step(
  String id,
  String kind,
  Map<String, String> dates, {
  List<String> tags = const [],
  List<PracticeChoice> choices = const [],
}) => PracticeStep(id: id, kind: kind, tags: tags, text: id, dates: dates, choices: choices);

const startC = PracticeChoice(id: 'start', label: 'Start', op: opStart, date: 'event');
const keepC = PracticeChoice(id: 'keep', label: 'Keep', op: opKeep);
const stopC = PracticeChoice(id: 'stop', label: 'Stop', op: opStopTreatment, date: 'event');

String rulesKey(PracticeScenario s, {Set<String> without = const {}}) =>
    replay(s, model, const [], without: without).cases.single.rules.key;

void main() {
  group('the rule check', () {
    for (final seed in [1, 7, 42, 2026, 90210, 123456789]) {
      test('taking away any one RTT rule changes a case outcome (seed $seed)', () {
        final s = game.everyCase(seed);
        expect(idleRules(s, model), isEmpty);
      });
    }

    test('every rule decides at least one step of the case pool', () {
      final used = {for (final p in replay(game.everyCase(5), model, const []).steps) p.rule.id};
      expect(used, containsAll([for (final r in rttRules) r.id]));
      expect(used, contains(rttNoPause.id));
    });

    test('taking away the diagnostic-admission rule stops the clock at the test', () {
      final s = oneCase([
        step('referral', 'referral', {'event': '2026-01-05'}),
        step('test', 'admission', {'event': '2026-02-10'}, tags: ['diagnostic-only']),
        step('admitted', 'admission', {'event': '2026-03-02', 'treatment': '2026-03-03'}),
      ]);
      expect(rulesKey(s), '2026-01-05>2026-03-02:treatment');
      expect(rulesKey(s, without: {'diagnostic-admission'}), '2026-01-05>2026-02-10:treatment');
      // Without the admission-date rule, the general rule stops on the operation day.
      expect(rulesKey(s, without: {'admission-date'}), '2026-01-05>2026-03-03:treatment');
    });
  });

  group('the RTT rules give the course\'s worked answers', () {
    test('Mr Wilk: 5 Jan to 11 May 2026 is exactly 126 days, within 18 weeks; a day more is over', () {
      PracticeCase c(String adm) => oneCase([
        step('referral', 'referral', {'event': '2026-01-05'}),
        step('admitted', 'admission', {'event': adm, 'treatment': addDays(adm, 1)}),
      ]).cases.single;
      final s = oneCase(c('2026-05-11').steps);
      final within = replay(s, model, const []).cases.single.rules;
      expect(within.key, '2026-01-05>2026-05-11:treatment');
      expect(within.flags, isNot(contains('breach')));
      expect(within.text, contains('126 days (18 weeks)'));
      final over = replay(oneCase(c('2026-05-12').steps), model, const []).cases.single.rules;
      expect(over.flags, contains('breach'));
      expect(over.text, contains('Over 18 weeks'));
    });

    test('Mrs Bello: through an interface service the clock starts on 2 Feb, not 20 Feb', () {
      final s = oneCase([
        step('referral', 'referral', {'event': '2026-02-20', 'interface': '2026-02-02'}, tags: ['interface']),
      ]);
      expect(rulesKey(s), '2026-02-02>open:running');
    });

    test('Mrs Nwosu: admitted 9 Mar, cancelled; operated on 16 Mar: the stop is 16 Mar', () {
      final s = oneCase([
        step('referral', 'referral', {'event': '2026-01-05'}),
        step('cancelled', 'admission', {'event': '2026-03-09'}, tags: ['not-carried-out']),
        step('again', 'admission', {'event': '2026-03-16', 'treatment': '2026-03-16'}),
      ]);
      expect(rulesKey(s), '2026-01-05>2026-03-16:treatment');
    });

    test('a first-appointment DNA nullifies; rebooking starts a new clock; notice is not a DNA', () {
      final dna = oneCase([
        step('referral', 'referral', {'event': '2026-01-05'}),
        step('missed', 'missed', {'event': '2026-02-01'}, tags: ['first']),
        step('rebook', 'rebook', {'event': '2026-02-10', 'appointment': '2026-03-01'}),
      ]);
      expect(rulesKey(dna), '2026-01-05>2026-02-01:nullified 2026-02-10>open:running');
      final notice = oneCase([
        step('referral', 'referral', {'event': '2026-01-05'}),
        step('missed', 'missed', {'event': '2026-02-01'}, tags: ['first', 'notice']),
      ]);
      expect(rulesKey(notice), '2026-01-05>open:running');
    });

    test('active monitoring stops the clock; a decision to treat starts a new one, never the old', () {
      final s = oneCase([
        step('referral', 'referral', {'event': '2026-01-05'}),
        step('clinic', 'clinic-decision', {'event': '2026-03-03'}, tags: ['active-monitoring']),
        step('review', 'review', {'event': '2026-09-01'}, tags: ['treat']),
      ]);
      expect(rulesKey(s), '2026-01-05>2026-03-03:other 2026-09-01>open:running');
    });

    test('a direct access test starts no clock; a nullified clock is not reported', () {
      final s = oneCase([
        step('scan', 'referral', {'event': '2026-01-05'}, tags: ['direct-access']),
      ]);
      final o = replay(s, model, const []).cases.single.rules;
      expect((o.key, o.text), ('none', 'No RTT clock.'));
    });
  });

  group('runs', () {
    test('a record that stops early hides a breach and loses; the lawful choices win', () {
      final s = oneCase([
        step('referral', 'referral', {'event': '2026-01-05'}, choices: [startC]),
        step('seen', 'attended', {'event': '2026-02-01'}, choices: [keepC, stopC]),
        step(
          'admitted',
          'admission',
          {'event': '2026-07-01', 'treatment': '2026-07-02'},
          choices: [keepC, stopC],
        ),
      ]);
      final lost = replay(s, model, ['start', 'stop', 'keep']);
      expect(lost.finished, isTrue);
      expect(lost.cases.single.flags, contains('hidden-breach'));
      expect(lost.condition!.result, 'lose');
      expect((lost.agreed, lost.steps.length), (1, 3));
      final won = replay(s, model, ['start', 'keep', 'stop']);
      expect(won.condition!.result, 'win');
      expect(won.cases.single.matches, isTrue);
      expect(
        model.change(won.steps[2].yoursBefore!, won.steps[2].yoursAfter!),
        'Clock stopped on 1 Jul 2026: treatment started.',
      );
      final half = replay(s, model, ['start']);
      expect((half.finished, half.condition, half.next!.step.id), (false, null, 'seen'));
    });

    test('every step of every variant offers the choice its rule makes, so a perfect run is possible', () {
      for (var seed = 1; seed <= 300; seed++) {
        for (final s in [
          game.generate(seed, cases: game.practiceCases),
          game.generate(seed, cases: game.checkCases),
          if (seed <= 10) game.everyCase(seed),
        ]) {
          final play = replay(s, model, lawfulChoices(s));
          expect(play.condition!.result, 'win', reason: 'seed $seed');
          expect(play.agreed, play.steps.length);
          for (final c in s.cases) {
            for (final st in c.steps) {
              expect(
                {for (final x in st.choices) x.id},
                hasLength(st.choices.length),
                reason: '${st.id} ids',
              );
              expect(
                {for (final x in st.choices) x.label},
                hasLength(st.choices.length),
                reason: '${st.id} labels',
              );
              expect(st.choices.length, greaterThanOrEqualTo(2));
            }
            final dates = [for (final st in c.steps) st.date];
            expect([...dates]..sort(), dates, reason: 'dates in order, seed $seed');
          }
        }
      }
    });

    test('a seed always makes the same variant, and it survives JSON', () {
      final a = game.generate(77, cases: 4), b = game.generate(77, cases: 4);
      expect(a.encode(), b.encode());
      expect(game.generate(78, cases: 4).encode(), isNot(a.encode()));
      expect(PracticeScenario.decode(a.encode())!.encode(), a.encode());
      expect(a.cases, hasLength(4));
      expect(game.generate(77, cases: 3).cases, hasLength(3));
      expect(PracticeScenario.decode('not json'), isNull);
    });

    test('saved data keeps only https links; any other address is dropped', () {
      final j = jsonDecode(game.generate(5, cases: 1).encode()) as Map<String, Object?>;
      final rule = (j['rules'] as List).first as Map<String, Object?>;
      rule['refs'] = [
        {'title': 'Good', 'url': rulesSuiteUrl},
        {'title': 'Plain', 'url': 'http://example.org/rules'},
        {'title': 'Script', 'url': 'javascript:alert(1)'},
        {'title': 'File', 'url': 'file:///etc/passwd'},
        {'title': 'No host', 'url': 'https:///path'},
        {'title': 'Junk', 'url': 'not a link'},
      ];
      final back = PracticeScenario.decode(jsonEncode(j))!;
      expect([for (final r in back.rules.first.refs) r.title], ['Good']);
      expect(const PracticeRef('x', 'http://example.org').isWebLink, isFalse);
      expect(const PracticeRef('x', rulesSuiteUrl).isWebLink, isTrue);
    });

    test('every rule cites its rule number, the GOV.UK rules suite and a ledger row', () {
      for (final r in [...rttRules, rttNoPause]) {
        expect(r.label, matches(RegExp(r'^(Rules? \d[a-f]?( and \d[a-f])?|No pause)$')), reason: r.id);
        expect(r.refs.first.url, rulesSuiteUrl, reason: r.id);
        for (final ref in r.refs) {
          expect(ref.url, startsWith('https://'), reason: r.id);
          expect(ref.title, isNotEmpty);
        }
        expect(r.trace, contains('.md line'), reason: r.id);
        expect(r.feedback, isNotEmpty);
      }
      expect(rulesSuiteUrl, startsWith('https://www.gov.uk/'));
    });

    test('the RTT clock is offered on the RTT and NHS administrator programs only', () {
      for (final p in ['NHS referral to treatment (RTT) in depth', 'NHS administrator (Band 2 to 4)']) {
        expect(gamesFor(p).map((g) => g.id), contains('rtt-clock'));
      }
      expect(gamesFor('Data analyst'), isEmpty);
      expect(practiceGame('rtt-clock'), isNotNull);
      expect(practiceGame('nope'), isNull);
    });
  });

  group('saved runs', () {
    late LearningBook book;
    setUp(() async => book = LearningBook(await Store.open(memoryDatabase())));
    tearDown(() => book.db.close());

    Future<String> finish(String id) async {
      final p = (await book.savedPlay(id))!;
      await book.choosePlay(id, lawfulChoices(p.scenario), model, now: '${p.row.day}T10:00:00Z');
      return id;
    }

    test('a run keeps its choices, continues, and never reuses a seed', () async {
      final id = await book.startPlay(game, mode: checkMode, today: '2026-12-16', seed: 11);
      final again = await book.startPlay(game, mode: practiceMode, today: '2026-12-16', seed: 11);
      final a = (await book.savedPlay(id))!, b = (await book.savedPlay(again))!;
      expect(a.row.seed, 11);
      expect(b.row.seed, isNot(11));
      expect(a.scenario.cases, hasLength(game.checkCases));
      expect(b.scenario.cases, hasLength(game.practiceCases));
      expect(a.row.steps, a.scenario.steps.length);

      final first = lawfulChoices(a.scenario).first;
      final play = await book.choosePlay(id, [first], model, now: '2026-12-16T10:00:00Z');
      expect((play!.chosen, play.finished), (1, false));
      final kept = (await book.savedPlay(id))!;
      expect(kept.choices, [first]);
      expect(kept.finished, isFalse);

      // A deleted run's seed stays used.
      await book.discardPlay(again);
      expect(await book.savedPlay(again), isNull);
      final third = await book.startPlay(game, mode: practiceMode, today: '2026-12-16', seed: b.row.seed);
      expect((await book.savedPlay(third))!.row.seed, isNot(b.row.seed));
    });

    test('the standing: starting check, practice runs, the next check, the last five', () async {
      var s = await book.practiceStanding(game.id);
      expect((s.needsBaseline, s.unfinished), (true, null));
      expect(s.recent, isEmpty);

      final check = await book.startPlay(game, mode: checkMode, today: '2026-12-16');
      s = await book.practiceStanding(game.id);
      expect(s.unfinished!.row.id, check);
      await finish(check);
      s = await book.practiceStanding(game.id);
      expect((s.needsBaseline, s.unfinished, s.checkOpen, s.runsToCheck), (false, null, false, 3));
      expect(s.baseline!.percent, 100);
      expect(s.gain, isNull);

      for (var i = 0; i < 3; i++) {
        await finish(await book.startPlay(game, mode: practiceMode, today: '2026-12-16'));
      }
      s = await book.practiceStanding(game.id);
      expect((s.checkOpen, s.practiceSinceCheck), (true, 3));

      // A later check with half the choices wrong shows the change.
      final later = await book.startPlay(game, mode: checkMode, today: '2026-12-17');
      final p = (await book.savedPlay(later))!;
      final lawful = lawfulChoices(p.scenario);
      final wrong = [
        for (final (i, st) in p.scenario.steps.indexed)
          i.isEven ? st.$2.choices.firstWhere((c) => c.id != lawful[i]).id : lawful[i],
      ];
      await book.choosePlay(later, wrong, model, now: '2026-12-17T10:00:00Z');
      s = await book.practiceStanding(game.id);
      expect(s.checks, hasLength(2));
      expect(s.latestCheck!.row.id, later);
      expect(s.gain, lessThan(0));
      expect((s.checkOpen, s.practiceSinceCheck), (false, 0));

      for (var i = 0; i < 3; i++) {
        await finish(await book.startPlay(game, mode: practiceMode, today: '2026-12-18'));
      }
      s = await book.practiceStanding(game.id);
      expect(s.recent, hasLength(5));
      expect(s.recent.first.row.day, '2026-12-18');
      expect(s.recent.any((r) => r.row.id == check), isFalse, reason: 'only the last five');
      expect(s.baseline!.row.id, check, reason: 'the starting check stays the baseline');
    });

    test('reflections go into one journal note per game', () async {
      final id = await book.saveReflection(
        gameTitle: 'RTT clock',
        prompt: 'Which rule surprised you?',
        answer: '  Admission date, not the operation.  ',
        summary: 'Practice run · 9 of 12 choices matched the rules',
        today: '2026-12-16',
      );
      await book.saveReflection(
        gameTitle: 'RTT clock',
        prompt: 'Which choice mattered most?',
        answer: 'The DNA.',
        summary: 'Check',
        today: '2026-12-17',
      );
      final notes = await (book.db.select(book.db.learnNotes)..where((n) => n.deleted.not())).get();
      final n = notes.single;
      expect(n.id, id);
      expect(n.title, 'Practice journal: RTT clock');
      expect(n.tags, practiceJournalTag);
      expect(n.body, contains('## 16 Dec 2026 · Practice run · 9 of 12 choices matched the rules'));
      expect(n.body, contains('**Which rule surprised you?**\n\nAdmission date, not the operation.'));
      expect(n.body.indexOf('16 Dec 2026'), lessThan(n.body.indexOf('17 Dec 2026')));
      // A journal the learner deleted is not brought back: a new one starts.
      await book.remove(book.db.learnNotes, id);
      final fresh = await book.saveReflection(
        gameTitle: 'RTT clock',
        prompt: 'Q',
        answer: 'A',
        summary: 'S',
        today: '2026-12-18',
      );
      expect(fresh, isNot(id));
    });
  });

  test('a version 13 database gains the plays table and keeps every row', () async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final dir = await Directory.systemTemp.createTemp('vidya');
    final file = File('${dir.path}/v13.db');
    var db = AppDatabase(NativeDatabase(file));
    var b = LearningBook(await Store.open(db));
    final pid = await b.addProgram('NHS referral to treatment (RTT) in depth', 'Goal', today: '2026-12-16');
    await b.addCourse('Module 1', today: '2026-12-16', programId: pid);
    await b.saveNote('A note', 'Body', 'tag', today: '2026-12-16');
    Future<List<Object>> rows(AppDatabase db) async => [
      ...(await db.select(db.learnPrograms).get()).map((r) => (r.id, r.title, r.goal)),
      ...(await db.select(db.learnCourses).get()).map((r) => (r.id, r.title, r.programId)),
      ...(await db.select(db.learnNotes).get()).map((r) => (r.id, r.title, r.body)),
    ];
    final before = await rows(db);
    // Back to version 13: no plays table.
    for (final sql in [
      'DROP INDEX IF EXISTS learn_plays_game',
      'DROP TABLE learn_plays',
      'PRAGMA user_version = 13',
    ]) {
      await db.customStatement(sql);
    }
    await db.close();

    db = AppDatabase(NativeDatabase(file));
    b = LearningBook(await Store.open(db));
    expect(await rows(db), before);
    expect((await db.customSelect('PRAGMA user_version').getSingle()).data.values.single, 15);
    // The new table works.
    final id = await b.startPlay(game, mode: checkMode, today: '2026-12-16', seed: 3);
    expect((await b.savedPlay(id))!.row.seed, 3);
    final indexes = await db.customSelect("SELECT name FROM sqlite_master WHERE type = 'index'").get();
    expect(indexes.map((r) => r.read<String>('name')), contains('learn_plays_game'));
    expect(db.syncedTables, contains('learn_plays'));
    await db.close();
    await dir.delete(recursive: true);
  });
}
