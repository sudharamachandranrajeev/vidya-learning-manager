import 'package:brahma_core/brahma_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/providers.dart' hide Pace;
import '../db/database.dart';
import '../domain/book.dart';
import '../domain/built_in.dart';
import '../domain/catalogue.dart';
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
import 'soft.dart';
import 'zen.dart';

Future<void> openCourses(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const Backdrop(child: LearnPage())));

/// Every course in one list: the learner's first, then the rest by category,
/// with search, category and progress filters.
class LearnPage extends ConsumerStatefulWidget {
  const LearnPage({super.key});

  @override
  ConsumerState<LearnPage> createState() => _LearnPageState();
}

class _LearnPageState extends ConsumerState<LearnPage> {
  final _query = TextEditingController();
  String? _category;
  Stage? _stage;
  String? _adding;

  /// Added a moment ago: these keep their place in the list, so nothing jumps
  /// from under the finger. They join "Your courses" once opened, or when the
  /// learner leaves the page.
  final _justAdded = <String>{};

  /// Whether the learner had no courses when they came to the page.
  bool? _starting;

  // The menu keeps this page alive behind the others: start afresh each time
  // it comes to the front.
  bool _front = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final front = Visibility.of(context);
    if (front == _front) return;
    _front = front;
    _justAdded.clear();
    _starting = null;
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _add(BuiltInCourse b) async {
    if (_adding != null) return;
    setState(() {
      _adding = b.title;
      _justAdded.add(b.title);
    });
    try {
      await addBuiltInCourse(context, ref, b);
    } finally {
      if (mounted) setState(() => _adding = null);
    }
  }

  Future<void> _openAdded(CatalogueEntry e) async {
    await _open(context, e);
    if (mounted) setState(() => _justAdded.remove(e.title));
  }

  void _clear() => setState(() {
    _query.clear();
    _category = null;
    _stage = null;
  });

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
    fab: FloatingActionButton.extended(
      onPressed: () => addProgramDialog(context, ref),
      icon: const Icon(Icons.add),
      label: const Text('Program'),
    ),
    body: AsyncView(
      ref.watch(statsProvider),
      onRetry: () => ref.invalidate(statsProvider),
      builder: (s) => ListView(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 96 + MediaQuery.paddingOf(context).bottom),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: _list(context, s, catalogue(s, ref.watch(itemsProvider).value ?? const [])),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  List<Widget> _list(BuildContext context, Stats s, List<CatalogueEntry> all) {
    final hasOwn = all.any((e) => e.builtIn == null);
    // The last own course may have gone while its category was picked.
    final category = _category == ownCategory && !hasOwn ? null : _category;
    final found = [
      for (final e in all)
        if (e.matches(_query.text) && (category == null || e.category == category)) e,
    ];
    final shown = [
      for (final e in found)
        if (_stage == null || e.stage == _stage) e,
    ];
    final yours = [
      for (final e in shown)
        if (e.added && !(e.builtIn != null && e.stage == Stage.notStarted && _justAdded.contains(e.title))) e,
    ];
    // Under way first, then not started, finished, and dropped.
    int turn(CatalogueEntry e) => e.course?.status == 'dropped'
        ? 3
        : switch (e.stage) {
            Stage.inProgress => 0,
            Stage.notStarted => 1,
            Stage.done => 2,
          };
    final rest = shown.where((e) => !yours.contains(e)).toList();
    final small = Theme.of(context).textTheme.bodySmall?.copyWith(color: muted(context));
    // Ways to make a course of one's own: first for a beginner, last after.
    final starting = _starting ??= !all.any((e) => e.added);
    final makeOwn = Padding(
      padding: EdgeInsets.only(top: starting ? 0 : 12, bottom: 20),
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text('Or make your own:', style: small),
          ),
          TextButton(onPressed: () => templateDialog(context, ref), child: const Text('Use a template')),
          TextButton(onPressed: () => importPlanDialog(context, ref), child: const Text('Import a plan')),
          TextButton(
            onPressed: () => addCourseDialog(context, ref),
            child: const Text('Course outside a program'),
          ),
        ],
      ),
    );
    return [
      TextField(
        key: const ValueKey('library.search'),
        controller: _query,
        onChanged: (_) => setState(() {}),
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search),
          hintText: 'Search ${all.length} courses',
          suffixIcon: _query.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear search',
                  icon: const Icon(Icons.clear),
                  onPressed: () => setState(_query.clear),
                ),
        ),
      ),
      const SizedBox(height: 12),
      _Chips([
        _chip('library.stage.all', 'All ${found.length}', _stage == null, () => _stage = null),
        for (final g in Stage.values)
          _chip(
            'library.stage.${g.name}',
            '${g.label} ${found.where((e) => e.stage == g).length}',
            _stage == g,
            () => _stage = _stage == g ? null : g,
          ),
      ]),
      const SizedBox(height: 8),
      _Chips([
        _chip('library.cat.all', 'Every category', category == null, () => _category = null),
        for (final c in [...builtInCategories, if (hasOwn) ownCategory])
          _chip('library.cat.$c', c, category == c, () => _category = category == c ? null : c),
      ]),
      const SizedBox(height: 16),
      if (starting) makeOwn,
      const LinkCheckProgress(),
      if (shown.isEmpty)
        EmptyState(
          icon: Icons.search_off_outlined,
          title: 'No courses match.',
          message: 'Try a different word, or clear the filters.',
          actions: [OutlinedButton(onPressed: _clear, child: const Text('Clear filters'))],
        ),
      if (yours.isNotEmpty) ...[
        _Heading('Your courses', yours.length),
        for (final want in [0, 1, 2, 3])
          for (final e in yours)
            if (turn(e) == want)
              Padding(
                key: ValueKey('yours-${e.program?.id ?? e.course!.id}'),
                padding: const EdgeInsets.only(bottom: 12),
                child: _YourCourse(s, e),
              ),
        const SizedBox(height: 8),
      ],
      for (final cat in [...builtInCategories, ownCategory])
        if (rest.where((e) => e.category == cat).toList() case final items when items.isNotEmpty) ...[
          _Heading(cat, items.length),
          Padding(
            key: ValueKey('category-$cat'),
            padding: const EdgeInsets.only(bottom: 20),
            child: SoftCard(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Column(
                children: [
                  for (final e in items)
                    _LibraryCourse(
                      e,
                      key: ValueKey('row-${e.title}'),
                      onOpen: () => _openAdded(e),
                      adding: _adding == e.title,
                      onAdd: _adding != null || e.builtIn == null ? null : () => _add(e.builtIn!),
                    ),
                ],
              ),
            ),
          ),
        ],
      if (shown.isNotEmpty) Text('Showing ${shown.length} of ${all.length} courses.', style: small),
      if (!starting) makeOwn,
    ];
  }

  Widget _chip(String key, String label, bool selected, VoidCallback pick) => ChoiceChip(
    key: ValueKey(key),
    label: Text(label),
    selected: selected,
    onSelected: (_) => setState(pick),
  );
}

