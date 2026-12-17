/// The daily check-in ("what I learned today") and the weekly review built
/// from it. Learned lines are ordinary notes with the [learnedTag] tag, so
/// they sync, export and earn like any note. Plain rules over rows.
library;

import 'package:brahma_core/brahma_core.dart' show addDays;
import 'package:drift/drift.dart';

import '../db/database.dart';
import 'book.dart';
import 'next_up.dart' show weekStart;
import 'stats.dart';

/// The tag on a "what I learned" note.
const learnedTag = 'learned';

bool isLearnedNote(Note n) => n.tags.split(',').any((t) => t.trim().toLowerCase() == learnedTag);

/// The lines of a check-in, one thing learned each: blank lines and list
/// marks dropped, repeats kept once.
List<String> learnedLines(String text) {
  final seen = <String>{};
  return [
    for (final raw in text.split('\n'))
      if (raw.trim().replaceFirst(RegExp(r'^([-*•]|\d+[.)])\s*'), '').trim() case final l
          when l.isNotEmpty && seen.add(l.toLowerCase()))
        l,
  ];
}

/// Learned notes on [day].
List<Note> learnedOn(Iterable<Note> notes, String day) =>
    notes.where((n) => !n.deleted && n.created == day && isLearnedNote(n)).toList();

/// Topics whose best quiz score is under [weakQuizPercent], weakest first.
List<({Topic topic, int percent})> weakTopics(Stats s) {
  final best = <String, double>{};
  for (final a in s.assessments) {
    final t = a.topicId;
    if (t == null || a.max <= 0) continue;
    final p = Stats.percentOf(a);
    if (p > (best[t] ?? -1)) best[t] = p;
  }
  final byId = {for (final t in s.topics) t.id: t};
  final out = <({Topic topic, int percent})>[];
  for (final MapEntry(:key, :value) in best.entries) {
    final t = byId[key];
    if (t != null && value < weakQuizPercent) out.add((topic: t, percent: value.round()));
  }
  return out..sort((a, b) => a.percent.compareTo(b.percent));
}

/// One week, Monday to [today], for the weekly review page and its export.
class WeekReview {
  WeekReview(Stats s)
    : from = weekStart(s.today),
      today = s.today,
      learned = {},
      minutes = 0,
      topicsDone = [],
      weak = weakTopics(s) {
    for (var d = from; d.compareTo(today) <= 0; d = addDays(d, 1)) {
      final l = learnedOn(s.notes, d);
      if (l.isNotEmpty) learned[d] = l;
      minutes += s.minutesOn(d);
    }
    topicsDone.addAll(
      s.topics.where((t) => t.done != null && t.done!.compareTo(from) >= 0 && t.done!.compareTo(today) <= 0),
    );
  }

  final String from, today;

  /// Learned notes by day, only days with some.
  final Map<String, List<Note>> learned;
  int minutes;
  final List<Topic> topicsDone;
  final List<({Topic topic, int percent})> weak;

  int get learnedCount => learned.values.fold(0, (a, l) => a + l.length);

  /// The week as Markdown, to keep or paste anywhere.
  String markdown() {
    final b = StringBuffer('# Week of $from\n\n')
      ..writeln('- Things learned: $learnedCount')
      ..writeln('- Minutes studied: $minutes')
      ..writeln('- Topics finished: ${topicsDone.length}');
    if (learned.isNotEmpty) {
      b.writeln('\n## What I learned');
      for (final MapEntry(:key, :value) in learned.entries) {
        b.writeln('\n### $key');
        for (final n in value) {
          b.writeln('- ${n.title}');
        }
      }
    }
    if (topicsDone.isNotEmpty) {
      b.writeln('\n## Topics finished');
      for (final t in topicsDone) {
        b.writeln('- ${t.title}');
      }
    }
    if (weak.isNotEmpty) {
      b.writeln('\n## To revisit (quiz under $weakQuizPercent%)');
      for (final w in weak) {
        b.writeln('- ${w.topic.title}: ${w.percent}%');
      }
    }
    return b.toString();
  }
}

/// Writing check-ins.
extension DailyCheckIn on LearningBook {
  /// Saves each of [lines] as its own learned note dated [today]; returns how
  /// many were saved (repeats of a line already noted today are skipped).
  Future<int> addLearned(List<String> lines, {required String today}) => db.transaction(() async {
    final have = {
      for (final n in learnedOn(await (db.select(db.learnNotes)..where((n) => n.deleted.not())).get(), today))
        n.title.toLowerCase(),
    };
    var n = 0;
    for (final l in lines) {
      if (!have.add(l.toLowerCase())) continue;
      await saveNote(l, '', learnedTag, today: today);
      n++;
    }
    return n;
  });
}
