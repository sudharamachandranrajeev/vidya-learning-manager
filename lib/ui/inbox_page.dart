/// The For you page (the suggestion inbox) and other Brahma apps' daily
/// "Today" summaries.
library;

import 'package:brahma_core/brahma_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/providers.dart';
import '../db/database.dart';
import '../domain/accreditations.dart';
import '../domain/built_in.dart';
import '../domain/catalogue.dart';
import '../domain/for_you.dart';
import '../domain/inbox.dart';
import '../domain/vault.dart';
import 'accreditations_page.dart';
import 'common.dart';
import 'dialogs.dart';
import 'pathway_page.dart';
import 'soft.dart';
import 'suggested.dart';
import 'topic_page.dart';
import 'work_log_page.dart';
import 'zen.dart';

String _now() => DateTime.now().toUtc().toIso8601String();

final pendingSuggestionsProvider = FutureProvider<List<SuggestionRow>>((ref) {
  ref.watch(revisionProvider);
  return ref.watch(sessionProvider).book.pendingSuggestions();
});

final putAwayProvider = FutureProvider<List<({String id, String title})>>((ref) {
  ref.watch(revisionProvider);
  return ref.watch(sessionProvider).book.putAway();
});

/// The course picks. A course already waiting as a suggestion is left out.
final forYouProvider = FutureProvider<List<Pick>>((ref) async {
  final stats = ref.watch(statsProvider.future), items = ref.watch(itemsProvider.future);
  final path = ref.watch(chosenPathProvider.future), away = ref.watch(putAwayProvider.future);
  final waiting = ref.watch(pendingSuggestionsProvider.future);
  final outside = ref.watch(accreditationsProvider.future), web = ref.watch(webCoursesProvider.future);
  final s = await stats, mine = await items, gone = await away;
  return forYou(
    s,
    catalogue(s, mine),
    [
      for (final b in builtInCourses) Candidate.vidya(b),
      for (final a in await outside.onError((_, _) => const <Accreditation>[])) ?a.candidate,
      for (final x in (await web).found) ?x.candidate,
    ],
    known: [
      for (final i in mine)
        if (i.url.isNotEmpty) i.url,
      for (final x in gone) x.title,
    ],
    hidden: {for (final x in gone) x.id, for (final x in await waiting) x.id},
    pathway: (await path)?.courses ?? const [],
  );
});

final otherAppsTodayProvider = FutureProvider<List<OtherAppToday>>((ref) {
  ref.watch(revisionProvider);
  return ref.watch(sessionProvider).book.otherAppsToday();
});

/// Publishes Vidya's compact summary to `bridge_today_summary` whenever data
/// changes (skipping writes when nothing changed).
final publishTodayProvider = FutureProvider<void>((ref) async {
  ref.watch(revisionProvider);
  try {
    await ref.read(sessionProvider).book.publishTodaySummary(today: today(), now: _now());
  } on Object {
    // Best-effort bridge update; never block Home.
  }
});

/// Compact Home card showing today's summary from Udyoga / Sachiva when
/// present on the sync bridge.
class AcrossBrahmaTodayCard extends ConsumerWidget {
  const AcrossBrahmaTodayCard({super.key});

  static String _appName(String id) =>
      id.isEmpty ? 'Another app' : '${id[0].toUpperCase()}${id.substring(1)}';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final others = ref.watch(otherAppsTodayProvider).value ?? const <OtherAppToday>[];
    if (others.isEmpty) return const SizedBox.shrink();
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: SectionCard(
        title: 'Across Brahma today',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final o in others) ...[
              Text(
                '${_appName(o.source)}: ${o.summary.headline.isEmpty ? 'Updated ${o.day}' : o.summary.headline}',
                style: t.titleSmall,
              ),
              for (final item in o.summary.items.take(3))
                Padding(
                  padding: const EdgeInsets.only(top: 4, left: 8),
                  child: Row(
                    children: [
                      Icon(
                        item.urgent ? Icons.priority_high : Icons.circle_outlined,
                        size: 14,
                        color: item.urgent ? Theme.of(context).colorScheme.error : muted(context),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          item.detail.isEmpty ? item.label : '${item.label} — ${item.detail}',
                          style: t.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
            ],
          ],
        ),
      ),
    );
  }
}

Future<void> openForYou(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const Backdrop(child: InboxPage())));

BuiltInCourse? _builtIn(SuggestionRow s) =>
    s.kind == 'course' ? builtInCourses.where((b) => b.title == s.actionPayload).firstOrNull : null;

/// What accepting [s] does, as its button's words.
String suggestionAction(SuggestionRow s) => switch (s.kind) {
  'course' when _builtIn(s) != null => 'Add',
  'review' when s.actionPayload.isNotEmpty => 'Revisit',
  'portfolio' => 'Add to portfolio',
  'material' || 'news' || 'job' => 'Save to notes',
  _ => 'Got it',
};

IconData suggestionIcon(SuggestionRow s) => switch (s.kind) {
  'course' => Icons.menu_book_outlined,
  'review' => Icons.replay,
  'portfolio' => Icons.folder_special_outlined,
  'job' => Icons.work_outline,
  _ => Icons.article_outlined,
};

