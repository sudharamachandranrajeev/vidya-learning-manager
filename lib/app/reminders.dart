import 'dart:io' show Platform;

import 'package:brahma_core/brahma_core.dart' show isoDate, revisionProvider;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

import '../domain/daily.dart' show learnedOn;
import '../domain/reminders.dart';
import '../domain/stage_packs_book.dart';
import 'providers.dart';

/// The learner's reminder choices, made once in Settings. Device-only. Off
/// until switched on (the system must allow notifications); then at [hour]
/// o'clock, at most one notification a day: card reviews on at most
/// [perWeek] days, plus the daily learning check-in and the Sunday weekly
/// review, each on unless turned off.
class ReminderSettings {
  const ReminderSettings({
    this.enabled = false,
    this.hour = 18,
    this.perWeek = 3,
    this.dailyCheckIn = true,
    this.weeklyReview = true,
  });
  final bool enabled, dailyCheckIn, weeklyReview;
  final int hour, perWeek;

  ReminderSettings copyWith({
    bool? enabled,
    int? hour,
    int? perWeek,
    bool? dailyCheckIn,
    bool? weeklyReview,
  }) => ReminderSettings(
    enabled: enabled ?? this.enabled,
    hour: hour ?? this.hour,
    perWeek: perWeek ?? this.perWeek,
    dailyCheckIn: dailyCheckIn ?? this.dailyCheckIn,
    weeklyReview: weeklyReview ?? this.weeklyReview,
  );
}

/// Shows reminders on the device itself. Nothing is sent from a server.
abstract class ReminderScheduler {
  /// Whether this platform can schedule reminders.
  bool get supported;

  /// Asks the system for permission to notify; whether it was given.
  Future<bool> requestPermission();

  /// Replaces every pending reminder with [reminders]: when, and the text.
  Future<void> replaceAll(List<(DateTime when, String body)> reminders);
}

/// Scheduled local notifications, on Android and Windows. Linux and the
/// others have no way to schedule them, so reminders are not offered there.
class LocalReminderScheduler implements ReminderScheduler {
  final _plugin = FlutterLocalNotificationsPlugin();
  var _ready = false;

  @override
  bool get supported => Platform.isAndroid || Platform.isWindows;

  Future<void> _init() async {
    if (_ready) return;
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        windows: WindowsInitializationSettings(
          appName: 'Vidya',
          // Both fixed, so Windows keeps one entry for Vidya in its
          // notification settings. The installer removes them on uninstall.
          appUserModelId: windowsAppUserModelId,
          guid: '652446fb-6093-48ce-8b9b-01526c4cc1e3',
        ),
      ),
    );
    _ready = true;
  }

  @override
  Future<bool> requestPermission() async {
    await _init();
    // Windows asks nothing up front: the learner can mute Vidya in Settings.
    if (Platform.isWindows) return true;
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return await android?.requestNotificationsPermission() ?? false;
  }

  @override
  Future<void> replaceAll(List<(DateTime when, String body)> reminders) async {
    await _init();
    // Windows has no "cancel pending only"; its cancelAll clears both.
    await (Platform.isWindows ? _plugin.cancelAll() : _plugin.cancelAllPendingNotifications());
    final now = DateTime.now();
    for (var i = 0; i < reminders.length; i++) {
      final (at, body) = reminders[i];
      if (!at.isAfter(now)) continue; // Windows refuses a time in the past
      await _plugin.zonedSchedule(
        id: i,
        title: 'Vidya',
        body: body,
        // The instant is what matters, so UTC is as good as the local zone.
        scheduledDate: tz.TZDateTime.from(at, tz.UTC),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'reviews',
            'Review reminders',
            channelDescription: 'Cards that are due, at the time and as often as you chose.',
          ),
        ),
        // Inexact: no exact-alarm permission needed for a daily nudge.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }
}

/// Vidya's notification identity on Windows.
const windowsAppUserModelId = 'Brahma.Vidya';

