import 'package:brahma_core/brahma_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/providers.dart';
import '../db/database.dart';
import '../domain/book.dart';
import '../domain/built_in.dart';
import '../domain/job_course.dart';
import '../domain/lesson.dart';
import '../domain/stats.dart';
import 'charts.dart';
import 'common.dart';
import 'course_page.dart';
import 'dialogs.dart';
import 'framework_page.dart';
import 'interview_pages.dart';
import 'markdown.dart';
import 'journey_page.dart';
import 'plan_import.dart';
import 'practice_page.dart';
import 'readiness_page.dart';
import 'ready_by_card.dart';
import 'resource_search.dart';
import 'zen.dart';

Future<void> openCourses(BuildContext context, {bool library = false}) => Navigator.of(context).push(
  MaterialPageRoute(
    builder: (_) => Backdrop(child: LearnPage(library: library)),
  ),
);

/// [library] opens it on the Course library tab.
class LearnPage extends ConsumerStatefulWidget {
  const LearnPage({super.key, this.library = false});
  final bool library;

  @override
  ConsumerState<LearnPage> createState() => _LearnPageState();
}

class _LearnPageState extends ConsumerState<LearnPage> {
  late var _tab = widget.library ? 1 : 0;
  final _query = TextEditingController();
  String? _category;
  String? _adding;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _add(BuiltInCourse b) async {
    if (_adding != null) return;
    setState(() => _adding = b.title);
    try {
      await addBuiltInCourse(context, ref, b);
    } finally {
      if (mounted) setState(() => _adding = null);
    }
  }

  @override
  Widget build(BuildContext context) => PageScaffold(
    title: 'All courses',
    banner: 'page.learn',
    actions: [
      HintIconButton(
        'action.importPlan',
        icon: Icons.playlist_add,
        label: 'Import a study plan',
        onPressed: () => importPlanDialog(context, ref),
      ),
      IconButton(
        tooltip: 'Start from a template',
        icon: const Icon(Icons.auto_stories_outlined),
        onPressed: () => templateDialog(context, ref),
      ),
    ],
    fab: _tab == 0
        ? FloatingActionButton.extended(
            onPressed: () => addProgramDialog(context, ref),
            icon: const Icon(Icons.add),
            label: const Text('Program'),
          )
        : null,
    body: AsyncView(
      ref.watch(statsProvider),
      onRetry: () => ref.invalidate(statsProvider),
      builder: (s) {
        final loose = s.courses
            .where((c) => c.programId == null || !s.programs.any((p) => p.id == c.programId))
            .toList();
        return ListView(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 96 + MediaQuery.paddingOf(context).bottom),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1000),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: SegmentedButton<int>(
                        key: const ValueKey('learn.tabs'),
                        showSelectedIcon: false,
                        segments: [
                          ButtonSegment(
                            value: 0,
                            icon: const Icon(Icons.school_outlined),
                            label: Text(
                              s.programs.isEmpty ? 'My learning' : 'My learning (${s.programs.length})',
                            ),
                          ),
                          ButtonSegment(
                            value: 1,
                            icon: const Icon(Icons.menu_book_outlined),
                            label: Text('Course library (${builtInCourses.length})'),
                          ),
                        ],
                        selected: {_tab},
                        onSelectionChanged: (sel) => setState(() => _tab = sel.first),
                      ),
                    ),
                    if (_tab == 0) ...[
                      if (s.programs.isEmpty && loose.isEmpty)
                        EmptyState(
                          icon: Icons.spa_outlined,
                          title: 'Begin with a program',
                          message:
                              'Pick from ${builtInCourses.length} built-in courses in the Course library, start from a template, or write your own.',
                          actions: [
                            FilledButton(
                              key: const ValueKey('learn.browseLibrary'),
                              onPressed: () => setState(() => _tab = 1),
                              child: Text('Browse ${builtInCourses.length} courses'),
                            ),
                            OutlinedButton(
                              onPressed: () => templateDialog(context, ref),
                              child: const Text('Use a template'),
                            ),
                            OutlinedButton(
                              onPressed: () => importPlanDialog(context, ref),
                              child: const Text('Import a plan'),
                            ),
                            OutlinedButton(
                              onPressed: () => addProgramDialog(context, ref),
                              child: const Text('New program'),
                            ),
                          ],
                        ),
                      const LinkCheckProgress(),
                      for (final (i, p) in s.programs.indexed)
                        BlurFadeIn(index: i, child: _ProgramCard(s, p)),
                      if (loose.isNotEmpty)
                        SectionCard(
                          title: 'Self-study',
                          trailing: IconButton(
                            tooltip: 'New course',
                            icon: const Icon(Icons.add),
                            onPressed: () => addCourseDialog(context, ref),
                          ),
                          child: Column(children: [for (final c in loose) CourseTile(s, c)]),
                        )
                      else if (s.programs.isNotEmpty)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () => addCourseDialog(context, ref),
                            icon: const Icon(Icons.add),
                            label: const Text('Course outside a program'),
                          ),
                        ),
                    ] else
                      _CourseLibrary(
                        stats: s,
                        query: _query,
                        category: _category,
                        adding: _adding,
                        onQueryChanged: () => setState(() {}),
                        onCategoryChanged: (c) => setState(() => _category = c),
                        onClear: () => setState(() {
                          _query.clear();
                          _category = null;
                        }),
                        onAdd: _add,
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _CourseLibrary extends StatelessWidget {
  const _CourseLibrary({
    required this.stats,
    required this.query,
    required this.category,
    required this.adding,
    required this.onQueryChanged,
    required this.onCategoryChanged,
    required this.onClear,
    required this.onAdd,
  });

  final Stats stats;
  final TextEditingController query;
  final String? category;
  final String? adding;
  final VoidCallback onQueryChanged;
  final ValueChanged<String?> onCategoryChanged;
  final VoidCallback onClear;
  final Future<void> Function(BuiltInCourse) onAdd;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final filtered = filterBuiltInCourses(query: query.text, category: category);
    final byTitle = {
      for (final p in stats.programs)
        if (!p.deleted) p.title.trim().toLowerCase(): p,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const ValueKey('library.search'),
          controller: query,
          onChanged: (_) => onQueryChanged(),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            hintText: 'Search ${builtInCourses.length} built-in courses…',
            border: const OutlineInputBorder(),
            suffixIcon: query.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear search',
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      query.clear();
                      onQueryChanged();
                    },
                  ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              key: const ValueKey('library.cat.all'),
              label: const Text('All'),
              selected: category == null,
              onSelected: (_) => onCategoryChanged(null),
            ),
            for (final c in builtInCategories)
              ChoiceChip(
                key: ValueKey('library.cat.$c'),
                label: Text(c),
                selected: category == c,
                onSelected: (_) => onCategoryChanged(category == c ? null : c),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (filtered.isEmpty)
          EmptyState(
            icon: Icons.search_off_outlined,
            title: 'No courses match your search.',
            message: 'Try a different word or clear the category filter.',
            actions: [OutlinedButton(onPressed: onClear, child: const Text('Clear filters'))],
          )
        else
          for (final cat in builtInCategories)
            if (filtered.where((b) => b.category == cat).toList() case final items when items.isNotEmpty)
              SectionCard(
                title: '$cat (${items.length})',
                child: Column(
                  children: [
                    for (final b in items)
                      _LibraryCourseTile(
                        course: b,
                        added: byTitle[b.title.trim().toLowerCase()],
                        stats: stats,
                        adding: adding == b.title,
                        busy: adding != null,
                        onAdd: () => onAdd(b),
                      ),
                  ],
                ),
              ),
        if (filtered.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Showing ${filtered.length} of ${builtInCourses.length} built-in courses.',
              style: t.bodySmall?.copyWith(color: muted(context)),
            ),
          ),
      ],
    );
  }
}

