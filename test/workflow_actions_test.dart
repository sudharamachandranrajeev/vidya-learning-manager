import 'package:brahma_core/brahma_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidya/app/session.dart';
import 'package:vidya/db/database.dart';
import 'package:vidya/domain/book.dart';
import 'package:vidya/suite.dart';

import 'support.dart';

final _ref = Provider<Ref>((ref) => ref);

void main() {
  late AppSession session;
  late ProviderContainer container;
  final action = vidyaSuite.workflowActions.single;

  setUp(() async {
    final store = await Store.open(memoryDatabase());
    session = AppSession(KeyVault(MemorySecretStore(), vidyaIdentity), store, LearningBook(store));
    container = ProviderContainer(
      overrides: [
        coreSessionProvider.overrideWithValue(session),
        appIdentityProvider.overrideWithValue(vidyaSuite.identity),
        ...vidyaSuite.overrides(session),
      ],
    );
  });
  tearDown(() async {
    container.dispose();
    await session.db.close();
  });

  // As the engine does it: every value is checked before the action runs.
  Future<String?> run(Map<String, String> raw) {
    final values = {for (final p in action.params) p.id: ?p.check(raw[p.id])};
    return action.run(container.read(_ref), values);
  }

  Future<List<Flashcard>> cards() => session.db.select(session.db.learnCards).get();

  test('the action is described properly', () {
    expect(action.id, 'vidya.makeCard');
    expect(action.problem, isNull);
  });

  test('a card is made once and is due today', () async {
    expect(await run({'front': 'What is triage?', 'back': 'Sorting by urgency'}), contains('General'));
    final card = (await cards()).single;
    expect(
      (card.front, card.back, card.deck, card.due),
      ('What is triage?', 'Sorting by urgency', 'General', today()),
    );
    expect(await run({'front': 'What is triage?', 'back': 'Something else'}), contains('not added'));
    expect((await cards()).single, card);
    expect(await run({'front': 'What is triage?', 'back': 'Tri', 'deck': 'French'}), contains('French'));
    expect(await cards(), hasLength(2));
  });

  test('both sides are needed', () {
    expect(() => run({'front': 'What is triage?'}), throwsA(isA<LearnException>()));
  });
}
