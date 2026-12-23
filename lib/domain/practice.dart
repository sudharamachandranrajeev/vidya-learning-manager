/// Learn by playing: a small, offline practice engine. A game is a set of
/// made-up cases, each a run of dated steps. At each step the learner
/// picks a choice; a written rule decides what the step does. Two records
/// are kept side by side: the learner's (their choices applied) and the
/// rules' (the deciding rule's effect applied). Neither is a right/wrong
/// tick: each case ends with what both records came to, so the learner
/// sees what their choices did (for the RTT clock: the weeks a patient
/// waited, and a breach their record may hide).
///
/// The engine follows the method in Plans/2026-12-16-learn-by-playing-proposal.md:
/// a ready screen with the goal and the rules, feedback after each choice
/// with the rule's reference, a reflection saved to the notes, fresh
/// seeded cases each run, a short starting check and later checks on cases
/// never seen before, the last five results, and runs that continue after
/// the app was closed. Every scenario is tested so that taking away any
/// one rule changes at least one case's outcome ([idleRules]).
///
/// A scenario is plain data ([PracticeScenario.toJson]): its rules match
/// steps by kind, tags and the state of the rules' record, and name an
/// effect (an op and a date). What an op does to a case is the game's
/// [PracticeModel]. Runs are kept in `learn_plays` (schema 14).
library;

import 'dart:convert';

import 'package:brahma_core/brahma_core.dart';
import 'package:drift/drift.dart';

import '../db/database.dart';
import 'book.dart';

// ---- the scenario, as data ----

/// Where a rule comes from: a page's title and its address.
class PracticeRef {
  const PracticeRef(this.title, this.url);
  final String title, url;

  Map<String, Object> toJson() => {'title': title, 'url': url};

  static PracticeRef fromJson(Map j) => PracticeRef(_s(j['title']), _s(j['url']));

  /// Only an https address with a host is shown or opened; anything else
  /// read back from saved data is dropped.
  bool get isWebLink {
    final u = Uri.tryParse(url);
    return u != null && u.scheme == 'https' && u.host.isNotEmpty;
  }
}

/// When a rule applies: the step's kind is one of [kinds] (any when
/// empty), the step has every tag in [tags], and the rules' record is in
/// one of [states] (any when empty).
class PracticeWhen {
  const PracticeWhen({this.kinds = const [], this.tags = const [], this.states = const []});
  final List<String> kinds, tags, states;

  bool matches(PracticeStep s, String state) =>
      (kinds.isEmpty || kinds.contains(s.kind)) &&
      tags.every(s.tags.contains) &&
      (states.isEmpty || states.contains(state));

  Map<String, Object> toJson() => {
    if (kinds.isNotEmpty) 'kinds': kinds,
    if (tags.isNotEmpty) 'tags': tags,
    if (states.isNotEmpty) 'states': states,
  };

  static PracticeWhen fromJson(Map j) =>
      PracticeWhen(kinds: _strings(j['kinds']), tags: _strings(j['tags']), states: _strings(j['states']));
}

/// A written rule: when it applies, what it does ([op] on the step's
/// [date]), why (the [feedback] shown after a choice) and where it comes
/// from. [trace] names the reviewed source row it was taken from.
class PracticeRule {
  const PracticeRule({
    required this.id,
    required this.label,
    required this.title,
    required this.when,
    required this.op,
    this.date = '',
    required this.feedback,
    required this.refs,
    this.trace = '',
  });

  final String id;

  /// Its number in the source ("Rule 4a").
  final String label;
  final String title;
  final PracticeWhen when;
  final String op;

  /// Which of the step's dates the op uses ('' for an op without one).
  final String date;
  final String feedback;
  final List<PracticeRef> refs;
  final String trace;

  Map<String, Object> toJson() => {
    'id': id,
    'label': label,
    'title': title,
    'when': when.toJson(),
    'op': op,
    if (date.isNotEmpty) 'date': date,
    'feedback': feedback,
    'refs': [for (final r in refs) r.toJson()],
    if (trace.isNotEmpty) 'trace': trace,
  };

  static PracticeRule fromJson(Map j) => PracticeRule(
    id: _s(j['id']),
    label: _s(j['label']),
    title: _s(j['title']),
    when: PracticeWhen.fromJson(j['when'] is Map ? j['when'] as Map : const {}),
    op: _s(j['op']),
    date: _s(j['date']),
    feedback: _s(j['feedback']),
    refs: [
      for (final r in j['refs'] is List ? j['refs'] as List : const [])
        if (r is Map && PracticeRef.fromJson(r).isWebLink) PracticeRef.fromJson(r),
    ],
    trace: _s(j['trace']),
  );
}

