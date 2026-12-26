import 'package:brahma_core/brahma_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers.dart';

/// What the user's workflows may do in Vidya. A card stays on the user's own
/// devices and can be deleted again, so it needs no yes.
final vidyaWorkflowActions = [
  WorkflowAction(
    id: 'vidya.makeCard',
    label: 'Make a study card in Vidya',
    about: 'Adds a card to review today. A card with the same question in the same deck is left as it is.',
    effects: const {},
    params: const [
      ActionParam(id: 'front', label: 'Front: the question', maxLength: 1000),
      ActionParam(id: 'back', label: 'Back: the answer', maxLength: 2000),
      ActionParam(id: 'deck', label: 'Deck', required: false, maxLength: 60),
    ],
    run: _makeCard,
  ),
];

Future<String?> _makeCard(Ref ref, Map<String, String> values) async {
  final book = ref.read(sessionProvider).book, deck = values['deck'] ?? 'General';
  final added = await book.importCards([
    (front: values['front']!, back: values['back']!, deck: deck, image: '', audio: ''),
  ], today: today());
  if (added == 0) return 'not added: "$deck" already has that question';
  final fresh = await book.unlockNew(today());
  if (fresh.isNotEmpty) ref.read(celebrationsProvider.notifier).add(fresh);
  ref.read(revisionProvider.notifier).bump();
  ref.read(syncProvider.notifier).soon();
  return 'it is in "$deck"';
}