/// Does what [suggestionAction] says: adds the course, opens the topic to
/// revisit, or saves the portfolio item or note.
Future<void> acceptSuggestion(BuildContext context, WidgetRef ref, SuggestionRow s) async {
  final app = ProviderScope.containerOf(context, listen: false);
  // The course first: if adding it fails, the suggestion is still there.
  final course = _builtIn(s);
  if (course != null) await addBuiltInCourse(context, ref, course);
  await app.mutate((x) => x.book.approveSuggestion(s.id, today: today(), now: _now()));
  if (course != null || !context.mounted) return;
  if (s.kind == 'review' && s.actionPayload.isNotEmpty) {
    await openTopic(context, s.actionPayload);
    return;
  }
  notify(context, 'Done: ${s.title}', status: KitStatus.good);
}

/// Puts [s] away for good.
Future<void> declineSuggestion(BuildContext context, WidgetRef ref, SuggestionRow s) async {
  await ref.mutate((x) => x.book.rejectSuggestion(s.id, now: _now()));
  if (context.mounted) notify(context, 'Not suggested again. Undo it under For you.');
}

/// Adds the course [p] suggests, or opens its page on the web.
Future<void> acceptPick(BuildContext context, WidgetRef ref, Pick p) async => p.course.builtIn == null
    ? await openLink(context, p.course.url)
    : await addBuiltInCourse(context, ref, p.course.builtIn!);

/// Puts the course [p] suggests away for good.
Future<void> declinePick(BuildContext context, WidgetRef ref, Pick p) async {
  await ref.mutate((x) => x.book.putAwayPick(p.course.id, p.course.title, now: _now()));
  if (context.mounted) notify(context, 'Not suggested again. Undo it under For you.');
}

/// Course picks first, then the suggestion inbox: rules-based (works with AI off) + optional
/// daily AI review. Each item keeps its source link and date, and waits for a tap.
class InboxPage extends ConsumerStatefulWidget {
  const InboxPage({super.key});

  @override
  ConsumerState<InboxPage> createState() => _InboxPageState();
}

class _InboxPageState extends ConsumerState<InboxPage> {
  var _busy = false;