class _LibraryCourseTile extends StatelessWidget {
  const _LibraryCourseTile({
    required this.course,
    required this.added,
    required this.stats,
    required this.adding,
    required this.busy,
    required this.onAdd,
  });

  final BuiltInCourse course;
  final Program? added;
  final Stats stats;
  final bool adding;
  final bool busy;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final match = added;
    final pct = match == null ? null : (stats.programProgress(match) * 100).round();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2, right: 12),
            child: Icon(
              match == null ? Icons.school_outlined : Icons.check_circle,
              color: match == null ? muted(context) : Theme.of(context).colorScheme.primary,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(course.title, style: t.titleSmall),
                const SizedBox(height: 2),
                Text(
                  [
                    '${course.modules.length} ${course.modules.length == 1 ? 'module' : 'modules'}',
                    if (pct != null) '$pct% done',
                  ].join(' · '),
                  style: t.bodySmall?.copyWith(color: muted(context)),
                ),
                const SizedBox(height: 2),
                Text(course.about, style: t.bodySmall?.copyWith(color: muted(context))),
              ],
            ),
          ),
          const SizedBox(width: 12),
          if (match != null)
            FilledButton.tonal(
              key: ValueKey('library.open.${course.title}'),
              onPressed: () =>
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => ProgramPage(match.id))),
              child: const Text('Open'),
            )
          else
            FilledButton(
              key: ValueKey('library.add.${course.title}'),
              onPressed: busy ? null : onAdd,
              child: adding
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Add'),
            ),
        ],
      ),
    );
  }
}

