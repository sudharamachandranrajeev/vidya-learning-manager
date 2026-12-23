/// Practice games ("learn by playing"): the card on a program page, a
/// game's page (starting check, practice runs, later checks, the last five
/// results, Continue or Restart) and the run itself (the ready screen with
/// the goal and the rules, one choice at a time with feedback, the results,
/// then a reflection saved to the learner's notes). The engine lives in
/// domain/practice.dart; the games in domain/practice_games.dart.
library;

import 'package:brahma_core/brahma_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/providers.dart';
import '../domain/practice.dart';
import '../domain/practice_games.dart';
import 'common.dart';
import 'markdown.dart';
import 'zen.dart';

Future<void> openPracticeGame(BuildContext context, String gameId) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => PracticeGamePage(gameId)));

Future<void> openPracticeRun(BuildContext context, String gameId, String playId) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => PracticeRunPage(gameId, playId)));

final practiceStandingProvider = FutureProvider.family<PracticeStanding, String>((ref, game) {
  ref.watch(revisionProvider);
  return ref.watch(sessionProvider).book.practiceStanding(game);
});

final savedPlayProvider = FutureProvider.family<SavedPlay?, String>((ref, id) {
  ref.watch(revisionProvider);
  return ref.watch(sessionProvider).book.savedPlay(id);
});

String _modeName(SavedPlay p) => p.isCheck ? 'Check' : 'Practice run';

String _resultText(PracticeGame g, String result) => switch (result) {
  'win' => 'Every record matched the rules',
  'lose' => g.loseText,
  _ => 'Some records differed from the rules',
};

/// The program page's way into its practice games; nothing when the
/// program has none.
class PracticeGamesTile extends StatelessWidget {
  const PracticeGamesTile(this.programTitle, {super.key});
  final String programTitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final g in gamesFor(programTitle))
        Card(
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            key: Key('practice-tile-${g.id}'),
            leading: const Icon(Icons.sports_esports_outlined),
            title: Text('Practice game: ${g.title}'),
            subtitle: Text(g.about),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => openPracticeGame(context, g.id),
          ),
        ),
    ],
  );
}

/// Links to a rule's sources; each asks before it opens.
class _Refs extends StatelessWidget {
  const _Refs(this.refs);
  final List<PracticeRef> refs;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final r in refs.where((r) => r.isWebLink))
        TextButton.icon(
          style: TextButton.styleFrom(alignment: Alignment.centerLeft),
          icon: const Icon(Icons.open_in_new, size: 18),
          label: Text(r.title),
          onPressed: () => confirmOpenLink(context, r.url),
        ),
    ],
  );
}

/// A page body: centred, at most 800 wide.
class _Body extends StatelessWidget {
  const _Body({required this.children, this.listKey});
  final List<Widget> children;
  final Key? listKey;

  @override
  Widget build(BuildContext context) => ListView(
    key: listKey,
    padding: EdgeInsets.fromLTRB(16, 8, 16, 32 + MediaQuery.paddingOf(context).bottom),
    children: [
      Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
        ),
      ),
    ],
  );
}

/// A line that says what is happening while a write runs.
class _Working extends StatelessWidget {
  const _Working(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Column(
      key: const Key('practice-working'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [const LinearProgressIndicator(), const SizedBox(height: 4), Text(text)],
    ),
  );
}

/// A game: where the learner stands, the button for the next run, and the
/// last five results.
class PracticeGamePage extends ConsumerStatefulWidget {
  const PracticeGamePage(this.gameId, {super.key});
  final String gameId;

  @override
  ConsumerState<PracticeGamePage> createState() => _PracticeGamePageState();
}

class _PracticeGamePageState extends ConsumerState<PracticeGamePage> {
  String? _working;