final reminderSchedulerProvider = Provider<ReminderScheduler>((ref) => LocalReminderScheduler());

class Reminders extends AsyncNotifier<ReminderSettings> {
  static const _on = 'reminders.on', _hour = 'reminders.hour', _perWeek = 'reminders.perWeek';
  static const _daily = 'reminders.daily', _weekly = 'reminders.weekly';

  @override
  Future<ReminderSettings> build() async {
    final db = ref.watch(sessionProvider).db;
    const d = ReminderSettings();
    return ReminderSettings(
      enabled: await db.localSetting(_on) == 'on',
      hour: int.tryParse(await db.localSetting(_hour) ?? '')?.clamp(0, 23) ?? d.hour,
      perWeek: int.tryParse(await db.localSetting(_perWeek) ?? '')?.clamp(1, 7) ?? d.perWeek,
      dailyCheckIn: await db.localSetting(_daily) != 'off',
      weeklyReview: await db.localSetting(_weekly) != 'off',
    );
  }

  Future<void> _save(ReminderSettings s) async {
    state = AsyncData(s);
    final db = ref.read(sessionProvider).db;
    await db.setLocalSetting(_on, s.enabled ? 'on' : 'off');
    await db.setLocalSetting(_hour, '${s.hour}');
    await db.setLocalSetting(_perWeek, '${s.perWeek}');
    await db.setLocalSetting(_daily, s.dailyCheckIn ? 'on' : 'off');
    await db.setLocalSetting(_weekly, s.weeklyReview ? 'on' : 'off');
  }

  ReminderSettings get _now => state.value ?? const ReminderSettings();

  /// Switches reminders on or off. Turning them on asks the system for
  /// permission first; false means it was refused and they stay off.
  Future<bool> setEnabled(bool on) async {
    if (on && !await ref.read(reminderSchedulerProvider).requestPermission()) return false;
    await _save(_now.copyWith(enabled: on));
    return true;
  }

  Future<void> setHour(int hour) => _save(_now.copyWith(hour: hour));
  Future<void> setPerWeek(int n) => _save(_now.copyWith(perWeek: n));
  Future<void> setDailyCheckIn(bool on) => _save(_now.copyWith(dailyCheckIn: on));
  Future<void> setWeeklyReview(bool on) => _save(_now.copyWith(weeklyReview: on));
}

final remindersProvider = AsyncNotifierProvider<Reminders, ReminderSettings>(Reminders.new);

/// Keeps the device's pending reminders in step with the settings, the
/// cards due, any monthly job check-in due, today's check-in and the weekly
/// review. Watched from the home screen so it runs whenever they change.
final reminderSyncProvider = FutureProvider<void>((ref) async {
  final scheduler = ref.watch(reminderSchedulerProvider);
  if (!scheduler.supported) return;
  final settings = await ref.watch(remindersProvider.future);
  final stats = await ref.watch(statsProvider.future);
  ref.watch(revisionProvider);
  if (!settings.enabled) return scheduler.replaceAll(const []);
  final now = DateTime.now();
  DateTime at(int day) => DateTime(now.year, now.month, now.day + day, settings.hour);
  final todayOpen = at(0).isAfter(now);
  final nudges = planNudges(
    cards: planReminders(stats.forecast(), perWeek: settings.perWeek, todayOpen: todayOpen),
    jobCheckIns: checkInReminderDays(
      [for (final c in await ref.watch(sessionProvider).book.checkInsDue()) c.day],
      isoDate(now),
      todayOpen: todayOpen,
    ),
    dailyCheckIn: settings.dailyCheckIn,
    weeklyReview: settings.weeklyReview,
    learnedToday: learnedOn(stats.notes, stats.today).isNotEmpty,
    todayOpen: todayOpen,
    weekday: now.weekday,
  );
  await scheduler.replaceAll([for (final n in nudges) (at(n.day), n.body)]);
});
