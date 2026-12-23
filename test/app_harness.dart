import 'package:brahma_core/brahma_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart' show dismissAllToasts;
import 'package:vidya/app/app.dart';
import 'package:vidya/app/modules.dart';
import 'package:vidya/app/providers.dart';
import 'package:vidya/app/session.dart';
import 'package:vidya/domain/book.dart';

import 'support.dart';

/// The whole app over a fresh in-memory database, for widget tests.
class AppHarness {
  AppHarness(this.tester);
  final WidgetTester tester;
  late AppSession session;

  LearningBook get book => session.book;

  /// Opens the database; [seed] runs before the app starts.
  Future<void> open({Future<void> Function(LearningBook book)? seed}) async {
    // Bundled files are remembered across tests; one still loading when the
    // last test ended would never arrive in this one.
    rootBundle.clear();
    await tester.runAsync(() async {
      final store = await Store.open(memoryDatabase());
      session = AppSession(KeyVault(MemorySecretStore(), vidyaIdentity), store, LearningBook(store));
      // Past the first-run choice between this device only and sync.
      await session.db.setLocalSetting('onboarding.sync', 'done');
      await seed?.call(session.book);
    });
  }

  Future<void> run({List<Override> overrides = const []}) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...vidyaOverrides(session),
          // Avoid spawning slow PowerShell/lsblk device checks (and their 15 s
          // timeout timers) whenever a test opens Settings.
          deviceFactsProvider.overrideWith((ref) async => const DeviceFacts()),
          ...overrides,
        ],
        retry: (_, _) => null,
        child: const VidyaApp(),
      ),
    );
    await settle();
  }

  Future<void> close() async {
    // Toasts close on a timer; close them now so none is left pending.
    dismissAllToasts();
    await tester.pump(const Duration(seconds: 1));
    // Disposing the scope stops the sync and refresh timers.
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => session.db.close());
  }

  /// Lets database work (real I/O) and animations finish.
  Future<void> settle() async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  /// Settles until [f] shows: a busy computer needs longer to read the
  /// database. Gives up after a while, and the caller's expect says what is
  /// missing.
  Future<void> waitFor(Finder f) async {
    for (var i = 0; i < 20 && f.evaluate().isEmpty; i++) {
      await settle();
    }
  }

  Future<void> tap(Finder f) async {
    await tester.ensureVisible(f);
    await tester.pump();
    await tester.tap(f);
    await settle();
  }

  Future<void> tapText(String text) => tap(find.text(text).last);

  /// Types into the text field labelled [label].
  Future<void> enter(String label, String text) async {
    final f = find.widgetWithText(TextField, label).last;
    await tester.ensureVisible(f);
    await tester.enterText(f, text);
    await tester.pump();
  }

  /// Goes to a page through the menu: the rail (desktop) or the dock (phone),
  /// and then the More page for the ones listed there.
  Future<void> go(String page) async {
    // Back to the menu from a page opened over it.
    while (tester.state<NavigatorState>(find.byType(Navigator).first).canPop()) {
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await settle();
    }
    final more = moreScreens.where((d) => d.label == page).firstOrNull;
    if (more != null) {
      await go('More');
      return tap(find.byKey(Key('more-${more.id}')));
    }
    final rail = find.descendant(of: find.byType(NavigationRail), matching: find.text(page));
    if (rail.evaluate().isNotEmpty) return tap(rail);
    // Phones: the dock holds every screen and scrolls to the one asked for.
    await tap(
      find.descendant(
        of: find.byWidgetPredicate((w) => '${w.runtimeType}' == '_Dock'),
        matching: find.byTooltip(page),
      ),
    );
  }

  void desktop() => _size(const Size(1400, 900));

  void phone() => _size(const Size(390, 844));

  void _size(Size s) {
    tester.view.physicalSize = s;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }
}
