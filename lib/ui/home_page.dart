import 'package:brahma_core/brahma_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/providers.dart';
import '../domain/built_in.dart';
import '../domain/continue_learning.dart';
import '../domain/daily.dart';
import '../domain/stats.dart';
import '../domain/next_up.dart';
import '../domain/time_fit.dart';
import 'charts.dart';
import 'course_page.dart';
import 'daily_pages.dart';
import 'dialogs.dart';
import 'focus_page.dart';
import 'inbox_page.dart';
import 'learn_page.dart';
import 'offered_plans.dart';
import 'ready_by_card.dart';
import 'review_page.dart';
import 'soft.dart';
import 'suggested.dart';
import 'topic_page.dart';
import 'zen.dart';

String _greeting() {
  final h = DateTime.now().hour;
  return switch (h) {
    >= 5 && < 12 => 'Good morning',
    >= 12 && < 18 => 'Good afternoon',
    _ => 'Good evening',
  };
}

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => PageScaffold(
    title: 'Vidya',
    banner: 'page.home',
    actions: [
      HintIconButton(
        'action.focus',
        icon: Icons.self_improvement,
        label: 'Focus',
        onPressed: () => openFocus(context),
      ),
      HintIconButton(
        'nav.home',
        icon: Icons.timer_outlined,
        label: 'Log study time',
        onPressed: () => logSessionDialog(context, ref),
      ),
    ],
    body: AsyncView(
      ref.watch(statsProvider),
      onRetry: () => ref.invalidate(statsProvider),
      builder: (s) => _Body(s),
    ),
  );
}

/// Between the tiles.
const _gap = 16.0;

class _Body extends ConsumerWidget {
  const _Body(this.s);
  final Stats s;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final streaks = ref.watch(showStreaksProvider).value ?? false;
    final read = ref.watch(itemsProvider);
    // Without the materials, the courses and Today still show.
    final items = read.value ?? (read.hasError ? const [] : null);
    final enrolled = items == null ? null : continueLearning(s, items);
    return ListView(
      padding: EdgeInsets.fromLTRB(16, 8, 16, 96 + MediaQuery.paddingOf(context).bottom),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1040),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                BlurFadeIn(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(4, 8, 4, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_greeting(), style: t.headlineMedium),
                        const SizedBox(height: 4),
                        Text(
                          streaks && s.streak > 0
                              ? 'Unhurried, and unbroken for ${s.streak} ${s.streak == 1 ? 'day' : 'days'}.'
                              : enrolled != null && enrolled.any((e) => e.started)
                              ? 'Pick up where you left off.'
                              : 'One small step is enough to begin.',
                          style: t.bodyLarge?.copyWith(color: muted(context)),
                        ),
                      ],
                    ),
                  ),
                ),
                const OfferedPlans(),
                if (enrolled != null) _Tiles(s, enrolled),
                const BlurFadeIn(index: 4, child: SuggestedCard()),
                const BlurFadeIn(index: 5, child: AcrossBrahmaTodayCard()),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// How many enrolled courses Home shows: one large, the rest small. All of
/// them are on All courses.
const homeCourses = 3;

/// The course to go on with beside Today, then the other courses. Side by
/// side when there is room, one under the other on a phone.
class _Tiles extends StatelessWidget {
  const _Tiles(this.s, this.all);
  final Stats s;
  final List<Enrolled> all;

  @override
  Widget build(BuildContext context) {
    final lead = BlurFadeIn(
      key: const Key('home-continue'),
      index: 1,
      child: all.isEmpty ? _NoCourse(s) : _LeadCourse(all.first),
    );
    final today = BlurFadeIn(index: 2, child: _Today(s));
    final rest = [
      for (final e in all.skip(1).take(homeCourses - 1)) _CourseTile(e),
      if (all.isNotEmpty) _AllCourses(more: all.length - homeCourses),
    ];
    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth >= 720;
        return Padding(
          padding: const EdgeInsets.only(bottom: _gap),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: _gap,
            children: [
              if (wide)
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: _gap,
                    children: [
                      Expanded(flex: 2, child: lead),
                      Expanded(child: today),
                    ],
                  ),
                )
              else ...[
                lead,
                today,
              ],
              if (rest.isNotEmpty)
                BlurFadeIn(
                  index: 3,
                  // Three across need more room than two, or titles are cut.
                  child: box.maxWidth >= 900
                      ? IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: _gap,
                            children: [for (final c in rest) Expanded(child: c)],
                          ),
                        )
                      : Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: _gap, children: rest),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// What to show and open for one enrolled course.
extension on Enrolled {
  String? get nextTitle => next?.item?.title ?? next?.topic.title;
  String get percent => '${(progress * 100).round()}%';

  /// Straight to the next topic, or the course when none is waiting.
  void go(BuildContext context) => next == null ? open(context) : openTopic(context, next!.topic.id);

  void open(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => program != null ? ProgramPage(program!.id) : CoursePage(course!.id)),
  );
}