/// One thing the learner can do at a step: [op] on the step's [date].
class PracticeChoice {
  const PracticeChoice({required this.id, required this.label, required this.op, this.date = ''});
  final String id, label, op, date;

  Map<String, Object> toJson() => {'id': id, 'label': label, 'op': op, if (date.isNotEmpty) 'date': date};

  static PracticeChoice fromJson(Map j) =>
      PracticeChoice(id: _s(j['id']), label: _s(j['label']), op: _s(j['op']), date: _s(j['date']));
}

/// A dated event in a case and the choices it offers. [dates] holds the
/// step's own date under `event` and any others its rules or choices name.
class PracticeStep {
  const PracticeStep({
    required this.id,
    required this.kind,
    this.tags = const [],
    required this.text,
    required this.dates,
    required this.choices,
    this.trace = '',
  });

  final String id, kind, text;
  final List<String> tags;
  final Map<String, String> dates;
  final List<PracticeChoice> choices;

  /// The reviewed source row the event was modelled on.
  final String trace;

  String get date => dates['event'] ?? '';

  /// The date [key] names: '' for none, the event's own date when the step
  /// has no date of that name.
  String dateOf(String key) => key.isEmpty ? '' : dates[key] ?? date;

  PracticeChoice? choice(String id) => choices.where((c) => c.id == id).firstOrNull;

  Map<String, Object> toJson() => {
    'id': id,
    'kind': kind,
    if (tags.isNotEmpty) 'tags': tags,
    'text': text,
    'dates': dates,
    'choices': [for (final c in choices) c.toJson()],
    if (trace.isNotEmpty) 'trace': trace,
  };

  static PracticeStep fromJson(Map j) => PracticeStep(
    id: _s(j['id']),
    kind: _s(j['kind']),
    tags: _strings(j['tags']),
    text: _s(j['text']),
    dates: {
      if (j['dates'] is Map)
        for (final e in (j['dates'] as Map).entries)
          if (e.value is String) '${e.key}': e.value as String,
    },
    choices: [
      for (final c in j['choices'] is List ? j['choices'] as List : const [])
        if (c is Map) PracticeChoice.fromJson(c),
    ],
    trace: _s(j['trace']),
  );
}

/// A made-up case: who it is about, a line of background, its steps in
/// date order, and the day it is looked at when nothing ended it ([end]).
class PracticeCase {
  const PracticeCase({
    required this.id,
    required this.title,
    this.intro = '',
    required this.steps,
    required this.end,
  });
  final String id, title, intro, end;
  final List<PracticeStep> steps;

  Map<String, Object> toJson() => {
    'id': id,
    'title': title,
    if (intro.isNotEmpty) 'intro': intro,
    'steps': [for (final s in steps) s.toJson()],
    'end': end,
  };

  static PracticeCase fromJson(Map j) => PracticeCase(
    id: _s(j['id']),
    title: _s(j['title']),
    intro: _s(j['intro']),
    steps: [
      for (final s in j['steps'] is List ? j['steps'] as List : const [])
        if (s is Map) PracticeStep.fromJson(s),
    ],
    end: _s(j['end']),
  );
}

/// How a run ends: [result] (`win`, `lose` or `partial`) when [test] holds:
/// `all-match` (every case's two records agree), `any-flag` (a case was
/// flagged [flag] by the game's comparison) or `always`. The first that
/// holds, in order, is the run's result.
class PracticeCondition {
  const PracticeCondition({required this.result, required this.test, this.flag = '', required this.text});
  final String result, test, flag, text;

  Map<String, Object> toJson() => {
    'result': result,
    'test': test,
    if (flag.isNotEmpty) 'flag': flag,
    'text': text,
  };

  static PracticeCondition fromJson(Map j) => PracticeCondition(
    result: _s(j['result']),
    test: _s(j['test']),
    flag: _s(j['flag']),
    text: _s(j['text']),
  );
}

/// One playable variant of a game, made from [seed].
class PracticeScenario {
  const PracticeScenario({
    required this.game,
    required this.title,
    required this.goal,
    required this.seed,
    required this.rules,
    required this.fallback,
    required this.cases,
    required this.conditions,
    required this.prompts,
    this.notes = '',
  });

  final String game, title, goal;
  final int seed;

