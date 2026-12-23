/// The All courses page's one list: every built-in course, and the learner's
/// own and imported programs. Plain functions over rows already read.
library;

import '../db/database.dart';
import 'built_in.dart';
import 'continue_learning.dart';
import 'stats.dart';

/// The category of anything that is not a built-in course.
const ownCategory = 'Your own';

enum Stage {
  notStarted('Not started'),
  inProgress('In progress'),
  done('Done');

  const Stage(this.label);
  final String label;
}

/// One course to show: a [builtIn] course, added as [program] or not yet; the
/// learner's own [program]; or a [course] that belongs to no program.
class CatalogueEntry {
  const CatalogueEntry({
    this.builtIn,
    this.program,
    this.course,
    required this.progress,
    required this.stage,
    this.words = '',
  });
  final BuiltInCourse? builtIn;
  final Program? program;
  final Course? course;

  /// Finished share, 0 to 1.
  final double progress;
  final Stage stage;

  /// More to search in: the names of the courses inside, lower case.
  final String words;

  bool get added => program != null || course != null;
  String get title => builtIn?.title ?? program?.title ?? course!.title;
  String get category => builtIn?.category ?? ownCategory;

  /// The learner's own goal when there is one, else the course's description.
  String get about => switch (program?.goal) {
    final goal? when goal.isNotEmpty => goal,
    _ => builtIn?.about ?? '',
  };

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    return q.isEmpty ||
        '$title\n$about\n${builtIn?.about ?? ''}\n$category\n$words'.toLowerCase().contains(q);
  }
}

/// Everything, in a steady order: the built-in courses as listed, then the
/// learner's own.
List<CatalogueEntry> catalogue(Stats s, List<StudyItem> items) {
  final left = [...s.programs];

  CatalogueEntry added(BuiltInCourse? builtIn, Program? program, Course? course) {
    final courses = course != null ? [course] : s.courses.where((c) => c.programId == program!.id).toList();
    final progress = course != null ? s.courseProgress(course) : s.programProgress(program!);
    final done = progress >= 1 || program?.status == 'done';
    // A dropped course says nothing about its program, as in its progress.
    final live = [
      for (final c in courses)
        if (course != null || c.status != 'dropped') c,
    ];
    final started =
        progress > 0 ||
        live.any((c) => c.status == 'doing') ||
        studyOf(s, items, {for (final c in live) c.id}).started;
    return CatalogueEntry(
      builtIn: builtIn,
      program: program,
      course: course,
      progress: progress,
      stage: done
          ? Stage.done
          : started
          ? Stage.inProgress
          : Stage.notStarted,
      words: [for (final c in courses) c.title].join('\n'),
    );
  }

  final known = {for (final p in s.programs) p.id};
  return [
    for (final b in builtInCourses)
      if (left.indexWhere((p) => p.title.trim().toLowerCase() == b.title.toLowerCase()) case final i
          when i >= 0)
        added(b, left.removeAt(i), null)
      else
        CatalogueEntry(builtIn: b, progress: 0, stage: Stage.notStarted),
    for (final p in left) added(null, p, null),
    for (final c in s.courses)
      if (!known.contains(c.programId)) added(null, null, c),
  ];
}