/// The course studied last, large, with the page's one filled button.
class _LeadCourse extends StatelessWidget {
  const _LeadCourse(this.e);
  final Enrolled e;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final quiet = t.bodyMedium?.copyWith(color: muted(context));
    final item = e.next?.item;
    final facts = [
      if (e.topics > 0) '${e.topicsDone} of ${e.topics} ${e.topics == 1 ? 'topic' : 'topics'}',
      if (item != null && resumeText(item).isNotEmpty) resumeText(item),
    ].join(' · ');
    return SoftCard(
      key: Key('enrolled-${e.id}'),
      lit: true,
      padding: const EdgeInsets.all(24),
      onTap: () => e.open(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e.started ? 'Continue learning' : 'Start learning', style: quiet),
                    const SizedBox(height: 4),
                    Text(e.title, style: t.headlineSmall, maxLines: 3, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 6),
                    if (e.nextTitle case final n?)
                      Text('Next: $n', style: t.bodyMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                    if (facts.isNotEmpty) Text(facts, style: quiet),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              Ring(
                value: e.progress,
                size: 96,
                stroke: 9,
                child: Text(e.percent, style: t.titleLarge?.merge(tabular)),
              ),
            ],
          ),
          const SizedBox(height: 20),
          FilledButton(
            key: Key('continue-${e.id}'),
            onPressed: () => e.go(context),
            child: Text(e.started ? 'Continue' : 'Start'),
          ),
        ],
      ),
    );
  }
}

/// Another enrolled course: the tile opens it, the arrow goes straight on.
class _CourseTile extends StatelessWidget {
  const _CourseTile(this.e);
  final Enrolled e;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return SoftCard(
      key: Key('enrolled-${e.id}'),
      padding: const EdgeInsets.fromLTRB(20, 18, 8, 18),
      onTap: () => e.open(context),
      child: Row(
        children: [
          Ring(
            value: e.progress,
            size: 52,
            stroke: 5,
            child: Text(e.percent, style: t.labelSmall?.merge(tabular)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(e.title, style: t.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                if (e.nextTitle case final n?)
                  Text(
                    'Next: $n',
                    style: t.bodySmall?.copyWith(color: muted(context)),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          IconButton(
            key: Key('continue-${e.id}'),
            tooltip: e.started ? 'Continue' : 'Start',
            icon: Icon(Icons.arrow_forward, size: 20, color: Theme.of(context).colorScheme.primary),
            onPressed: () => e.go(context),
          ),
        ],
      ),
    );
  }
}

/// The way to every course. [more]: enrolled ones Home has no room for.
class _AllCourses extends StatelessWidget {
  const _AllCourses({required this.more});
  final int more;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return SoftCard(
      key: const Key('home-all-enrolled'),
      onTap: () => openCourses(context, library: more <= 0),
      child: Row(
        children: [
          const SoftIcon(Icons.menu_book_outlined),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('All courses', style: t.titleMedium),
                Text(
                  more > 0 ? '$more more of yours' : '${builtInCourses.length} to choose from',
                  style: t.bodySmall?.copyWith(color: muted(context)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Nothing to go on with yet: one line and the way to the courses.
class _NoCourse extends StatelessWidget {
  const _NoCourse(this.s);
  final Stats s;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final never = s.programs.isEmpty && s.courses.isEmpty;
    return SoftCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(never ? 'Start learning' : 'Nothing in progress', style: t.headlineSmall),
          const SizedBox(height: 6),
          Text(
            never
                ? 'You are not enrolled in a course yet.'
                : 'Nothing in progress. Pick your next course whenever you like.',
            style: t.bodyMedium?.copyWith(color: muted(context)),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            key: const Key('home-browse'),
            icon: const Icon(Icons.menu_book_outlined),
            label: Text('Browse ${builtInCourses.length} courses'),
            onPressed: () => openCourses(context, library: true),
          ),
        ],
      ),
    );
  }
}

/// What waits today. The check-in is always there.
class _Today extends ConsumerWidget {
  const _Today(this.s);
  final Stats s;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final due = s.dueCards.length;
    final late = s.overdue;
    final noted = learnedOn(s.notes, s.today).isNotEmpty;
    final dated = ref.watch(readyByProvider).value;
    final waiting = dated == null ? const <ReadyBy>[] : awaitingOutcome(dated.goals, dated.outcomes, s.today);
    return SoftCard(
      key: const Key('home-today'),
      padding: const EdgeInsets.fromLTRB(8, 20, 8, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
            child: Text('Today', style: Theme.of(context).textTheme.titleMedium),
          ),
          if (due > 0)
            _TodayRow(
              key: const Key('today-reviews'),
              icon: Icons.style_outlined,
              title: due == 1 ? '1 review due' : '$due reviews due',
              note: 'A quick look keeps it fresh',
              onTap: () => startReview(context),
            ),
          if (late.isNotEmpty)
            _TodayRow(
              key: const Key('today-past-due'),
              icon: Icons.schedule,
              color: StatusColors.warning,
              title: late.length == 1 ? '1 course past due' : '${late.length} courses past due',
              note: 'Carry on, or move the date',
              onTap: () =>
                  Navigator.of(context)
                      .push(MaterialPageRoute(builder: (_) => const Backdrop(child: PastDuePage()))),
            ),
          for (final g in waiting)
            _TodayRow(
              key: Key('today-outcome-${g.id}'),
              icon: Icons.flag_outlined,
              title: 'How did ${g.title} go?',
              note: 'Tell Vidya the result',
              onTap: () => outcomeDialog(context, ref, g),
            ),
          _TodayRow(
            key: const Key('today-check-in'),
            icon: noted ? Icons.check : Icons.lightbulb_outline,
            title: noted ? 'Noted today' : 'Note what you learned',
            note: noted ? 'Add more whenever you like' : 'One line is enough',
            onTap: () => openCheckIn(context),
          ),
        ],
      ),
    );
  }
}

class _TodayRow extends StatelessWidget {
  const _TodayRow({
    super.key,
    required this.icon,
    required this.title,
    required this.note,
    required this.onTap,
    this.color,
  });
  final IconData icon;
  final String title;
  final String note;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            SoftIcon(icon, color: color),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: t.titleSmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                  Text(note, style: t.bodySmall?.copyWith(color: muted(context))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