  /// The picks as they were when the page came to the front. What is added or
  /// put away leaves; nothing else moves until the next visit.
  List<Pick>? _held;
  bool _front = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final front = Visibility.of(context);
    if (front == _front) return;
    _front = front;
    _held = null;
  }

  List<Pick>? _picks() {
    final found = ref.watch(forYouProvider);
    final fresh = found.value;
    final stats = ref.watch(statsProvider).value;
    final away = ref.watch(putAwayProvider).value;
    if (fresh == null || stats == null || away == null) return null;
    final gone = {for (final x in away) x.id, for (final p in stats.programs) courseSuggestionId(p.title)};
    final left = [
      for (final p in _held ?? const <Pick>[])
        if (!gone.contains(p.course.id)) p,
    ];
    if (left.isNotEmpty) return _held = left;
    // Not while they are being worked out again: these may be the old ones.
    if (!found.isLoading) _held = fresh;
    return [
      for (final p in fresh)
        if (!gone.contains(p.course.id)) p,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final aiSetup = ref.watch(helpAiProvider).value;
    final aiOn = aiSetup != null && aiSetup.via != HelpAi.chat;
    final t = Theme.of(context).textTheme;
    return PageScaffold(
      title: 'For you',
      banner: 'page.foryou',
      body: AsyncView(
        ref.watch(pendingSuggestionsProvider),
        onRetry: () => ref.invalidate(pendingSuggestionsProvider),
        builder: (items) => ListView(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 96 + MediaQuery.paddingOf(context).bottom),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 800),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ..._pickCards(context),
                    WebRefreshLine(
                      onRefreshed: () {
                        if (mounted) setState(() => _held = null);
                      },
                    ),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
                      child: Text('From your pathway, quizzes and notes', style: t.titleMedium),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.tonalIcon(
                          key: const Key('inbox-check-rules'),
                          icon: const Icon(Icons.rule_outlined),
                          label: const Text('Check again'),
                          onPressed: _busy ? null : _runRules,
                        ),
                        OutlinedButton.icon(
                          key: const Key('inbox-ai-review'),
                          icon: const Icon(Icons.auto_awesome_outlined),
                          label: const Text('Daily AI review'),
                          onPressed: _busy || !aiOn ? null : _runAi,
                        ),
                      ],
                    ),
                    if (!aiOn)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          'AI review is optional and off. Connect a provider in Ask AI to enable it; the other suggestions work offline.',
                          style: t.bodySmall?.copyWith(color: muted(context)),
                        ),
                      ),
                    const SizedBox(height: 16),
                    if (items.isEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 0, 4, 16),
                        child: Text(
                          'Nothing waiting. Vidya looks once a day, offline. Nothing is added until you tap.',
                          style: t.bodyMedium?.copyWith(color: muted(context)),
                        ),
                      )
                    else
                      for (final s in items)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: SectionCard(
                            key: Key('suggestion-${s.id}'),
                            title: s.title,
                            trailing: Chip(
                              label: Text(s.origin == 'ai' ? 'AI' : 'Offline'),
                              visualDensity: VisualDensity.compact,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (s.detail.isNotEmpty) Text(s.detail),
                                if (s.beforeText.isNotEmpty || s.afterText.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(8),
                                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        if (s.beforeText.isNotEmpty)
                                          Text('Before: ${s.beforeText}', style: t.bodySmall),
                                        if (s.afterText.isNotEmpty)
                                          Text('After: ${s.afterText}', style: t.bodySmall),
                                      ],
                                    ),
                                  ),
                                ],
                                if (s.sourceDate.isNotEmpty || s.sourceUrl.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    [
                                      if (s.sourceDate.isNotEmpty) 'Date: ${s.sourceDate}',
                                      if (s.sourceUrl.isNotEmpty) s.sourceUrl,
                                    ].join(' · '),
                                    style: t.bodySmall?.copyWith(color: muted(context)),
                                  ),
                                ],
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  children: [
                                    FilledButton.tonalIcon(
                                      key: Key('approve-${s.id}'),
                                      icon: const Icon(Icons.check),
                                      label: Text(suggestionAction(s)),
                                      onPressed: _busy ? null : () => _approve(s),
                                    ),
                                    TextButton.icon(
                                      key: Key('reject-${s.id}'),
                                      icon: const Icon(Icons.close),
                                      label: const Text('Not for me'),
                                      onPressed: _busy ? null : () => _reject(s),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                    const FromYourWorkCard(),
                    _PutAwayCard(onUndone: () => _held = null),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _pickCards(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final quiet = t.bodySmall?.copyWith(color: muted(context));
    final picks = _picks();
    if (picks == null) return const [];
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
        child: Text(
          picks.isEmpty
              ? 'You have every course Vidya could suggest, or put the rest away.'
              : 'Up to ten courses, chosen on this device: 40% like the ones you finished, 20% like the ones '
                    'you started, 20% to go with the ones you added, and 20% new. A group with nothing in it '
                    'gives its share to the others.',
          style: quiet,
        ),
      ),
      for (final g in PickGroup.values)
        if ([
              for (final p in picks)
                if (p.group == g) p,
            ]
            case final mine when mine.isNotEmpty)
          Padding(
            key: ValueKey('picks-${g.name}'),
            padding: const EdgeInsets.only(bottom: 16),
            child: SoftCard(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(header: true, child: Text(g.label, style: t.titleMedium)),
                  ClosingList(
                    children: [
                      for (final p in mine)
                        PickRow(p, key: ValueKey('pick-${p.course.id}'), busy: _busy, run: _whileBusy),
                    ],
                  ),
                ],
              ),
            ),
          ),
    ];
  }

  Future<void> _runRules() async {
    setState(() => _busy = true);
    try {
      final n = await ref.mutate((s) => s.book.refreshRuleSuggestions(today: today(), now: _now()));
      if (!mounted) return;
      notify(context, n == 0 ? 'Nothing new right now.' : 'Added $n suggestion(s).');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _runAi() async {
    setState(() => _busy = true);
    try {
      final setup = await ref.read(helpAiProvider.future);
      final asker = await ref.read(helpAskerProvider)(setup);
      final r = await ref.mutate(
        (s) => s.book.runDailyAiReview(
          (system, prompt) => asker.ask(system, [(user: true, text: prompt)]),
          today: today(),
          now: _now(),
          force: true,
        ),
      );
      if (!mounted) return;
      notify(context, r.added == 0 ? 'No new AI suggestions.' : 'Added ${r.added} AI suggestion(s).');
    } catch (e) {
      if (mounted) notify(context, describeError(e), status: KitStatus.warning);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _approve(SuggestionRow s) => _whileBusy(() => acceptSuggestion(context, ref, s));

  Future<void> _reject(SuggestionRow s) => _whileBusy(() => declineSuggestion(context, ref, s));

  Future<void> _whileBusy(Future<void> Function() work) async {
    setState(() => _busy = true);
    try {
      await work();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

/// What was put away with "Not for me", each with a way back.
class _PutAwayCard extends ConsumerWidget {
  const _PutAwayCard({required this.onUndone});

  /// Lets the course take its place among the picks again.
  final VoidCallback onUndone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final away = ref.watch(putAwayProvider).value ?? const [];
    if (away.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: SoftCard(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: ExpansionTile(
          key: const Key('put-away'),
          shape: const Border(),
          collapsedShape: const Border(),
          title: Text('Not for me (${away.length})'),
          subtitle: const Text('Undo to let one be suggested again.'),
          children: [
            for (final x in away)
              ListTile(
                key: ValueKey('away-${x.id}'),
                title: Text(x.title),
                trailing: TextButton(
                  key: ValueKey('undo-${x.id}'),
                  onPressed: () {
                    onUndone();
                    ref.mutate((s) => s.book.bringBack(x.id, now: _now()));
                  },
                  child: Text('Undo', semanticsLabel: 'Undo ${x.title}'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
