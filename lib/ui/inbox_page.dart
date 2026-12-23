/// The For you page (the suggestion inbox) and other Brahma apps' daily
/// "Today" summaries.
library;

import 'package:brahma_core/brahma_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/providers.dart';
import '../db/database.dart';
import '../domain/built_in.dart';
import '../domain/inbox.dart';
import '../domain/vault.dart';
import 'common.dart';
import 'dialogs.dart';
import 'topic_page.dart';
import 'work_log_page.dart';
import 'zen.dart';

String _now() => DateTime.now().toUtc().toIso8601String();

final pendingSuggestionsProvider = FutureProvider<List<SuggestionRow>>((ref) {
  ref.watch(revisionProvider);
  return ref.watch(sessionProvider).book.pendingSuggestions();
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
  if (context.mounted) notify(context, 'Not suggested again.');
}

/// Unified suggestion inbox page: rules-based (works with AI off) + optional
/// daily AI review. Each item keeps its source link and date, and waits for a tap.
class InboxPage extends ConsumerStatefulWidget {
  const InboxPage({super.key});

  @override
  ConsumerState<InboxPage> createState() => _InboxPageState();
}

class _InboxPageState extends ConsumerState<InboxPage> {
  var _busy = false;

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
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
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
                      const EmptyState(
                        icon: Icons.inbox_outlined,
                        title: 'Nothing waiting',
                        message:
                            'Vidya looks once a day, offline, at your pathway, quizzes and notes. '
                            'Nothing is added until you tap.',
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
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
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
