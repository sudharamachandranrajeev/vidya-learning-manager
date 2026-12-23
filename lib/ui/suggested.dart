/// Home's one list of suggestions: what the rules or the optional AI review
/// found, and ideas from the Sachiva work log. Each says why it is there.
/// Nothing is added until the learner taps.
library;

import 'package:brahma_core/brahma_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/providers.dart';
import '../db/database.dart';
import '../domain/continue_learning.dart';
import '../domain/for_you.dart';
import '../domain/work_log.dart';
import 'common.dart';
import 'inbox_page.dart';
import 'pathway_page.dart';
import 'soft.dart';
import 'work_log_page.dart';
import 'zen.dart';

/// How many Home shows; the rest are on For you.
const homeSuggestions = 5;

class SuggestedCard extends ConsumerWidget {
  const SuggestedCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Keep Vidya's bridge summary in sync with Home state.
    ref.watch(publishTodayProvider);
    final found = ref.watch(pendingSuggestionsProvider);
    final fromWork = ref.watch(workSuggestionsProvider);
    final pending = found.value ?? const <SuggestionRow>[];
    final work = fromWork.value ?? const <WorkSuggestion>[];
    final forYou = ref.watch(forYouProvider);
    // "Nothing yet" only once all have been looked at.
    final looking =
        (found.isLoading && !found.hasValue) ||
        (fromWork.isLoading && !fromWork.hasValue) ||
        (forYou.isLoading && !forYou.hasValue);
    final picked = takeInTurn<Object>([pending, work, forYou.value ?? const <Pick>[]], homeSuggestions);
    // One kind after the other, so putting one away never moves a row up past
    // another.
    final shown = [
      ...picked.whereType<SuggestionRow>(),
      ...picked.whereType<WorkSuggestion>(),
      ...picked.whereType<Pick>(),
    ];
    final hasPath = ref.watch(chosenPathProvider).value != null;
    return SoftCard(
      key: const Key('home-suggested'),
      padding: const EdgeInsets.fromLTRB(20, 12, 12, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text('Suggested for you', style: Theme.of(context).textTheme.titleMedium)),
              TextButton(
                key: const Key('open-for-you'),
                onPressed: () => openForYou(context),
                child: const Text('See all'),
              ),
            ],
          ),
          if (shown.isEmpty && looking)
            Text('Looking…', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: muted(context)))
          else if (shown.isEmpty)
            Text(
              'Nothing new right now. Suggestions come from your courses, quizzes and notes.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: muted(context)),
            ),
          // Always here, so the last row can leave before the words above.
          ClosingList(
            children: [
              for (final x in shown)
                switch (x) {
                  final SuggestionRow s => SuggestedRow(
                    key: Key('suggested-${s.id}'),
                    id: s.id,
                    icon: suggestionIcon(s),
                    title: s.title,
                    why: [
                      if (s.detail.isNotEmpty) s.detail,
                      if (s.origin == 'ai') 'Suggested by AI.',
                    ].join(' '),
                    // A wording change is judged beside the old text, on For you.
                    label: s.beforeText.isEmpty && s.afterText.isEmpty ? suggestionAction(s) : 'Review',
                    onAdd: () => s.beforeText.isEmpty && s.afterText.isEmpty
                        ? acceptSuggestion(context, ref, s)
                        : openForYou(context),
                    onNo: () => declineSuggestion(context, ref, s),
                  ),
                  final WorkSuggestion w => SuggestedRow(
                    key: Key('suggested-${w.id}'),
                    id: w.id,
                    icon: w.kind == SuggestionKind.gap ? Icons.travel_explore : Icons.trending_up,
                    title: w.title,
                    why: '${w.why} From your work log.',
                    label: 'Add',
                    onAdd: () => addSuggestionDialog(context, ref, w),
                    onNo: () => neverWorkSuggestion(context, ref, w),
                  ),
                  final Pick p => PickRow(p, key: Key('suggested-${p.course.id}')),
                  _ => const SizedBox.shrink(key: Key('suggested-none')),
                },
            ],
          ),
          if (!hasPath && !looking)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                icon: const Icon(Icons.route_outlined),
                label: const Text('Choose a pathway'),
                onPressed: () => openPathway(context),
              ),
            ),
        ],
      ),
    );
  }
}