  /// Starts a run. With [discard] (Restart), the new run is made first and
  /// the old one dropped after it, in one transaction: either both happen
  /// or neither does.
  Future<void> _start(PracticeGame g, String mode, {String? discard}) async {
    setState(() => _working = mode == checkMode ? 'Making a new check…' : 'Making a new practice run…');
    try {
      final id = await ref.mutate(
        (s) => s.db.transaction(() async {
          final id = await s.book.startPlay(g, mode: mode, today: today());
          if (discard != null) await s.book.discardPlay(discard);
          return id;
        }),
      );
      if (mounted) await openPracticeRun(context, g.id, id);
    } catch (e) {
      // Read the runs again, so the page never shows one that is gone.
      ref.invalidate(practiceStandingProvider(g.id));
      if (mounted) notify(context, 'Could not start the run: $e', status: KitStatus.warning);
    } finally {
      if (mounted) setState(() => _working = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final g = practiceGame(widget.gameId);
    if (g == null) return const Scaffold(body: Center(child: Text('This game is not available.')));
    final text = Theme.of(context).textTheme;
    return Backdrop(
      child: Scaffold(
        appBar: AppBar(title: Text(g.title)),
        body: AsyncView(
          ref.watch(practiceStandingProvider(g.id)),
          builder: (s) {
            final open = s.unfinished;
            final busy = _working != null;
            return _Body(
              listKey: const Key('practice-game'),
              children: [
                Text(g.about, style: text.bodyLarge),
                const SizedBox(height: 12),
                SectionCard(
                  title: 'Your progress',
                  child: Column(
                    key: const Key('practice-progress'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (s.needsBaseline)
                        Text(
                          'Start with a short check of ${g.checkCases} made-up ${g.casesWord}. It shows where you '
                          'are now, so it gives no hints. Practice runs come after it.',
                        )
                      else ...[
                        Text('Starting check: ${s.baseline!.percent}% of choices matched the rules.'),
                        if (s.latestCheck != null)
                          Text(
                            'Latest check: ${s.latestCheck!.percent}% '
                            '(${s.gain! >= 0 ? 'up' : 'down'} ${s.gain!.abs()} points).',
                          ),
                        Text(
                          s.checkOpen
                              ? 'A new check is ready. It uses ${g.casesWord} you have not seen.'
                              : 'Next check after ${s.runsToCheck} more practice '
                                    '${s.runsToCheck == 1 ? 'run' : 'runs'}.',
                        ),
                      ],
                    ],
                  ),
                ),
                if (busy) _Working(_working!),
                if (open != null) ...[
                  Text(
                    'You have a ${_modeName(open).toLowerCase()} under way: '
                    '${open.choices.length} of ${open.stepCount} choices made.',
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        key: const Key('practice-continue'),
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('Continue'),
                        onPressed: busy ? null : () => openPracticeRun(context, g.id, open.row.id),
                      ),
                      OutlinedButton.icon(
                        key: const Key('practice-restart'),
                        icon: const Icon(Icons.restart_alt),
                        label: const Text('Restart'),
                        onPressed: busy
                            ? null
                            : () async {
                                final n = open.choices.length;
                                final sure = await askSure(
                                  context,
                                  'Restart?',
                                  'Your $n ${n == 1 ? 'choice' : 'choices'} will be lost.',
                                  action: 'Restart',
                                );
                                if (sure && mounted) await _start(g, open.row.mode, discard: open.row.id);
                              },
                      ),
                    ],
                  ),
                ] else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        key: const Key('practice-start'),
                        icon: const Icon(Icons.play_arrow),
                        label: Text(
                          s.needsBaseline
                              ? 'Take the starting check'
                              : s.checkOpen
                              ? 'Take the check'
                              : 'Start a practice run',
                        ),
                        onPressed: busy
                            ? null
                            : () => _start(g, s.needsBaseline || s.checkOpen ? checkMode : practiceMode),
                      ),
                      if (s.checkOpen)
                        OutlinedButton(
                          key: const Key('practice-start-practice'),
                          onPressed: busy ? null : () => _start(g, practiceMode),
                          child: const Text('Practise first'),
                        ),
                    ],
                  ),
                const SizedBox(height: 16),
                SectionCard(
                  title: 'Last five results',
                  child: s.recent.isEmpty
                      ? const Text('No finished runs yet.')
                      : Column(
                          key: const Key('practice-recent'),
                          children: [
                            for (final p in s.recent)
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: Icon(
                                  p.row.result == 'win' ? Icons.check_circle_outline : Icons.flag_outlined,
                                ),
                                title: Text('${_modeName(p)} · ${niceDate(p.row.day)}'),
                                subtitle: Text(
                                  '${playScoreText(p.row.score, p.row.steps)}. ${_resultText(g, p.row.result)}.',
                                ),
                              ),
                          ],
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// One run: the ready screen, the steps, the results and the reflection.
class PracticeRunPage extends ConsumerStatefulWidget {
  const PracticeRunPage(this.gameId, this.playId, {super.key});
  final String gameId, playId;

  @override
  ConsumerState<PracticeRunPage> createState() => _PracticeRunPageState();
}

class _PracticeRunPageState extends ConsumerState<PracticeRunPage> {
  /// The choices so far; read from the saved run once.
  List<String>? _choices;

  /// Past the ready screen.
  var _begun = false;

  /// The step whose feedback is showing (practice runs only).
  int? _feedback;

  String? _working;
  final _answer = TextEditingController();

  /// The reflection is saved or skipped.
  var _reflected = false;

  @override
  void dispose() {
    _answer.dispose();
    super.dispose();
  }

  Future<void> _choose(PracticeGame g, SavedPlay p, String choiceId) async {
    final next = [...?_choices, choiceId];
    setState(() => _working = 'Saving your choice…');
    try {
      final play = await ref.mutate(
        (s) => s.book.choosePlay(p.row.id, next, g.model, now: DateTime.now().toUtc().toIso8601String()),
      );
      if (!mounted) return;
      if (play == null) {
        // Finished or restarted elsewhere: nothing here can be saved.
        notify(context, 'This run changed on another device.', status: KitStatus.warning);
        await Navigator.of(context).maybePop();
        return;
      }
      setState(() {
        _choices = next;
        if (!p.isCheck) _feedback = next.length - 1;
      });
    } catch (e) {
      if (mounted) notify(context, 'Could not save your choice: $e. Try again.', status: KitStatus.warning);
    } finally {
      if (mounted) setState(() => _working = null);
    }
  }

  Future<void> _reflect(PracticeGame g, SavedPlay p, PracticePlay play, String prompt) async {
    if (_answer.text.trim().isEmpty) return notify(context, 'Write an answer first, or choose Skip.');
    setState(() => _working = 'Saving to your notes…');
    try {
      await ref.mutate(
        (s) => s.book.saveReflection(
          gameTitle: g.title,
          prompt: prompt,
          answer: _answer.text,
          summary: '${_modeName(p)} · ${playScoreText(play.agreed, play.steps.length)}',
          today: today(),
        ),
      );
      if (!mounted) return;
      setState(() => _reflected = true);
      notify(context, 'Saved to your notes.', status: KitStatus.good);
    } catch (e) {
      if (mounted) notify(context, 'Could not save to your notes: $e', status: KitStatus.warning);
    } finally {
      if (mounted) setState(() => _working = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final g = practiceGame(widget.gameId);
    if (g == null) return const Scaffold(body: Center(child: Text('This game is not available.')));
    return Backdrop(
      child: AsyncView(
        ref.watch(savedPlayProvider(widget.playId)),
        builder: (p) {
          if (p == null) {
            return const Scaffold(body: Center(child: Text('This run was restarted or deleted.')));
          }
          final choices = _choices ??= p.choices;
          final play = replay(p.scenario, g.model, choices);
          final List<Widget> body;
          if (!_begun && choices.isEmpty) {
            body = _ready(g, p);
          } else if (_feedback != null) {
            body = _feedbackView(p, play, play.steps[_feedback!]);
          } else if (!play.finished) {
            body = _stepView(g, p, play, play.next!);
          } else {
            body = _results(g, p, play);
          }
          return Scaffold(
            appBar: AppBar(title: Text('${g.title}: ${_modeName(p).toLowerCase()}')),
            body: _Body(
              listKey: const Key('practice-run'),
              children: [if (_working != null) _Working(_working!), ...body],
            ),
          );
        },
      ),
    );
  }

  List<Widget> _ready(PracticeGame g, SavedPlay p) {
    final s = p.scenario;
    final text = Theme.of(context).textTheme;
    return [
      Text('Before you start', style: text.titleLarge),
      const SizedBox(height: 8),
      Text(s.goal, key: const Key('practice-goal'), style: text.bodyLarge),
      const SizedBox(height: 8),
      Text(
        p.isCheck
            ? 'This check has ${s.cases.length} made-up ${g.casesWord} and ${s.steps.length} choices. There are no '
                  'hints during a check: you see how you did at the end.'
            : 'This run has ${s.cases.length} made-up ${g.casesWord} and ${s.steps.length} choices. After each '
                  'choice you see what it changed, what the rules say, and why.',
      ),
      if (s.notes.isNotEmpty) ...[const SizedBox(height: 8), Text(s.notes)],
      const SizedBox(height: 16),
      SectionCard(
        title: 'The rules that decide',
        child: Column(
          key: const Key('practice-rules'),
          children: [
            for (final r in [...s.rules, s.fallback])
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(bottom: 8),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                title: Text('${r.label}: ${r.title}'),
                children: [Text(r.feedback), _Refs(r.refs)],
              ),
          ],
        ),
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: FilledButton.icon(
          key: const Key('practice-begin'),
          icon: const Icon(Icons.play_arrow),
          label: const Text('Start'),
          onPressed: () => setState(() => _begun = true),
        ),
      ),
    ];
  }

  /// The case's header and the steps of it already chosen.
  List<Widget> _caseSoFar(PracticeGame g, SavedPlay p, PracticePlay play, PlayedStep at) {
    final s = p.scenario;
    final c = s.cases[at.caseIndex];
    final text = Theme.of(context).textTheme;
    final index = play.steps.indexOf(at);
    final before = play.steps.take(index).where((x) => x.caseIndex == at.caseIndex);
    return [
      LinearProgressIndicator(value: play.chosen / play.steps.length),
      const SizedBox(height: 4),
      Text(
        '${g.caseWord[0].toUpperCase()}${g.caseWord.substring(1)} ${at.caseIndex + 1} of ${s.cases.length} · '
        'choice ${index + 1} of ${play.steps.length}',
      ),
      const SizedBox(height: 12),
      Text(c.title, style: text.titleLarge),
      if (c.intro.isNotEmpty) Text(c.intro),
      for (final x in before)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text('${x.step.text}\nYou chose: ${x.choice!.label}.', style: text.bodySmall),
        ),
      const SizedBox(height: 12),
    ];
  }

  List<Widget> _stepView(PracticeGame g, SavedPlay p, PracticePlay play, PlayedStep at) => [
    ..._caseSoFar(g, p, play, at),
    Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          at.step.text,
          key: const Key('practice-step'),
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ),
    ),
    const SizedBox(height: 8),
    Text(g.ask),
    const SizedBox(height: 8),
    for (final c in at.step.choices)
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: OutlinedButton(
          key: Key('choice-${c.id}'),
          style: OutlinedButton.styleFrom(
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
          onPressed: _working != null ? null : () => _choose(g, p, c.id),
          child: Text(c.label),
        ),
      ),
  ];

  List<Widget> _feedbackView(SavedPlay p, PracticePlay play, PlayedStep at) {
    final g = practiceGame(widget.gameId)!;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final r = at.rule;
    final last = at.isLastIn(p.scenario);
    final c = play.cases[at.caseIndex];
    return [
      ..._caseSoFar(g, p, play, at),
      Text(at.step.text),
      const SizedBox(height: 8),
      Card(
        key: const Key('practice-feedback'),
        color: at.agrees ? scheme.secondaryContainer : scheme.errorContainer,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: DefaultTextStyle.merge(
            style: TextStyle(color: at.agrees ? scheme.onSecondaryContainer : scheme.onErrorContainer),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  at.agrees ? 'That matches the rules.' : 'That is not what the rules say.',
                  style: text.titleMedium?.copyWith(
                    color: at.agrees ? scheme.onSecondaryContainer : scheme.onErrorContainer,
                  ),
                ),
                const SizedBox(height: 8),
                Text('You chose: ${at.choice!.label}.'),
                Text('Your record: ${g.model.change(at.yoursBefore!, at.yoursAfter!)}'),
                Text('The rules: ${g.model.change(at.rulesBefore, at.rulesAfter)}'),
              ],
            ),
          ),
        ),
      ),
      SectionCard(
        title: '${r.label}: ${r.title}',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [Text(r.feedback), _Refs(r.refs)],
        ),
      ),
      if (last) _CaseResult(p.scenario.cases[at.caseIndex].title, c),
      Align(
        alignment: Alignment.centerLeft,
        child: FilledButton(
          key: const Key('practice-next'),
          onPressed: () => setState(() => _feedback = null),
          child: Text(play.finished ? 'See results' : 'Next'),
        ),
      ),
    ];
  }

