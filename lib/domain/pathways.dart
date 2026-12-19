/// Career pathways: the routes the built-in course "Future-proof career
/// roadmap" suggests, each an ordered list of built-in courses. The learner
/// picks one; Home and the Pathway page show it as a route of stages. Plain
/// rules over rows; nothing here writes. A test checks every route against
/// the roadmap's own tables, so the two cannot drift apart.
library;

import 'package:drift/drift.dart';

import '../db/database.dart';
import 'book.dart';

class CareerPath {
  const CareerPath(this.id, this.title, this.courses);

  /// The letter the roadmap gives it: A to G.
  final String id;
  final String title;

  /// Exact built-in course titles, in the roadmap's order.
  final List<String> courses;
}

const careerPaths = <CareerPath>[
  CareerPath('A', 'Digital trainer or systems analyst', [
    'NHS and HSC digital roles',
    'EPR systems and becoming a digital trainer',
    'Data protection, information governance and cyber awareness',
    'IT service management and business analysis',
    'AI at work, safely',
    'Working alongside AI agents and new systems',
    'Confidence, presence and influence',
    'NHS interview skills',
  ]),
  CareerPath('B', 'Data or business intelligence analyst', [
    'Data skills at work: Excel, Power BI and SQL',
    'Workflow automation with Power Automate',
    'Data protection, information governance and cyber awareness',
    'AI at work, safely',
    'Working alongside AI agents and new systems',
    'Quality improvement and Lean',
    'Conscious decision-making at work',
    'NHS interview skills',
  ]),
  CareerPath('C', 'Project support or PMO', [
    'Project coordinator and administrator',
    'PRINCE2 and project qualifications',
    'Corporate essentials and workplace awareness',
    'Finance basics for budget holders',
    'Data skills at work: Excel, Power BI and SQL',
    'Confidence, presence and influence',
    'NHS interview skills',
  ]),
  CareerPath('D', 'Service improvement or business analysis', [
    'Quality improvement and Lean',
    'Data skills at work: Excel, Power BI and SQL',
    'IT service management and business analysis',
    'Workflow automation with Power Automate',
    'Conscious decision-making at work',
    'Reading where money and jobs are going',
    'NHS leadership',
    'NHS interview skills',
  ]),
  CareerPath('E', 'Procurement or ERP', [
    'ERP and procurement',
    'Finance basics for budget holders',
    'Data protection, information governance and cyber awareness',
    'Data skills at work: Excel, Power BI and SQL',
    'Corporate essentials and workplace awareness',
    'Thriving in different workplaces',
    'NHS interview skills',
  ]),
  CareerPath('F', 'Team leader or supervisor', [
    'Team leader and line manager',
    'NHS leadership',
    "Service users' rights and care",
    'Corporate essentials and workplace awareness',
    'Finance basics for budget holders',
    'Confidence, presence and influence',
    'Thriving in different workplaces',
    'Quality improvement and Lean',
    'NHS interview skills',
  ]),
  CareerPath('G', 'Moving to work in Germany', [
    'Conscious decision-making at work',
    'Reading where money and jobs are going',
    'Working in Germany',
    'German for work: first steps',
    'Thriving in different workplaces',
    'Networking and personal brand',
    'Confidence, presence and influence',
  ]),
];

/// Device-only setting: the id of the path the learner follows, '' for none.
const chosenPathKey = 'vidya.pathway';

CareerPath? pathById(String? id) => careerPaths.where((p) => p.id == id).firstOrNull;

enum StageState {
  /// Finished: its program is done, or every topic in it is.
  done,

  /// Added and under way.
  doing,

  /// Not added yet, and the first such stage after the finished ones.
  next,

  /// Not added yet, later on the route. Still open to add: stages show the
  /// suggested order, they never lock learning away.
  later,
}

typedef Stage = ({String title, StageState state, double progress, Program? program});

/// Each stage of [path] with its state. A course counts as added when a
/// live program has its exact title (built-in modules merge into one program
/// by title). [progressOf] gives a program's finished share, 0 to 1.
List<Stage> pathStages(CareerPath path, List<Program> programs, double Function(Program) progressOf) {
  final byTitle = {
    for (final p in programs)
      if (!p.deleted) p.title: p,
  };
  var nextGiven = false;
  return [
    for (final title in path.courses)
      () {
        final p = byTitle[title];
        if (p == null) {
          final state = nextGiven ? StageState.later : StageState.next;
          nextGiven = true;
          return (title: title, state: state, progress: 0.0, program: null);
        }
        final share = p.status == 'done' ? 1.0 : progressOf(p);
        return (
          title: title,
          state: share >= 1 ? StageState.done : StageState.doing,
          progress: share,
          program: p,
        );
      }(),
  ];
}

/// One line for Home: where the learner stands on the route.
String pathSummary(List<Stage> stages) {
  final done = stages.where((s) => s.state == StageState.done).length;
  if (done == stages.length) return 'Route complete: all ${stages.length} stages done.';
  final current =
      stages.where((s) => s.state == StageState.doing).firstOrNull ??
      stages.firstWhere((s) => s.state != StageState.done);
  return 'Stage ${stages.indexOf(current) + 1} of ${stages.length}: ${current.title}';
}

/// The chosen path syncs with the learner's other devices.
extension Pathways on LearningBook {
  Future<CareerPath?> chosenPath() async {
    final row = await (db.select(db.prefs)..where((p) => p.id.equals(chosenPathKey))).getSingleOrNull();
    return row == null || row.deleted ? null : pathById(row.value);
  }

  /// Follows [path], or none when null.
  Future<void> setChosenPath(CareerPath? path) => save(
    db.prefs,
    PrefsCompanion.insert(id: chosenPathKey, value: path?.id ?? '', deleted: Value(path == null)),
    chosenPathKey,
  );
}
