/// Unified suggestion inbox UI (Part C) plus compact Home cards for pending
/// suggestions and other Brahma apps' daily "Today" summaries.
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

/// Compact Home card opening the unified approval inbox.
class InboxHomeCard extends ConsumerWidget {
  const InboxHomeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Keep Vidya's bridge summary in sync with Home state.
    ref.watch(publishTodayProvider);
    final pending = ref.watch(pendingSuggestionsProvider).value ?? const <SuggestionRow>[];
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: SectionCard(
        title: 'Suggestion inbox',
        trailing: Text(
          pending.isEmpty ? 'Clear' : '${pending.length} waiting',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: muted(context)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                pending.isEmpty
                    ? 'Nothing waiting. Run a rules check or optional daily AI review.'
                    : 'Review suggestions and approve or reject each one. Nothing applies itself.',
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonal(
              key: const Key('open-inbox'),
              onPressed: () =>
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const InboxPage())),
              child: const Text('Open'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Unified suggestion inbox page: rules-based (works with AI off) + optional
/// daily AI review, with Approve / Reject and source link/date on every item.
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
      title: 'Suggestion inbox',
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
                          label: const Text('Check rules'),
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
                          'AI review is optional and off. Connect a provider in Ask AI to enable it; rules work offline.',
                          style: t.bodySmall?.copyWith(color: muted(context)),
                        ),
                      ),
                    const SizedBox(height: 16),
                    if (items.isEmpty)
                      const EmptyState(
                        icon: Icons.inbox_outlined,
                        title: 'Inbox is clear',
                        message:
                            'Run Check rules (works offline) or Daily AI review to gather suggestions. '
                            'Nothing applies itself until you approve it.',
                      )
                    else
                      for (final s in items)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: SectionCard(
                            key: Key('suggestion-${s.id}'),
                            title: s.title,
                            trailing: Chip(
                              label: Text(s.origin == 'ai' ? 'AI' : 'Rules'),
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
                                      label: const Text('Approve'),
                                      onPressed: _busy ? null : () => _approve(s),
                                    ),
                                    TextButton.icon(
                                      key: Key('reject-${s.id}'),
                                      icon: const Icon(Icons.close),
                                      label: const Text('Reject'),
                                      onPressed: _busy ? null : () => _reject(s),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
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
      notify(context, n == 0 ? 'No new suggestions from rules.' : 'Added $n suggestion(s).');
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

  Future<void> _approve(SuggestionRow s) async {
    setState(() => _busy = true);
    try {
      await ref.mutate((x) => x.book.approveSuggestion(s.id, today: today(), now: _now()));
      if (!mounted) return;
      if (s.kind == 'course' && s.actionPayload.isNotEmpty) {
        final builtIn = builtInCourses.where((b) => b.title == s.actionPayload).firstOrNull;
        if (builtIn != null) {
          await addBuiltInCourse(context, ref, builtIn);
          return;
        }
      }
      notify(context, 'Approved: ${s.title}', status: KitStatus.good);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reject(SuggestionRow s) async {
    setState(() => _busy = true);
    try {
      await ref.mutate((x) => x.book.rejectSuggestion(s.id, now: _now()));
      if (!mounted) return;
      notify(context, 'Rejected: ${s.title}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
