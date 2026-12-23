import 'package:brahma_core/brahma_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/providers.dart';
import '../domain/built_in.dart';
import '../domain/inbox.dart';
import '../domain/pathways.dart';
import 'dialogs.dart';
import 'learn_page.dart';
import 'zen.dart';

/// The path the learner follows (synced), re-read after every write.
final chosenPathProvider = FutureProvider<CareerPath?>((ref) {
  ref.watch(revisionProvider);
  return ref.watch(sessionProvider).book.chosenPath();
});

/// The chosen path's stages with their state.
final pathStagesProvider = FutureProvider<List<Stage>?>((ref) async {
  final path = await ref.watch(chosenPathProvider.future);
  if (path == null) return null;
  final s = await ref.watch(statsProvider.future);
  return pathStages(path, s.programs, s.programProgress);
});

Future<void> openPathway(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const Backdrop(child: PathwayPage())));

/// Home's pathway card: where the learner is on the chosen route, or an
/// invitation to pick one.
class PathwayHomeCard extends ConsumerWidget {
  const PathwayHomeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final path = ref.watch(chosenPathProvider).value;
    final stages = ref.watch(pathStagesProvider).value;
    final t = Theme.of(context).textTheme;
    if (path == null || stages == null) {
      return SectionCard(
        title: 'Career pathway',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pick a route from the career roadmap. Vidya then shows each course as a stage.',
              style: t.bodyMedium?.copyWith(color: muted(context)),
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              icon: const Icon(Icons.route_outlined),
              label: const Text('Choose a pathway'),
              onPressed: () => openPathway(context),
            ),
          ],
        ),
      );
    }
    final done = stages.where((x) => x.state == StageState.done).length;
    return SectionCard(
      title: 'Path ${path.id}: ${path.title}',
      trailing: Text('$done of ${stages.length}', style: t.bodyMedium?.copyWith(color: muted(context))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LinearProgressIndicator(value: stages.fold(0.0, (a, x) => a + x.progress) / stages.length),
          const SizedBox(height: 8),
          Text(pathSummary(stages), style: t.bodyMedium),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              icon: const Icon(Icons.route_outlined),
              label: const Text('See the route'),
              onPressed: () => openPathway(context),
            ),
          ),
        ],
      ),
    );
  }
}

/// Every pathway, and the chosen one as a route of stages: done, under way,
/// next, later. Any stage can be added at any time; the order is advice.
class PathwayPage extends ConsumerWidget {
  const PathwayPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chosen = ref.watch(chosenPathProvider).value;
    final stages = ref.watch(pathStagesProvider).value;
    final t = Theme.of(context).textTheme;
    return PageScaffold(
      title: 'Career pathway',
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionCard(
            title: 'Your route',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButton<String>(
                  key: const ValueKey('pathway-pick'),
                  isExpanded: true,
                  value: chosen?.id,
                  hint: const Text('Choose a pathway'),
                  items: [
                    for (final p in careerPaths)
                      DropdownMenuItem(value: p.id, child: Text('Path ${p.id}: ${p.title}')),
                  ],
                  onChanged: (id) {
                    final day = ref.read(todayProvider);
                    // Its next course is suggested now, not at tomorrow's check.
                    ref.mutate((s) async {
                      await s.book.setChosenPath(pathById(id));
                      await s.book.refreshRuleSuggestions(
                        today: day,
                        now: DateTime.now().toUtc().toIso8601String(),
                      );
                    });
                  },
                ),
                const SizedBox(height: 4),
                Text(
                  'Routes come from the built-in course "Future-proof career roadmap". '
                  'Its module on career paths explains each one.',
                  style: t.bodySmall?.copyWith(color: muted(context)),
                ),
              ],
            ),
          ),
          if (stages != null)
            for (final (i, st) in stages.indexed)
              _StageTile(index: i + 1, stage: st, last: i == stages.length - 1),
        ],
      ),
    );
  }
}

class _StageTile extends ConsumerWidget {
  const _StageTile({required this.index, required this.stage, required this.last});
  final int index;
  final Stage stage;
  final bool last;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final (icon, colour, label) = switch (stage.state) {
      StageState.done => (Icons.check_circle, scheme.primary, 'Done'),
      StageState.doing => (
        Icons.timelapse,
        clay,
        stage.progress == 0 ? 'Added, not started' : '${(stage.progress * 100).round()}% done',
      ),
      StageState.next => (Icons.flag_outlined, scheme.primary, 'Next stage'),
      StageState.later => (Icons.radio_button_unchecked, muted(context), 'Later'),
    };
    final builtIn = builtInCourses.where((b) => b.title == stage.title).firstOrNull;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 40,
            child: Column(
              children: [
                Icon(icon, color: colour, semanticLabel: label),
                if (!last) Expanded(child: VerticalDivider(color: muted(context), thickness: 2)),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Stage $index: ${stage.title}', style: t.titleSmall),
                  Text(label, style: t.bodySmall?.copyWith(color: muted(context))),
                  if (builtIn != null) Text(builtIn.about, style: t.bodySmall),
                  const SizedBox(height: 6),
                  if (stage.program case final p?)
                    OutlinedButton(
                      onPressed: () =>
                          Navigator.of(context).push(MaterialPageRoute(builder: (_) => ProgramPage(p.id))),
                      child: const Text('Open'),
                    )
                  else if (builtIn != null)
                    FilledButton.tonal(
                      onPressed: () => addBuiltInCourse(context, ref, builtIn),
                      child: const Text('Add this course'),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
