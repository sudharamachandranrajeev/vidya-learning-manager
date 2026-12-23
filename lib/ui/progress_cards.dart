/// The cards at the top of Progress that say where the learner stands:
/// level, today's quests, this week's time, interview readiness and the
/// newest achievements.
library;

import 'package:brahma_core/brahma_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/providers.dart';
import '../db/database.dart';
import '../domain/achievements.dart';
import '../domain/next_up.dart';
import '../domain/stats.dart';
import 'charts.dart';
import 'common.dart';
import 'daily_pages.dart';
import 'dialogs.dart';
import 'focus_page.dart';
import 'notes_page.dart';
import 'review_page.dart';
import 'zen.dart';

class LevelCard extends StatelessWidget {
  const LevelCard(this.s, {super.key, required this.streaks});
  final Stats s;
  final bool streaks;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    // Each number rolls to its new value when it changes (still under
    // reduced motion).
    final stats = <(IconData, num, int, String)>[
      if (streaks) (Icons.local_fire_department_outlined, s.streak, 0, 'day streak'),
      (Icons.hourglass_bottom, s.hours, s.hours < 10 ? 1 : 0, 'hours'),
      (Icons.check_circle_outline, s.topicsDone, 0, 'topics'),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Wrap(
          spacing: 28,
          runSpacing: 20,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Semantics(
              label: 'Level ${s.level}, ${(s.levelProgress * 100).round()} percent to the next',
              child: Ring(
                value: s.levelProgress,
                size: 132,
                stroke: 11,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${s.level}', style: t.displaySmall?.copyWith(fontSize: 38, height: 1)),
                    Text('level', style: t.labelMedium?.copyWith(color: muted(context))),
                  ],
                ),
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 220, maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.rank, style: t.headlineSmall),
                  const SizedBox(height: 2),
                  Text(
                    '${s.xp - s.levelStart} of ${s.levelEnd - s.levelStart} to level ${s.level + 1}',
                    style: t.bodyMedium?.copyWith(color: muted(context)),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      for (final (icon, value, digits, label) in stats)
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(icon, size: 18, color: muted(context)),
                              const SizedBox(height: 4),
                              RollingNumber(value, fractionDigits: digits, style: t.titleLarge),
                              Text(label, style: t.bodySmall?.copyWith(color: muted(context))),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class QuestsCard extends ConsumerWidget {
  const QuestsCard(this.s, {super.key});
  final Stats s;

  @override
  Widget build(BuildContext context, WidgetRef ref) => SectionCard(
    title: 'Today’s quests',
    trailing: Text(
      '${s.quests.where((q) => q.done).length} of ${s.quests.length}',
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: muted(context)),
    ),
    child: Column(
      children: [
        for (final q in s.quests)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              q.done ? Icons.check_circle : Icons.radio_button_unchecked,
              color: q.done ? Theme.of(context).colorScheme.primary : muted(context),
            ),
            title: Text(
              q.title,
              style: q.done ? const TextStyle(decoration: TextDecoration.lineThrough) : null,
            ),
            subtitle: q.done || q.detail == null ? null : Text(q.detail!),
            trailing: Text('+${q.xp} xp', style: TextStyle(color: q.done ? null : clay)),
            onTap: q.done
                ? null
                : switch (q.id) {
                    'study' => () => openFocus(context),
                    'review' => () => startReview(context),
                    'note' => () => noteEditor(context, ref),
                    'retry' => () => openWeekReview(context),
                    _ => null,
                  },
          ),
      ],
    ),
  );
}

/// The skill category and deck a plan from Udyoga (the career app) uses.
const interviewCategory = 'Interview', interviewDeck = 'Interview stories';

/// How ready the learner is to interview: each competency's level against
/// its target, and their own stories to rehearse on a spaced schedule.
class InterviewReadinessCard extends StatelessWidget {
  const InterviewReadinessCard(this.s, {super.key});
  final Stats s;

  @override
  Widget build(BuildContext context) {
    final skills = s.skills.where((k) => k.category == interviewCategory).toList()
      ..sort((a, b) => (a.level / a.target).compareTo(b.level / b.target));
    final stories = s.cards.where((c) => c.deck == interviewDeck).length;
    final due = s.dueCards.where((c) => c.deck == interviewDeck).length;
    final t = Theme.of(context).textTheme;
    return SectionCard(
      title: 'Interview readiness',
      trailing: due == 0
          ? null
          : FilledButton.tonalIcon(
              icon: const Icon(Icons.record_voice_over_outlined),
              label: Text('Rehearse $due'),
              onPressed: () => startReview(context, deck: interviewDeck),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            stories == 0
                ? 'Rate yourself on each competency on the Skills page as your stories get stronger.'
                : '$stories of your own stories to rehearse; say each one aloud in about two minutes. Rate '
                      'yourself on the Skills page as they get stronger.',
            style: t.bodyMedium?.copyWith(color: muted(context)),
          ),
          const SizedBox(height: 8),
          for (final k in skills.take(6))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(flex: 3, child: Text(k.name, maxLines: 1, overflow: TextOverflow.ellipsis)),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: LinearProgressIndicator(
                      value: k.target == 0 ? 0 : (k.level / k.target).clamp(0, 1),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('${k.level}/${k.target}', style: t.labelMedium),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// The last seven days, and the weekly time target when one is set.
class ThisWeekCard extends ConsumerWidget {
  const ThisWeekCard(this.s, {super.key});
  final Stats s;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final target = ref.watch(weekTargetProvider).value ?? 0;
    final sinceMonday = minutesThisWeek(s.sessions, s.today);
    final week = s.lastWeek;
    const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final labels = [
      for (var i = 6; i >= 0; i--) days[DateTime.parse('${addDays(s.today, -i)}T00:00:00').weekday - 1],
    ];
    return SectionCard(
      title: 'This week',
      trailing: Text(
        minutesText(week.fold(0, (a, b) => a + b)),
        style: t.bodyMedium?.copyWith(color: muted(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BarChart(values: week, labels: labels, unit: ' min', height: 90),
          const SizedBox(height: 12),
          if (target > 0) ...[
            LinearProgressIndicator(value: (sinceMonday / target).clamp(0, 1).toDouble()),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    weekTargetText(sinceMonday, target),
                    style: t.bodyMedium?.copyWith(color: muted(context)),
                  ),
                ),
                IconButton(
                  tooltip: 'Change weekly target',
                  icon: const Icon(Icons.tune),
                  onPressed: () => weekTargetDialog(context, ref, target),
                ),
              ],
            ),
          ] else
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                icon: const Icon(Icons.flag_outlined),
                label: const Text('Set a weekly time target'),
                onPressed: () => weekTargetDialog(context, ref, 0),
              ),
            ),
        ],
      ),
    );
  }
}

/// The three newest achievements; nothing until one is earned.
class RecentlyEarnedCard extends ConsumerWidget {
  const RecentlyEarnedCard(this.s, {super.key});
  final Stats s;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unlocks = [...(ref.watch(unlocksProvider).value ?? const <Unlock>[])]
      ..sort((a, b) => b.day.compareTo(a.day));
    if (unlocks.isEmpty) return const SizedBox.shrink();
    final byKey = {for (final a in achievements) a.key: a};
    return SectionCard(
      title: 'Recently earned',
      child: Column(
        children: [
          for (final u in unlocks.take(3))
            if (byKey[u.id] case final a?)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(a.icon, color: clay),
                title: Text(a.title),
                subtitle: Text('${a.description} · ${relativeDay(u.day, s.today)}'),
              ),
        ],
      ),
    );
  }
}
