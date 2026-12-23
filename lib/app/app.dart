import 'dart:async';

import 'package:brahma_core/brahma_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:toastification/toastification.dart';

import '../domain/inbox.dart';
import '../ui/common.dart';
import '../ui/work_log_page.dart' show workLogProvider;
import '../ui/zen.dart';
import 'interview_providers.dart';
import 'modules.dart';
import 'providers.dart';
import 'reminders.dart';

/// Whether the page with the phone menu is in front.
final _menuShown = ValueNotifier(false);

/// Moves a note that is already showing when the menu comes or goes.
class MenuShown extends InheritedNotifier<ValueNotifier<bool>> {
  MenuShown({super.key, required super.child}) : super(notifier: _menuShown);
}

/// Room under a short note at the bottom of the screen. On a phone it clears
/// the floating menu (64 high, 12 from the edge), so the menu can still be
/// tapped while the note shows. Pages and dialogs opened over the menu keep
/// it low, clear of their own buttons. The safe area is added by the toasts.
EdgeInsetsGeometry toastMargin(BuildContext context, AlignmentGeometry _) {
  context.dependOnInheritedWidgetOfExactType<MenuShown>();
  final menu = MediaQuery.sizeOf(context).width < 840 && _menuShown.value;
  return EdgeInsets.fromLTRB(16, 12, 16, menu ? 88 : 12);
}

class VidyaApp extends StatelessWidget {
  const VidyaApp({super.key, this.home = const _Root()});
  final Widget home;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Vidya',
    debugShowCheckedModeBanner: false,
    theme: vidyaTheme(Brightness.light),
    darkTheme: vidyaTheme(Brightness.dark),
    builder: (context, child) => AppLockGate(
      child: Backdrop(
        child: MenuShown(
          child: ToastificationConfigProvider(
            config: const ToastificationConfig(marginBuilder: toastMargin),
            child: KitShadBridge(fontFamily: bodyFont, child: child ?? const SizedBox.shrink()),
          ),
        ),
      ),
    ),
    home: home,
  );
}

/// The app, opening the links the platform hands over (a scanned pairing
/// code).
class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) => const LinkHandler(child: VidyaHome());
}

/// Vidya's screens. There is no onboarding: Home says what to do first.
/// Each achievement a write earns is announced once, quietly. [onHome]
/// leads back to the Brahma suite's home screen when the suite hosts Vidya.
/// Opening the app, or coming back to it, sends progress to Udyoga (at most
/// once per ten minutes) and reads Sachiva's work-log file again if it
/// changed.
class VidyaHome extends ConsumerStatefulWidget {
  const VidyaHome({super.key, this.onHome});
  final VoidCallback? onHome;

  @override
  ConsumerState<VidyaHome> createState() => _VidyaHomeState();
}

class _VidyaHomeState extends ConsumerState<VidyaHome> {
  late final AppLifecycleListener _life;
  Timer? _refresh;

  /// The home that is open; a newer one may take over before this one goes.
  static _VidyaHomeState? _open;

  @override
  void initState() {
    super.initState();
    final reporter = ref.read(progressReporterProvider);
    _life = AppLifecycleListener(
      onResume: () {
        unawaited(reporter.request());
        ref.invalidate(workLogProvider);
        unawaited(ref.read(webRefreshProvider.notifier).runIfDue());
        if (ref.read(syncProvider).phase == SyncPhase.signedOut) unawaited(_dailySuggestions());
      },
    );
    unawaited(reporter.request());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_offerUpdate());
      // Once a month, when on: checks the courses' reference links.
      unawaited(ref.read(linkCheckProvider.notifier).runIfDue());
      // Once a week, when on: looks for courses in the free catalogues.
      unawaited(ref.read(webRefreshProvider.notifier).runIfDue());
    });
    if (ref.read(webRefreshAllowedProvider)) {
      // For an app left open for days.
      _refresh = Timer.periodic(
        const Duration(hours: 6),
        (_) => unawaited(ref.read(webRefreshProvider.notifier).runIfDue()),
      );
    }
    unawaited(ref.read(sessionProvider).book.recordOldAnswers());
    // After the first sync try, so another device's suggestions and answers
    // are here before this one looks. Without sync, or offline, at once.
    ref.listenManual(syncProvider, fireImmediately: true, (_, sync) {
      final tried = switch (sync.phase) {
        SyncPhase.signedOut || SyncPhase.failed => true,
        SyncPhase.idle => sync.lastSync != null,
        SyncPhase.running => false,
      };
      if (tried) unawaited(_dailySuggestions());
    });
  }

  /// Once a day: looks for new suggestions on this device, with no network
  /// and no AI. They wait on Home and For you; nothing is added by itself.
  Future<void> _dailySuggestions() async {
    final added = await ref
        .read(sessionProvider)
        .book
        .refreshRulesDaily(today: today(), now: DateTime.now().toUtc().toIso8601String());
    if (added > 0 && mounted) ref.changed();
  }

  /// Once a run, at start: when a newer Vidya is out, offers to download,
  /// check and install it here (no browser). Quiet when there is none or
  /// GitHub cannot be reached; Settings, About has "Check for updates".
  Future<void> _offerUpdate() async {
    final updater = ref.read(updaterProvider);
    if (updater == null) return;
    final release = await updater.check().catchError((Object _) => null);
    if (release != null && mounted) await showUpdate(context, updater, release);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _open = this;
    final shown = ModalRoute.of(context)?.isCurrent ?? false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _open == this) _menuShown.value = shown;
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_open != this) return;
      _open = null;
      _menuShown.value = false;
    });
    _refresh?.cancel();
    _life.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(reminderSyncProvider);
    // Video takes past their limit go at start and then daily.
    ref.watch(videoRetentionProvider);
    ref.watch(guideSplitProvider);
    ref.watch(reviewPullProvider);
    ref.listen(careerFileAutoAddProvider, (_, next) {
      final titles = next.value ?? const <String>[];
      if (titles.isEmpty) return;
      notify(context, 'Added from your career file: ${titles.join(', ')}', status: KitStatus.good);
    });
    ref.listen(celebrationsProvider, (_, list) {
      if (list.isEmpty) return;
      final text = list.length == 1
          ? 'Achievement earned: ${list.first.title}'
          : 'Achievements earned: ${list.map((a) => a.title).join(', ')}';
      ref.read(celebrationsProvider.notifier).clear();
      notify(context, '🏅 $text', status: KitStatus.good);
    });
    return AppShell(destinations: allDestinations, floating: true, onHome: widget.onHome);
  }
}