  /// The rules in the order they are tried: exceptions before the rules
  /// they are exceptions to.
  final List<PracticeRule> rules;

  /// What decides a step no rule matches (for the RTT clock: there is no
  /// pause, so the clock stays as it is). It is not one of [rules] and is
  /// never taken away by the rule check.
  final PracticeRule fallback;
  final List<PracticeCase> cases;
  final List<PracticeCondition> conditions;

  /// Questions for the reflection after a run; one is asked.
  final List<String> prompts;

  /// One line for the ready screen ("All patients are made up.").
  final String notes;

  /// Every step in play order, with its case's index.
  List<(int, PracticeStep)> get steps => [
    for (final (i, c) in cases.indexed)
      for (final s in c.steps) (i, s),
  ];

  /// The reflection question this variant asks.
  String get prompt => prompts.isEmpty ? '' : prompts[seed.abs() % prompts.length];

  PracticeRule? rule(String id) => id == fallback.id ? fallback : rules.where((r) => r.id == id).firstOrNull;

  Map<String, Object> toJson() => {
    'game': game,
    'title': title,
    'goal': goal,
    'seed': seed,
    'rules': [for (final r in rules) r.toJson()],
    'fallback': fallback.toJson(),
    'cases': [for (final c in cases) c.toJson()],
    'conditions': [for (final c in conditions) c.toJson()],
    'prompts': prompts,
    if (notes.isNotEmpty) 'notes': notes,
  };

  String encode() => jsonEncode(toJson());

  static PracticeScenario fromJson(Map j) => PracticeScenario(
    game: _s(j['game']),
    title: _s(j['title']),
    goal: _s(j['goal']),
    seed: j['seed'] is int ? j['seed'] as int : 0,
    rules: [
      for (final r in j['rules'] is List ? j['rules'] as List : const [])
        if (r is Map) PracticeRule.fromJson(r),
    ],
    fallback: PracticeRule.fromJson(j['fallback'] is Map ? j['fallback'] as Map : const {}),
    cases: [
      for (final c in j['cases'] is List ? j['cases'] as List : const [])
        if (c is Map) PracticeCase.fromJson(c),
    ],
    conditions: [
      for (final c in j['conditions'] is List ? j['conditions'] as List : const [])
        if (c is Map) PracticeCondition.fromJson(c),
    ],
    prompts: _strings(j['prompts']),
    notes: _s(j['notes']),
  );

  /// The scenario in [text], or null when it is not one.
  static PracticeScenario? decode(String text) {
    try {
      final j = jsonDecode(text);
      if (j is! Map) return null;
      final s = fromJson(j);
      return s.cases.isEmpty ? null : s;
    } on FormatException {
      return null;
    }
  }
}

String _s(Object? v) => v is String ? v : '';

List<String> _strings(Object? v) => [
  for (final x in v is List ? v : const [])
    if (x is String) x,
];

// ---- the game's model ----

/// A case's record as JSON-able data, owned by the game's model.
typedef PracticeState = Map<String, Object?>;

/// What a case came to on one record: [key] compares two records, [text]
/// says it in words, and [flags] mark what the game watches for.
class PracticeOutcome {
  const PracticeOutcome({required this.key, required this.text, this.flags = const {}});
  final String key, text;
  final Set<String> flags;
}

/// What a game's ops do. The engine never looks inside a state.
abstract class PracticeModel {
  const PracticeModel();

  /// A case's record before its first step.
  PracticeState initial();

  /// The record's state as a word the rules match on (`running`).
  String status(PracticeState s);

  /// The record after [op] on [date].
  PracticeState apply(PracticeState s, String op, String date);

  /// What a record came to by the end of case [c].
  PracticeOutcome outcome(PracticeState s, PracticeCase c);

  /// Flags for a case whose records came to [rules] and [yours]
  /// (`hidden-breach`).
  Set<String> compare(PracticeOutcome rules, PracticeOutcome yours);

  /// What moved between [before] and [after], in words ("Clock started on
  /// 5 Jan 2026."), or where it stands when nothing moved.
  String change(PracticeState before, PracticeState after);
}

/// A game: its id and name, the programs it belongs to, and how a variant
/// is made from a seed.
abstract class PracticeGame {
  const PracticeGame();

  String get id;
  String get title;

  /// One line on the games list.
  String get about;

  /// Program titles (lower case) whose page offers the game.
  Set<String> get programs;

  PracticeModel get model;

  /// What one case is called on screen, and several of them.
  String get caseWord => 'patient';
  String get casesWord => 'patients';

