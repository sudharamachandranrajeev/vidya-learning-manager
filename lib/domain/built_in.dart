/// Detailed courses that ship with Vidya: plans in format 4 under
/// assets/plans, one file per module. Adding one imports its modules in
/// order; they merge by program title into one program, and adding it again
/// later updates it (notes the learner edited are kept).
library;

import 'curriculum.dart';

class BuiltInCourse {
  const BuiltInCourse({required this.title, required this.about, required this.modules});

  final String title;

  /// One line: who it is for and how long it takes.
  final String about;

  /// Asset paths of its modules, in order.
  final List<String> modules;
}

const builtInCourses = <BuiltInCourse>[
  BuiltInCourse(
    title: 'NHS administrator (Band 2 to 4)',
    about: 'How the NHS works, its values, and handling information safely. Free sources first.',
    modules: [
      'assets/plans/nhs-admin/module-1.json',
      'assets/plans/nhs-admin/module-2.json',
      'assets/plans/nhs-admin/module-3.json',
    ],
  ),
];

/// Reads and checks every module of [course] before anything is imported,
/// so a broken file adds nothing.
Future<List<CurriculumPlan>> loadBuiltIn(
  BuiltInCourse course,
  Future<String> Function(String asset) read,
) async => [for (final m in course.modules) parseCurriculum(await read(m))];