class _ProgramCard extends StatelessWidget {
  const _ProgramCard(this.s, this.p);
  final Stats s;
  final Program p;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final courses = s.courses.where((c) => c.programId == p.id).toList();
    final progress = s.programProgress(p);
    // Sinks a touch when pressed; a soft glow follows the mouse.
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Tilt(
        child: SpotlightCard(
          padding: EdgeInsets.zero,
          radius: 24,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ProgramPage(p.id))),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Ring(
                      value: progress,
                      size: 64,
                      stroke: 7,
                      child: Text('${(progress * 100).round()}%', style: t.labelMedium?.merge(tabular)),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.title, style: t.titleMedium),
                          if (p.goal.isNotEmpty)
                            Text(
                              p.goal,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: t.bodyMedium?.copyWith(color: muted(context)),
                            ),
                          const SizedBox(height: 6),
                          Text(
                            '${courses.where((c) => c.status == 'done').length} of ${courses.length} courses'
                            '${p.target == null ? '' : ' · target ${niceDate(p.target!)}'}'
                            '${p.status == 'done'
                                ? ' · complete'
                                : p.status == 'paused'
                                ? ' · paused'
                                : ''}',
                            style: t.bodySmall?.copyWith(color: muted(context)),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A course row with its progress; opens the course.
class CourseTile extends StatelessWidget {
  const CourseTile(this.s, this.c, {super.key});
  final Stats s;
  final Course c;

  @override
  Widget build(BuildContext context) {
    final topics = s.topicsOf(c.id);
    final done = topics.where((t) => t.done != null).length;
    final icon = switch (c.status) {
      'done' => Icons.check_circle,
      'doing' => Icons.play_circle_outline,
      'dropped' => Icons.remove_circle_outline,
      _ => Icons.radio_button_unchecked,
    };
    final title = Theme.of(context).textTheme.bodyLarge;
    return Column(
      children: [
        Tilt(
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              icon,
              color: c.status == 'done' ? Theme.of(context).colorScheme.primary : muted(context),
            ),
            // The title grows into the course page's header as it opens.
            title: Align(
              alignment: Alignment.centerLeft,
              child: CourseTitleHero(
                c.id,
                child: Text(
                  c.title,
                  style: c.status == 'dropped'
                      ? title?.copyWith(decoration: TextDecoration.lineThrough)
                      : title,
                ),
              ),
            ),
            subtitle: Text(
              [
                courseKinds[c.kind] ?? c.kind,
                if (topics.isNotEmpty) '$done of ${topics.length} topics',
                if (c.hours > 0) '${c.hours} h',
                if (c.due != null && c.status != 'done') 'due ${relativeDay(c.due!, s.today)}',
              ].join(' · '),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CoursePage(c.id))),
          ),
        ),
        if (topics.isNotEmpty && c.status != 'dropped')
          Padding(
            padding: const EdgeInsets.only(left: 40, bottom: 8),
            child: LinearProgressIndicator(value: s.courseProgress(c), minHeight: 4),
          ),
      ],
    );
  }
}