  /// The question above a step's choices.
  String get ask => 'What do you record?';

  /// A lost run in the last five results.
  String get loseText => 'A breach was hidden';

  /// Cases in a practice run and in a check.
  int get practiceCases;
  int get checkCases;

  /// A variant made from [seed] with [cases] cases.
  PracticeScenario generate(int seed, {required int cases});
}

// ---- playing ----

/// One step as played: the rule that decides it, what it did to each
/// record, and whether the choice did what the rule does.
class PlayedStep {
  const PlayedStep({
    required this.caseIndex,
    required this.step,
    required this.rule,
    required this.rulesBefore,
    required this.rulesAfter,
    this.choice,
    this.yoursBefore,
    this.yoursAfter,
  });

  final int caseIndex;
  final PracticeStep step;
  final PracticeRule rule;
  final PracticeState rulesBefore, rulesAfter;
  final PracticeChoice? choice;
  final PracticeState? yoursBefore, yoursAfter;

  bool get chosen => choice != null;

  /// The choice's op and date are the rule's.
  bool get agrees =>
      choice != null && choice!.op == rule.op && step.dateOf(choice!.date) == step.dateOf(rule.date);

  /// Whether [step] is the last of its case.
  bool isLastIn(PracticeScenario s) => s.cases[caseIndex].steps.last.id == step.id;
}

/// A case's two records at its end; [yours] is null until every step of
/// the case is chosen.
class PlayedCase {
  const PlayedCase({required this.index, required this.rules, this.yours, this.flags = const {}});
  final int index;
  final PracticeOutcome rules;
  final PracticeOutcome? yours;
  final Set<String> flags;

  bool get matches => yours != null && yours!.key == rules.key;
}

/// A run replayed from its choices.
class PracticePlay {
  const PracticePlay({required this.scenario, required this.steps, required this.cases, this.condition});
  final PracticeScenario scenario;
  final List<PlayedStep> steps;
  final List<PlayedCase> cases;

  /// How it ended, null while steps are left.
  final PracticeCondition? condition;

  int get chosen => steps.where((s) => s.chosen).length;
  int get agreed => steps.where((s) => s.agrees).length;
  bool get finished => chosen == steps.length;

  /// The next step to choose, null when finished.
  PlayedStep? get next => steps.where((s) => !s.chosen).firstOrNull;
}

/// Replays [s] with [choices] (choice ids, one per step from the first).
/// The rules' record ignores the choices; rules named in [without] are
/// left out, as the rule check does.
PracticePlay replay(
  PracticeScenario s,
  PracticeModel m,
  List<String> choices, {
  Set<String> without = const {},
}) {
  final steps = <PlayedStep>[];
  final cases = <PlayedCase>[];
  var k = 0;
  for (final (i, c) in s.cases.indexed) {
    var rules = m.initial();
    PracticeState? yours = m.initial();
    for (final step in c.steps) {
      final status = m.status(rules);
      final rule =
          s.rules.where((r) => !without.contains(r.id) && r.when.matches(step, status)).firstOrNull ??
          s.fallback;
      final after = m.apply(rules, rule.op, step.dateOf(rule.date));
      final choice = k < choices.length ? step.choice(choices[k]) : null;
      final yAfter = choice == null || yours == null
          ? null
          : m.apply(yours, choice.op, step.dateOf(choice.date));
      steps.add(
        PlayedStep(
          caseIndex: i,
          step: step,
          rule: rule,
          rulesBefore: rules,
          rulesAfter: after,
          choice: choice,
          yoursBefore: choice == null ? null : yours,
          yoursAfter: yAfter,
        ),
      );
      rules = after;
      yours = yAfter;
      k++;
    }
    final r = m.outcome(rules, c);
    final y = yours == null ? null : m.outcome(yours, c);
    cases.add(PlayedCase(index: i, rules: r, yours: y, flags: y == null ? const {} : m.compare(r, y)));
  }
  final done = steps.every((x) => x.chosen);
  PracticeCondition? end;
  if (done) {
    for (final c in s.conditions) {
      final holds = switch (c.test) {
        'all-match' => cases.every((x) => x.matches),
        'any-flag' => cases.any((x) => x.flags.contains(c.flag)),
        'always' => true,
        _ => false,
      };
      if (holds) {
        end = c;
        break;
      }
    }
  }
  return PracticePlay(scenario: s, steps: steps, cases: cases, condition: end);
}

