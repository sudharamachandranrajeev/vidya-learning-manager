/// What Home's "Continue learning" and "Suggested for you" lists hold.
/// Plain functions over rows already read: no database, no network, no AI.
library;

import '../db/database.dart';
import 'next_up.dart';
import 'quiz.dart';
import 'stats.dart';

/// Something the learner is enrolled in and has not finished: a program (a
/// built-in course is one), or a [course] that belongs to no program.
class Enrolled {
  const Enrolled({
    this.program,
    this.course,
    required this.progress,
    required this.topicsDone,
    required this.topics,
    required this.lastDay,
    required this.started,
    this.next,
  }) : assert((program == null) != (course == null));
  final Program? program;
  final Course? course;

  /// Finished share, 0 to 1.
  final double progress;
  final int topicsDone;
  final int topics;

  /// The last day it was studied, else the day it was added (yyyy-MM-dd).
  final String lastDay;

  /// Whether any of it was studied yet.
  final bool started;

  /// The next thing to do in it, null when nothing is waiting.
  final NextUp? next;

  String get id => program?.id ?? course!.id;
  String get title => program?.title ?? course!.title;
}

/// The days the courses in [ids] were studied, oldest first, and whether any
/// study was begun (a part-watched video counts, though it has no day).
({List<String> days, bool started}) studyOf(Stats s, List<StudyItem> items, Set<String> ids) {
  final topics = [
    for (final t in s.topics)
      if (ids.contains(t.courseId)) t,
  ];
  final topicIds = {for (final t in topics) t.id};
  final own = [
    for (final i in items)
      if (topicIds.contains(i.topicId)) i,
  ];
  final days = [
    for (final x in s.sessions)
      if (ids.contains(x.courseId)) x.day,
    for (final a in s.assessments)
      if (ids.contains(a.courseId)) a.day,
    for (final t in topics) ?t.done,
    for (final i in own) ?i.done,
  ]..sort();
  return (days: days, started: days.isNotEmpty || own.any((i) => i.stoppedAt.isNotEmpty));
}

/// Everything enrolled in and not finished: the most recently studied first,
/// then those not started, the newest first. Paused, finished and dropped ones are left out.
List<Enrolled> continueLearning(Stats s, List<StudyItem> items) {
  final quizPercents = lastQuizPercents(s.assessments);
  final known = {for (final p in s.programs) p.id};

  Enrolled of(Program? program, Course? single, List<Course> courses, double progress) {
    final ids = {for (final c in courses) c.id};
    final topics = [
      for (final t in s.topics)
        if (ids.contains(t.courseId)) t,
    ];
    final (:days, :started) = studyOf(s, items, ids);
    return Enrolled(
      program: program,
      course: single,
      progress: progress,
      topicsDone: topics.where((t) => t.done != null).length,
      topics: topics.length,
      lastDay: days.lastOrNull ?? program?.started ?? single!.added,
      started: progress > 0 || started,
      next: nextUp(
        programs: [?program],
        courses: courses,
        topics: topics,
        items: items,
        quizPercents: quizPercents,
      ),
    );
  }

  final all = <Enrolled>[
    for (final p in s.programs)
      if (p.status == 'active' && s.programProgress(p) < 1)
        of(p, null, [
          for (final c in s.courses)
            if (c.programId == p.id && c.status != 'dropped') c,
        ], s.programProgress(p)),
    for (final c in s.courses)
      if (!known.contains(c.programId) &&
          (c.status == 'planned' || c.status == 'doing') &&
          s.courseProgress(c) < 1)
        of(null, c, [c], s.courseProgress(c)),
  ];
  // Dart's sort is not stable, so the original order breaks the last tie.
  final ranked = all.indexed.toList()
    ..sort((a, b) {
      if (a.$2.started != b.$2.started) return a.$2.started ? -1 : 1;
      final day = b.$2.lastDay.compareTo(a.$2.lastDay);
      if (day != 0) return day;
      return a.$1.compareTo(b.$1);
    });
  return [for (final (_, e) in ranked) e];
}

/// Up to [limit] entries taken in turn from each of [lists], so one long
/// list cannot push another out.
List<T> takeInTurn<T>(List<List<T>> lists, int limit) {
  final out = <T>[];
  for (var i = 0; out.length < limit && lists.any((l) => i < l.length); i++) {
    for (final l in lists) {
      if (i < l.length && out.length < limit) out.add(l[i]);
    }
  }
  return out;
}