class ProgramPage extends ConsumerWidget {
  const ProgramPage(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(statsProvider);
    return Backdrop(
      child: AsyncView(
        async,
        builder: (s) {
          final p = s.programs.where((x) => x.id == id).firstOrNull;
          if (p == null) return const Scaffold(body: Center(child: Text('This program was deleted.')));
          final courses = s.courses.where((c) => c.programId == id).toList();
          final t = Theme.of(context).textTheme;
          return Scaffold(
            appBar: AppBar(
              title: Text(p.title),
              actions: [
                IconButton(
                  tooltip: 'Interview training',
                  icon: const Icon(Icons.record_voice_over_outlined),
                  onPressed: () => openBeforeInterview(context, id),
                ),
                IconButton(
                  tooltip: 'Find free resources for this role',
                  icon: const Icon(Icons.travel_explore),
                  onPressed: () => openResourceSearch(
                    context,
                    query: p.title,
                    topics: [for (final c in courses) ...s.topicsOf(c.id)],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (v) async {
                    if (v == 'delete') {
                      if (!await askSure(
                            context,
                            'Delete program?',
                            'Its courses and topics are deleted too. Study time you logged is kept.',
                          ) ||
                          !context.mounted) {
                        return;
                      }
                      await ref.mutate((x) => x.book.removeProgram(id));
                      if (context.mounted) Navigator.pop(context);
                    } else {
                      await ref.mutate((x) => x.book.save(x.db.learnPrograms, p.copyWith(status: v), id));
                    }
                  },
                  itemBuilder: (_) => [
                    if (p.status != 'active')
                      const PopupMenuItem(value: 'active', child: Text('Mark active')),
                    if (p.status == 'active') const PopupMenuItem(value: 'paused', child: Text('Pause')),
                    const PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ],
            ),
            floatingActionButton: FloatingActionButton.extended(
              onPressed: () => addCourseDialog(context, ref, programId: id),
              icon: const Icon(Icons.add),
              label: const Text('Course'),
            ),
            body: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 800),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (p.goal.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Text(p.goal, style: t.bodyLarge),
                          ),
                        Meter(
                          'Overall',
                          s.programProgress(p),
                          trailing: '${(s.programProgress(p) * 100).round()}%',
                        ),
                        const SizedBox(height: 12),
                        _OverviewCard(id),
                        ReadyByCard(programId: id),
                        _ReadinessTile(id),
                        _JobCourseTile(id),
                        JourneyTile(id),
                        FrameworkTile(id),
                        PracticeGamesTile(p.title),
                        SectionCard(
                          title: 'Courses',
                          child: courses.isEmpty
                              ? const Text('No courses yet.')
                              : Column(children: [for (final c in courses) CourseTile(s, c)]),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// The program page's way into job readiness, with the summary in counts.
class _ReadinessTile extends ConsumerWidget {
  const _ReadinessTile(this.programId);
  final String programId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final v = ref.watch(readinessProvider(programId)).value;
    final day = ref.watch(todayProvider);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: const Icon(Icons.fact_check_outlined),
        title: const Text('Job readiness'),
        subtitle: Text(
          v == null || v.readiness.rows.isEmpty
              ? 'Add the job\'s criteria to see what your work covers.'
              : v.readiness.summary.text(day),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => openReadiness(context, programId),
      ),
    );
  }
}

/// A program's overview from a detailed course (format 4).
final overviewProvider = FutureProvider.family<ProgramOverview?, String>((ref, programId) {
  ref.watch(revisionProvider);
  return ref.watch(sessionProvider).book.overview(programId);
});

/// The job a course is for, the person-specification points it covers,
/// where it starts, its hours and weekly schedule, and the training that
/// follows once you have the job. Nothing when the plan sent no overview.
class _OverviewCard extends ConsumerWidget {
  const _OverviewCard(this.programId);
  final String programId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final o = ref.watch(overviewProvider(programId)).value;
    if (o == null) return const SizedBox.shrink();
    final t = Theme.of(context).textTheme;
    Widget part(String title, IconData icon, Widget body, {String key = ''}) => ExpansionTile(
      key: ValueKey('overview-$key'),
      leading: Icon(icon),
      title: Text(title),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      children: [body],
    );
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(o.job.isNotEmpty ? 'For the job: ${o.job}' : 'About this course', style: t.titleMedium),
                if (o.hours > 0 || o.entryLevel.isNotEmpty)
                  Text(
                    [
                      if (o.hours > 0) 'About ${o.hours} hours',
                      if (o.entryLevel.isNotEmpty) o.entryLevel,
                    ].join(' · '),
                    style: t.bodyMedium?.copyWith(color: muted(context)),
                  ),
                if (o.ai) Text(aiCheckLine, style: t.labelMedium),
              ],
            ),
          ),
          if (o.personSpec.isNotEmpty)
            part(
              'Person specification it covers (${o.personSpec.length})',
              Icons.checklist,
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [for (final p in o.personSpec) Text('• $p')],
              ),
              key: 'spec',
            ),
          if (o.schedule.isNotEmpty)
            part('Weekly schedule', Icons.calendar_month_outlined, MarkdownText(o.schedule), key: 'schedule'),
          if (o.afterJob.isNotEmpty)
            part('After you get the job', Icons.trending_up, MarkdownText(o.afterJob), key: 'after'),
        ],
      ),
    );
  }
}

/// While the monthly link check runs: how far it is. Stay or leave; it
/// carries on in the background while Vidya is open.
class LinkCheckProgress extends ConsumerWidget {
  const LinkCheckProgress({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(linkCheckProvider);
    if (!s.running) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              s.total == 0 ? 'Checking course links…' : 'Checking course links: ${s.done} of ${s.total}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: s.total == 0 ? null : s.done / s.total),
          ],
        ),
      ),
    );
  }
}

/// For a job with criteria: a detailed course aimed at the gaps, written
/// by the learner's AI from the job's person specification and readiness.
class _JobCourseTile extends ConsumerWidget {
  const _JobCourseTile(this.programId);
  final String programId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final v = ref.watch(readinessProvider(programId)).value;
    if (v == null || v.readiness.rows.isEmpty) return const SizedBox.shrink();
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: const Icon(Icons.school_outlined),
        title: const Text('Detailed course for this job'),
        subtitle: const Text(
          'A few questions, then your AI writes lessons aimed at the criteria you have not covered yet.',
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => importPlanDialog(context, ref, start: jobCourseRequest(v.program.title, v.readiness)),
      ),
    );
  }
}