/// The rule check: the ids of rules whose removal changes no case's
/// outcome on the rules' record. Every scenario must give none: a rule
/// that changes nothing does not decide anything.
List<String> idleRules(PracticeScenario s, PracticeModel m) {
  final full = [for (final c in replay(s, m, const []).cases) c.rules.key];
  return [
    for (final r in s.rules)
      if (_same([
        for (final c in replay(s, m, const [], without: {r.id}).cases) c.rules.key,
      ], full))
        r.id,
  ];
}

bool _same(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// A small seeded random number generator (xorshift32) that gives the same
/// numbers on every platform, so a seed always makes the same variant.
class SeededRandom {
  SeededRandom(int seed) : _x = (seed & _mask) == 0 ? 0x9e3779b9 : seed & _mask;
  static const _mask = 0xffffffff;
  int _x;

  int _next() {
    var x = _x;
    x ^= (x << 13) & _mask;
    x ^= x >> 17;
    x ^= (x << 5) & _mask;
    return _x = x & _mask;
  }

  /// A number from 0 to [max] - 1.
  int nextInt(int max) => max <= 1 ? 0 : _next() % max;

  /// A number from [lo] to [hi], both included.
  int between(int lo, int hi) => lo + nextInt(hi - lo + 1);

  bool nextBool() => nextInt(2) == 1;

  /// [list] in a random order.
  List<T> shuffled<T>(List<T> list) {
    final l = List.of(list);
    for (var i = l.length - 1; i > 0; i--) {
      final j = nextInt(i + 1);
      final t = l[i];
      l[i] = l[j];
      l[j] = t;
    }
    return l;
  }
}

// ---- runs, mastery and the journal ----

/// The two kinds of run.
const practiceMode = 'practice', checkMode = 'check';

/// Practice runs to finish after a check before the next check opens.
const practiceRunsBetweenChecks = 3;

/// A saved run with its scenario and choices read back.
class SavedPlay {
  SavedPlay(this.row, this.scenario) : choices = _choices(row.choices);
  final PlayRow row;
  final PracticeScenario scenario;
  final List<String> choices;

  bool get finished => row.finished != null;
  bool get isCheck => row.mode == checkMode;
  int get stepCount => scenario.steps.length;

  /// Choices matching the rules as a whole percentage.
  int get percent => row.steps == 0 ? 0 : (row.score * 100 / row.steps).round();

  static List<String> _choices(String text) {
    try {
      final j = jsonDecode(text);
      return [
        for (final x in j is List ? j : const [])
          if (x is String) x,
      ];
    } on FormatException {
      return const [];
    }
  }
}

/// Where a learner stands on a game: the run under way, the last five
/// finished, and the checks (the first is the starting point).
class PracticeStanding {
  const PracticeStanding({
    required this.unfinished,
    required this.recent,
    required this.checks,
    required this.practiceSinceCheck,
  });

  /// The run that can be continued, null when none.
  final SavedPlay? unfinished;

  /// The last five finished runs, newest first.
  final List<SavedPlay> recent;

  /// Finished checks, oldest first.
  final List<SavedPlay> checks;

  /// Practice runs finished since the latest check.
  final int practiceSinceCheck;

  SavedPlay? get baseline => checks.firstOrNull;
  SavedPlay? get latestCheck => checks.length < 2 ? null : checks.last;

  /// The next run must be the starting check.
  bool get needsBaseline => checks.isEmpty;

  bool get checkOpen => checks.isNotEmpty && practiceSinceCheck >= practiceRunsBetweenChecks;

  int get runsToCheck => (practiceRunsBetweenChecks - practiceSinceCheck).clamp(0, practiceRunsBetweenChecks);

  /// Points gained from the starting check to the latest, null before a
  /// second check.
  int? get gain => latestCheck == null ? null : latestCheck!.percent - baseline!.percent;
}

/// "9 of 12 choices matched the rules".
String playScoreText(int score, int steps) =>
    '$score of $steps ${steps == 1 ? 'choice' : 'choices'} matched the rules';

/// The note title a game's reflections go into.
String practiceJournalTitle(String gameTitle) => 'Practice journal: $gameTitle';

/// The tag on practice journal notes.
const practiceJournalTag = 'practice game';

extension PracticeRuns on LearningBook {
  Future<List<PlayRow>> _playRows(String game, {bool all = false}) {
    final q = db.select(db.learnPlays)..where((p) => p.game.equals(game));
    if (!all) q.where((p) => p.deleted.not());
    return q.get();
  }

  /// Starts a run of [g] in [mode] on a seed this game has never used,
  /// even in a run since deleted. Returns its id.
  Future<String> startPlay(PracticeGame g, {required String mode, required String today, int? seed}) async {
    final used = {for (final p in await _playRows(g.id, all: true)) p.seed};
    final pick = SeededRandom(DateTime.now().microsecondsSinceEpoch);
    var s = seed ?? pick.between(1, 0x7fffffff);
    while (used.contains(s)) {
      s = pick.between(1, 0x7fffffff);
    }
    final scenario = g.generate(s, cases: mode == checkMode ? g.checkCases : g.practiceCases);
    final id = newId();
    await save(
      db.learnPlays,
      LearnPlaysCompanion.insert(
        id: id,
        game: g.id,
        mode: Value(mode),
        seed: s,
        day: today,
        scenario: scenario.encode(),
        steps: Value(scenario.steps.length),
        deleted: const Value(false),
      ),
      id,
    );
    return id;
  }

  Future<SavedPlay?> savedPlay(String id) async {
    final r = await (db.select(
      db.learnPlays,
    )..where((p) => p.id.equals(id) & p.deleted.not())).getSingleOrNull();
    final s = r == null ? null : PracticeScenario.decode(r.scenario);
    return r == null || s == null ? null : SavedPlay(r, s);
  }

  /// Keeps [choices] for run [id]; once every step is chosen, its score
  /// and result too. Gives the run replayed.
  Future<PracticePlay?> choosePlay(
    String id,
    List<String> choices,
    PracticeModel m, {
    required String now,
  }) async {
    final p = await savedPlay(id);
    if (p == null || p.finished) return null;
    final play = replay(p.scenario, m, choices);
    await save(
      db.learnPlays,
      p.row.copyWith(
        choices: jsonEncode(choices),
        score: play.agreed,
        steps: play.steps.length,
        finished: Value(play.finished ? now : null),
        result: play.condition?.result ?? '',
      ),
      id,
    );
    return play;
  }

  /// Drops an unfinished run (Restart).
  Future<void> discardPlay(String id) => remove(db.learnPlays, id);

  /// Where the learner stands on [game].
  Future<PracticeStanding> practiceStanding(String game) async {
    final plays = <SavedPlay>[];
    for (final r in await _playRows(game)) {
      final s = PracticeScenario.decode(r.scenario);
      if (s != null) plays.add(SavedPlay(r, s));
    }
    int byTime(SavedPlay a, SavedPlay b) {
      final x = (a.row.finished ?? '').compareTo(b.row.finished ?? '');
      return x != 0 ? x : a.row.hlc.compareTo(b.row.hlc);
    }

    final done = plays.where((p) => p.finished).toList()..sort(byTime);
    final open = plays.where((p) => !p.finished).toList()..sort((a, b) => a.row.hlc.compareTo(b.row.hlc));
    final checks = done.where((p) => p.isCheck).toList();
    final lastCheck = checks.lastOrNull;
    return PracticeStanding(
      unfinished: open.lastOrNull,
      recent: done.reversed.take(5).toList(),
      checks: checks,
      practiceSinceCheck: lastCheck == null
          ? 0
          : done.where((p) => !p.isCheck && byTime(p, lastCheck) > 0).length,
    );
  }

  /// Adds a reflection to the game's journal note (made the first time),
  /// newest at the end. Gives the note's id.
  Future<String> saveReflection({
    required String gameTitle,
    required String prompt,
    required String answer,
    required String summary,
    required String today,
  }) async {
    final title = practiceJournalTitle(gameTitle);
    final note = (await (db.select(
      db.learnNotes,
    )..where((n) => n.deleted.not() & n.title.equals(title))).get()).firstOrNull;
    final entry = '## ${niceDate(today)} · $summary\n\n**$prompt**\n\n${answer.trim()}';
    if (note == null) {
      final id = newId();
      await save(
        db.learnNotes,
        LearnNotesCompanion.insert(
          id: id,
          title: title,
          body: Value(
            'What you wrote after each run of $gameTitle, a practice game. '
            'All cases are made up.\n\n$entry',
          ),
          tags: const Value(practiceJournalTag),
          created: today,
          updated: today,
        ),
        id,
      );
      return id;
    }
    await save(
      db.learnNotes,
      note.copyWith(body: '${note.body.trimRight()}\n\n$entry', updated: today),
      note.id,
    );
    return note.id;
  }
}
