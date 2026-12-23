import 'package:brahma_core/brahma_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/providers.dart';
import '../domain/udyoga_link.dart';
import 'common.dart';

/// Plans another app sent through sync, re-read after every write and
/// every sync that brings changes.
final _offeredProvider = FutureProvider<List<OfferedPlan>>((ref) {
  ref.watch(revisionProvider);
  return ref.watch(sessionProvider).book.offeredPlans();
});

final _withdrawnProvider = FutureProvider<List<WithdrawnPlan>>((ref) {
  ref.watch(revisionProvider);
  return ref.watch(sessionProvider).book.withdrawnPlans();
});

/// A study plan from Udyoga, waiting to be added.
class OfferedPlans extends ConsumerStatefulWidget {
  const OfferedPlans({super.key});

  @override
  ConsumerState<OfferedPlans> createState() => _OfferedPlansState();
}

class _OfferedPlansState extends ConsumerState<OfferedPlans> {
  /// Put off until Vidya opens again.
  final _later = <String>{};

  @override
  Widget build(BuildContext context) {
    final offers = [
      for (final o in ref.watch(_offeredProvider).value ?? const <OfferedPlan>[])
        if (!_later.contains('${o.row.id}|${o.row.updated}')) o,
    ];
    final withdrawn = ref.watch(_withdrawnProvider).value ?? const <WithdrawnPlan>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final w in withdrawn)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: SectionCard(
              key: Key('withdrawn-${w.id}'),
              title: w.id.startsWith(careerFilePlanPrefix)
                  ? 'A study plan was removed from your career file'
                  : '${_appName(w.source)} withdrew a study plan',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${_appName(w.source)} removed this study plan'
                    '${w.updated.length >= 10 ? ' on ${w.updated.substring(0, 10)}' : ''}. '
                    'Your copy of the program and all progress in Vidya are untouched.',
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () => ref.mutate((s) => s.book.dismissWithdrawnPlan(w.id)),
                      child: const Text('Dismiss'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        for (final o in offers)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: SectionCard(
              title: isCareerFilePlan(o)
                  ? 'A study plan from your career file'
                  : 'A study plan from ${_appName(o.row.source)}',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${o.plan.title}: ${o.plan.courses.length} courses, ${o.plan.cards.length} review cards. '
                    'Adding it again later updates the same program; nothing is added twice.',
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      FilledButton.icon(
                        icon: const Icon(Icons.add),
                        label: const Text('Add to Vidya'),
                        onPressed: () async {
                          final r = await ref.mutate(
                            (s) => s.book.addOfferedPlan(
                              o,
                              today: today(),
                              now: DateTime.now().toUtc().toIso8601String(),
                            ),
                          );
                          if (context.mounted) {
                            notify(
                              context,
                              '${o.plan.title}: ${r.courses} courses, ${r.topics} topics, ${r.cards} cards, '
                              '${r.skills} skills and ${r.notes} notes added.'
                              '${r.updatedCards > 0 ? ' ${r.updatedCards} changed cards updated, reviews kept.' : ''}'
                              '${retiredNote(r.retiredCards)}'
                              '${retiredItemsNote(r.retiredItems)}',
                            );
                          }
                        },
                      ),
                      TextButton(
                        onPressed: () => setState(() => _later.add('${o.row.id}|${o.row.updated}')),
                        child: const Text('Not now'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  static String _appName(String id) =>
      id.isEmpty ? 'another app' : '${id[0].toUpperCase()}${id.substring(1)}';
}