/// A course pick: why it is there, where it is, and its two answers.
class PickRow extends ConsumerWidget {
  const PickRow(this.p, {super.key, this.busy = false, this.run});
  final Pick p;
  final bool busy;

  /// Wraps the work, for a page that shows it is busy.
  final Future<void> Function(Future<void> Function() work)? run;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Future<void> go(Future<void> Function() work) => run == null ? work() : run!(work);
    final onWeb = p.course.builtIn == null;
    return SuggestedRow(
      id: p.course.id,
      icon: onWeb ? Icons.public : Icons.menu_book_outlined,
      title: p.course.title,
      why: '${p.because}${onWeb ? ' ${p.course.source}.' : ''}',
      label: onWeb ? 'Open' : 'Add',
      onAdd: busy ? null : () => go(() => acceptPick(context, ref, p)),
      onNo: busy ? null : () => go(() => declinePick(context, ref, p)),
    );
  }
}

class SuggestedRow extends StatelessWidget {
  const SuggestedRow({
    super.key,
    required this.id,
    required this.icon,
    required this.title,
    required this.why,
    required this.label,
    required this.onAdd,
    required this.onNo,
  });
  final String id;
  final IconData icon;
  final String title;
  final String why;
  final String label;
  final VoidCallback? onAdd;
  final VoidCallback? onNo;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final add = FilledButton.tonal(
      key: Key('suggested-add-$id'),
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        minimumSize: const Size(0, 36),
        textStyle: t.labelLarge,
      ),
      onPressed: onAdd,
      child: Text(label, semanticsLabel: '$label: $title'),
    );
    // Beside the text there is room only for a short label; a longer one, or
    // large text, puts the button under it.
    final under = label.length > 7 || MediaQuery.textScalerOf(context).scale(10) > 13;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: under ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          SoftIcon(icon),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: t.titleSmall),
                if (why.isNotEmpty) Text(why, style: t.bodySmall?.copyWith(color: muted(context))),
                if (under) add,
              ],
            ),
          ),
          if (!under) ...[const SizedBox(width: 8), add],
          IconButton(
            key: Key('suggested-no-$id'),
            tooltip: 'Not for me',
            icon: Icon(Icons.close, size: 20, color: muted(context), semanticLabel: title),
            onPressed: onNo,
          ),
        ],
      ),
    );
  }
}

/// When the free catalogues were last looked through, and "Refresh now".
class WebRefreshLine extends ConsumerWidget {
  const WebRefreshLine({super.key, this.onRefreshed});
  final VoidCallback? onRefreshed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Nowhere to look from, as in the suite app: say nothing about it.
    if (!ref.watch(webRefreshAllowedProvider)) return const SizedBox.shrink();
    final v = ref.watch(webCoursesProvider).value;
    final running = ref.watch(webRefreshProvider).running;
    final on = v?.on ?? true, last = v?.last ?? '';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                running
                    ? 'Looking for new courses…'
                    : !on
                    ? 'The weekly look for new courses is off'
                    : last.isEmpty
                    ? 'Not looked for new courses yet'
                    : 'New courses last looked for ${niceDate(last)}',
              ),
              Text(
                on ? 'From Microsoft Learn, MIT Learn and Open Library' : 'Turn it on in Settings',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: muted(context)),
              ),
            ],
          ),
          TextButton(
            key: const Key('web-refresh-now'),
            onPressed: running || !on
                ? null
                : () async {
                    final r = await ref.read(webRefreshProvider.notifier).run();
                    onRefreshed?.call();
                    if (r == null || r.stopped || !context.mounted) return;
                    notify(
                      context,
                      r.failed.isEmpty
                          ? 'Looked in all three. ${r.found} courses and books to choose from.'
                          : 'No answer from ${r.failed.join(' and ')}. What it found before is kept.',
                    );
                  },
            child: const Text('Refresh now'),
          ),
        ],
      ),
    );
  }
}
