/// A detailed course for a job in the career file: the plan request Vidya
/// fills in from the program's criteria (the person specification Udyoga
/// sent) and how the learner's work covers each one, for the AI to write a
/// format 4 course aimed at the gaps. Nothing is sent until the learner
/// chooses to.
library;

import 'curriculum.dart';
import 'readiness.dart';

/// How a learner says they learn best, for the setup questions.
const learnStyles = ['Reading', 'Videos', 'Doing practice tasks', 'A mix'];

/// The plan request for a detailed course for the job [program], from its
/// [readiness]: every criterion with its id, and where the learner stands
/// on each, weakest first.
PlanRequest jobCourseRequest(String program, Readiness readiness, {String hours = ''}) {
  String line(ReadinessRow r) =>
      '- ${r.criterion.ref.isEmpty ? '' : '${r.criterion.ref}: '}${r.criterion.body}'
      ' (${r.essential ? 'essential' : 'desirable'})';
  final rows = [...readiness.rows]..sort((a, b) => a.rank.compareTo(b.rank));
  return (
    goal: 'A detailed course for the job "$program", aimed at my gaps',
    source: rows.isEmpty
        ? 'use what you know about this job'
        : 'The job\'s person specification:\n${[for (final r in readiness.rows) line(r)].join('\n')}',
    level: rows.isEmpty
        ? ''
        : 'Per criterion: ${[for (final r in rows) '${r.criterion.ref.isEmpty ? r.criterion.body : r.criterion.ref} ${r.status.label.toLowerCase()}'].join('; ')}',
    hours: hours,
    deadline: '',
    other:
        'Use the program title exactly: "$program", and the criteria ids above. Make it a detailed course: '
        'a program overview, and lessons with outcomes, full notes, key terms, a worked example from the job '
        'and free references from official sources. Spend the most time on missing and weak criteria.',
    learnStyle: '',
    holds: '',
  );
}
