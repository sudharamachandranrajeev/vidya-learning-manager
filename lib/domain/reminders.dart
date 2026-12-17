import 'package:brahma_core/brahma_core.dart' show daysBetween, isValidIsoDate;

/// A reminder to send: [day] days from today, with [due] cards waiting then.
typedef Reminder = ({int day, int due});

/// Which of the coming days get a reminder, at most [perWeek] of them.
///
/// [forecast] is Stats.forecast: cards due on each day from today, today
/// (with anything overdue) first. A card stays due until reviewed, so each
/// day's count includes everything earlier. Days with nothing due get no
/// reminder, and neither does today once [todayOpen] is false (the reminder
/// time has passed).
List<Reminder> planReminders(List<int> forecast, {required int perWeek, required bool todayOpen}) {
  final plan = <Reminder>[];
  var due = 0;
  for (var day = 0; day < forecast.length && plan.length < perWeek; day++) {
    due += forecast[day];
    if (due > 0 && (day > 0 || todayOpen)) plan.add((day: day, due: due));
  }
  return plan;
}

/// One notification for a day: [day] days from today, with its text.
typedef Nudge = ({int day, String body});

/// Everything due on each of the coming [days] days, folded into at most one
/// notification a day so Vidya never sends a pile of them:
/// - [cards]: review reminders from [planReminders];
/// - [jobCheckIns]: days from [checkInReminderDays];
/// - [dailyCheckIn]: a nudge to note what was learned, every day, except
///   today once [learnedToday] (already noted) or once [todayOpen] is false;
/// - [weeklyReview]: on Sundays, a nudge to look back at the week.
/// [weekday] is today's weekday (1 Monday to 7 Sunday).
List<Nudge> planNudges({
  required List<Reminder> cards,
  required List<int> jobCheckIns,
  required bool dailyCheckIn,
  required bool weeklyReview,
  required bool learnedToday,
  required bool todayOpen,
  required int weekday,
  int days = 7,
}) {
  final out = <Nudge>[];
  for (var day = 0; day < days; day++) {
    if (day == 0 && !todayOpen) continue;
    final parts = <String>[
      if (weeklyReview && (weekday - 1 + day) % 7 == 6)
        'Your weekly review is ready: see what you learned this week.',
      if (dailyCheckIn && !(day == 0 && learnedToday)) 'What did you learn today? Note it in two minutes.',
      if (jobCheckIns.contains(day)) 'Time for your monthly job check-in: open the journey\'s first 90 days.',
      for (final r in cards)
        if (r.day == day) r.due == 1 ? '1 card is ready to review.' : '${r.due} cards are ready to review.',
    ];
    if (parts.isNotEmpty) out.add((day: day, body: parts.join(' ')));
  }
  return out;
}

/// Which days from [today] get a monthly job check-in reminder, from the
/// check-in [days] due (stage packs). One a day; a missed check-in is
/// reminded today, or tomorrow once [todayOpen] is false. Only the next
/// [within] days, as the plan is redone whenever the app opens.
List<int> checkInReminderDays(List<String> days, String today, {required bool todayOpen, int within = 60}) {
  final out = <int>{};
  for (final d in days) {
    if (!isValidIsoDate(d)) continue;
    var n = d.compareTo(today) <= 0 ? 0 : daysBetween(d, today);
    if (n == 0 && !todayOpen) n = 1;
    if (n <= within) out.add(n);
  }
  return out.toList()..sort();
}