  List<Widget> _results(PracticeGame g, SavedPlay p, PracticePlay play) {
    final text = Theme.of(context).textTheme;
    final end = play.condition;
    final prompt = p.scenario.prompt;
    return [
      Text(end?.text ?? '', key: const Key('practice-result'), style: text.titleLarge),
      const SizedBox(height: 4),
      Text('${playScoreText(play.agreed, play.steps.length)}.', style: text.bodyLarge),
      const SizedBox(height: 12),
      for (final c in play.cases) _CaseResult(p.scenario.cases[c.index].title, c),
      SectionCard(
        title: 'Reflect',
        child: _reflected
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Done. Your answers are in your notes, under the "Practice journal" note.'),
                  const SizedBox(height: 8),
                  FilledButton(
                    key: const Key('practice-done'),
                    onPressed: () => Navigator.of(context).maybePop(),
                    child: const Text('Back to the game'),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(prompt, style: text.bodyLarge),
                  const SizedBox(height: 8),
                  TextField(
                    key: const Key('reflect-answer'),
                    controller: _answer,
                    minLines: 3,
                    maxLines: 8,
                    decoration: const InputDecoration(labelText: 'Your answer'),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        key: const Key('reflect-save'),
                        icon: const Icon(Icons.note_add_outlined),
                        label: const Text('Save to notes'),
                        onPressed: _working != null ? null : () => _reflect(g, p, play, prompt),
                      ),
                      TextButton(
                        key: const Key('reflect-skip'),
                        onPressed: () => setState(() => _reflected = true),
                        child: const Text('Skip'),
                      ),
                    ],
                  ),
                ],
              ),
      ),
    ];
  }
}

/// A case's two records side by side: the rules' and the learner's.
class _CaseResult extends StatelessWidget {
  const _CaseResult(this.title, this.c);
  final String title;
  final PlayedCase c;

  @override
  Widget build(BuildContext context) => SectionCard(
    title: title,
    trailing: Icon(c.matches ? Icons.check_circle_outline : Icons.error_outline),
    child: Column(
      key: Key('case-result-${c.index}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(c.matches ? 'Your record matches the rules.' : 'Your record differs from the rules.'),
        const SizedBox(height: 8),
        Text('The rules', style: Theme.of(context).textTheme.titleSmall),
        Text(c.rules.text),
        const SizedBox(height: 8),
        Text('Your record', style: Theme.of(context).textTheme.titleSmall),
        Text(c.yours?.text ?? ''),
      ],
    ),
  );
}
