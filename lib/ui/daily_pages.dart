import 'package:brahma_core/brahma_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/providers.dart';
import '../domain/daily.dart';
import '../domain/stats.dart' show weakQuizPercent;
import 'common.dart';
import 'topic_page.dart';
import 'zen.dart';

/// Home's daily check-in: one line per thing learned today, saved as notes
/// tagged "learned". Shows today's lines and opens the weekly review.
class CheckInCard extends ConsumerStatefulWidget {
  const CheckInCard({super.key});

  @override
  ConsumerState<CheckInCard> createState() => _CheckInCardState();
}

class _CheckInCardState extends ConsumerState<CheckInCard> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final lines = learnedLines(_text.text);
    if (lines.isEmpty) return;
    final day = ref.read(todayProvider);
    await ref.mutate((s) => s.book.addLearned(lines, today: day));
    _text.clear();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(statsProvider).value;
    if (s == null) return const SizedBox.shrink();
    final t = Theme.of(context).textTheme;
    final today = learnedOn(s.notes, s.today);
    final week = WeekReview(s);
    return SectionCard(
      title: 'What did you learn today?',
      trailing: Text('${week.learnedCount} this week', style: t.bodyMedium?.copyWith(color: muted(context))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final n in today)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.lightbulb_outline, size: 18, color: clay),
                  const SizedBox(width: 8),
                  Expanded(child: Text(n.title, style: t.bodyMedium)),
                ],
              ),
            ),
          TextField(
            key: const ValueKey('check-in-field'),
            controller: _text,
            minLines: 1,
            maxLines: 5,
            decoration: const InputDecoration(
              hintText: 'One thing per line, for example: what a pre-mortem is',
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                key: const ValueKey('check-in-save'),
                icon: const Icon(Icons.add),
                label: const Text('Save'),
                onPressed: _save,
              ),
              TextButton.icon(
                icon: const Icon(Icons.calendar_view_week_outlined),
                label: const Text('Weekly review'),
                onPressed: () => openWeekReview(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

Future<void> openWeekReview(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WeekReviewPage()));

/// This week, Monday to today: what was learned, time, topics finished, and
/// quizzes to revisit. Copies as Markdown to keep anywhere.
class WeekReviewPage extends ConsumerWidget {
  const WeekReviewPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => PageScaffold(
    title: 'Weekly review',
    actions: [
      Consumer(
        builder: (context, ref, _) => IconButton(
          tooltip: 'Copy as text',
          icon: const Icon(Icons.copy_all_outlined),
          onPressed: () async {
            final s = await ref.read(statsProvider.future);
            await Clipboard.setData(ClipboardData(text: WeekReview(s).markdown()));
            if (context.mounted) notify(context, 'Copied. Paste it into any notes app.');
          },
        ),
      ),
    ],
    body: AsyncView(
      ref.watch(statsProvider),
      onRetry: () => ref.invalidate(statsProvider),
      builder: (s) {
        final w = WeekReview(s);
        final t = Theme.of(context).textTheme;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Week of ${w.from}', style: t.titleMedium),
            const SizedBox(height: 4),
            Text(
              '${w.learnedCount} things learned · ${minutesText(w.minutes)} studied · '
              '${w.topicsDone.length} topics finished',
              style: t.bodyMedium?.copyWith(color: muted(context)),
            ),
            const SizedBox(height: 16),
            SectionCard(
              title: 'What you learned',
              child: w.learned.isEmpty
                  ? Text(
                      'Nothing noted yet this week. Use the check-in on Home.',
                      style: t.bodyMedium?.copyWith(color: muted(context)),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final MapEntry(:key, :value) in w.learned.entries) ...[
                          Padding(
                            padding: const EdgeInsets.only(top: 8, bottom: 4),
                            child: Text(_capitalised(relativeDay(key, w.today)), style: t.titleSmall),
                          ),
                          for (final n in value) Text('• ${n.title}', style: t.bodyMedium),
                        ],
                      ],
                    ),
            ),
            if (w.topicsDone.isNotEmpty)
              SectionCard(
                title: 'Topics finished',
                child: Column(
                  children: [
                    for (final topic in w.topicsDone)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.check_circle_outline),
                        title: Text(topic.title),
                        onTap: () => openTopic(context, topic.id),
                      ),
                  ],
                ),
              ),
            SectionCard(
              title: 'To revisit',
              child: w.weak.isEmpty
                  ? Text(
                      'No quiz under $weakQuizPercent%. Well done.',
                      style: t.bodyMedium?.copyWith(color: muted(context)),
                    )
                  : Column(
                      children: [
                        for (final x in w.weak)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.replay),
                            title: Text(x.topic.title),
                            subtitle: Text('Best quiz score ${x.percent}%. Retake it to lock it in.'),
                            onTap: () => openTopic(context, x.topic.id),
                          ),
                      ],
                    ),
            ),
          ],
        );
      },
    ),
  );
}

String _capitalised(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