/// Filter chips: on a phone one row that scrolls sideways, so the courses
/// start near the top; with more room they wrap.
class _Chips extends StatelessWidget {
  const _Chips(this.chips);
  final List<Widget> chips;

  @override
  Widget build(BuildContext context) => MediaQuery.sizeOf(context).width >= 720
      ? Wrap(spacing: 8, runSpacing: 8, children: chips)
      : SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(
            children: [for (final c in chips) Padding(padding: const EdgeInsets.only(right: 8), child: c)],
          ),
        );
}

class _Heading extends StatelessWidget {
  const _Heading(this.title, this.count);
  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
      child: Semantics(
        header: true,
        child: Row(
          children: [
            Flexible(child: Text(title, style: t.titleMedium)),
            const SizedBox(width: 8),
            Text('$count', style: t.bodyMedium?.copyWith(color: muted(context))),
          ],
        ),
      ),
    );
  }
}

/// A built-in course not added yet, or added a moment ago.
class _LibraryCourse extends StatelessWidget {
  const _LibraryCourse(this.e, {super.key, required this.adding, required this.onAdd, required this.onOpen});
  final CatalogueEntry e;
  final VoidCallback onOpen;
  final bool adding;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final quiet = t.bodySmall?.copyWith(color: muted(context));
    final modules = e.builtIn?.modules.length ?? 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SoftIcon(e.added ? Icons.check : Icons.school_outlined),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(e.title, style: t.titleSmall),
                const SizedBox(height: 2),
                Text(e.about, style: quiet),
                const SizedBox(height: 2),
                Text('$modules ${modules == 1 ? 'module' : 'modules'}', style: quiet),
              ],
            ),
          ),
          const SizedBox(width: 12),
          AnimatedSwitcher(
            duration: reducedMotion(context) ? Duration.zero : Pace.slow,
            child: e.added && !adding
                ? FilledButton.tonal(
                    key: ValueKey('library.open.${e.title}'),
                    onPressed: onOpen,
                    child: Text('Open', semanticsLabel: 'Open ${e.title}'),
                  )
                : FilledButton.tonal(
                    key: ValueKey('library.add.${e.title}'),
                    onPressed: onAdd,
                    child: adding
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text('Add', semanticsLabel: 'Add ${e.title}'),
                  ),
          ),
        ],
      ),
    );
  }
}

Future<void> _open(BuildContext context, CatalogueEntry e) => Navigator.of(context).push(
  MaterialPageRoute(
    builder: (_) => e.program != null ? ProgramPage(e.program!.id) : CoursePage(e.course!.id),
  ),
);

/// A program or course the learner has, with its progress.
class _YourCourse extends StatelessWidget {
  const _YourCourse(this.s, this.e);
  final Stats s;
  final CatalogueEntry e;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = e.program, c = e.course;
    final courses = [
      for (final x in s.courses)
        if (p != null && x.programId == p.id) x,
    ];
    final topics = c == null ? const <Topic>[] : s.topicsOf(c.id);
    final target = p?.target;
    final facts = [
      if (p != null) '${courses.where((x) => x.status == 'done').length} of ${courses.length} courses',
      if (c != null) courseKinds[c.kind] ?? c.kind,
      if (topics.isNotEmpty) '${topics.where((x) => x.done != null).length} of ${topics.length} topics',
      if (c != null && c.hours > 0) '${c.hours} h',
      if (target != null) 'target ${niceDate(target)}',
      if (c?.due != null && e.stage != Stage.done) 'due ${relativeDay(c!.due!, s.today)}',
      if (p?.status == 'paused')
        'paused'
      else if (c?.status == 'dropped')
        'dropped'
      else
        e.stage.label.toLowerCase(),
    ];
    return SoftCard(
      onTap: () => _open(context, e),
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Ring(
            value: e.progress,
            size: 56,
            stroke: 6,
            child: Text('${(e.progress * 100).round()}%', style: t.labelMedium?.merge(tabular)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(e.title, style: t.titleMedium),
                if (e.about.isNotEmpty)
                  Text(
                    e.about,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.bodyMedium?.copyWith(color: muted(context)),
                  ),
                const SizedBox(height: 4),
                Text(facts.join(' · '), style: t.bodySmall?.copyWith(color: muted(context))),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(Icons.chevron_right, color: muted(context)),
        ],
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
