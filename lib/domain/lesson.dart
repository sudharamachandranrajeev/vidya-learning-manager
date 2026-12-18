/// Detailed courses (plan format 4): a program's overview of the job it is
/// for, each topic's lesson parts (outcomes, key terms, a worked example)
/// and the facts about each reference (the section to read, its cost and
/// the day its link was checked). Kept in synced prefs, like a framework,
/// so no database change: the topic's notes stay in its own note.
library;

import 'dart:convert';

import 'package:drift/drift.dart';

import '../db/database.dart';
import 'book.dart';
import 'resources.dart' show Access;

const _maxLine = 1000, _maxText = 40000, _maxList = 40;

String _str(Object? v, int max) {
  if (v is! String && v is! num) return '';
  final s = '$v'.trim();
  return s.length > max ? s.substring(0, max) : s;
}

List<String> _lines(Object? v) => [
  for (final x in v is List ? v.take(_maxList) : const [])
    if (_str(x, _maxLine) case final s when s.isNotEmpty) s,
];

/// A term and what it means.
typedef KeyTerm = ({String term, String meaning});

/// The parts of a lesson beside its notes: what the learner can do after
/// it, the words it uses and a worked example from the job. [ai] says the
/// material was written by an AI, to be checked against its references.
class Lesson {
  const Lesson({this.outcomes = const [], this.keyTerms = const [], this.example = '', this.ai = false});

  final List<String> outcomes;
  final List<KeyTerm> keyTerms;

  /// Markdown.
  final String example;
  final bool ai;

  bool get isEmpty => outcomes.isEmpty && keyTerms.isEmpty && example.isEmpty;

  /// From a plan topic (or a saved lesson); null when it has none of the
  /// parts.
  static Lesson? fromJson(Object? j) {
    if (j is! Map) return null;
    final terms = <KeyTerm>[];
    for (final k in j['keyTerms'] is List ? (j['keyTerms'] as List).take(_maxList) : const []) {
      if (k is! Map) continue;
      final term = _str(k['term'], 200);
      final m = _str(k['meaning'], _maxLine);
      final meaning = m.isNotEmpty ? m : _str(k['definition'], _maxLine);
      if (term.isNotEmpty && meaning.isNotEmpty) terms.add((term: term, meaning: meaning));
    }
    final l = Lesson(
      outcomes: _lines(j['outcomes']),
      keyTerms: terms,
      example: _str(j['example'], _maxText),
      ai: j['ai'] == true,
    );
    return l.isEmpty ? null : l;
  }

  static Lesson? decode(String s) {
    if (s.isEmpty) return null;
    try {
      return fromJson(jsonDecode(s));
    } on FormatException {
      return null;
    }
  }

  Map<String, Object> toJson() => {
    if (outcomes.isNotEmpty) 'outcomes': outcomes,
    if (keyTerms.isNotEmpty)
      'keyTerms': [
        for (final k in keyTerms) {'term': k.term, 'meaning': k.meaning},
      ],
    if (example.isNotEmpty) 'example': example,
    if (ai) 'ai': true,
  };

  String encode() => jsonEncode(toJson());
}

/// What a course for a job says about the job: who it is for, the person
/// specification points it covers, where to start, the hours and the
/// weekly schedule, and the training the job expects once you have it.
class ProgramOverview {
  const ProgramOverview({
    this.job = '',
    this.personSpec = const [],
    this.entryLevel = '',
    this.hours = 0,
    this.schedule = '',
    this.afterJob = '',
    this.ai = false,
  });

  final String job, entryLevel;
  final List<String> personSpec;
  final int hours;

  /// Markdown.
  final String schedule, afterJob;
  final bool ai;

  bool get isEmpty =>
      job.isEmpty &&
      personSpec.isEmpty &&
      entryLevel.isEmpty &&
      hours == 0 &&
      schedule.isEmpty &&
      afterJob.isEmpty;

  static ProgramOverview? fromJson(Object? j) {
    if (j is! Map) return null;
    final h = j['hours'];
    final o = ProgramOverview(
      job: _str(j['job'], 200),
      personSpec: _lines(j['personSpec']),
      entryLevel: _str(j['entryLevel'], _maxLine),
      hours: (h is num ? h.round() : int.tryParse('${h ?? ''}') ?? 0).clamp(0, 5000),
      schedule: _str(j['schedule'], _maxText),
      afterJob: _str(j['afterJob'], _maxText),
      ai: j['ai'] == true,
    );
    return o.isEmpty ? null : o;
  }

  static ProgramOverview? decode(String s) {
    if (s.isEmpty) return null;
    try {
      return fromJson(jsonDecode(s));
    } on FormatException {
      return null;
    }
  }

  Map<String, Object> toJson() => {
    if (job.isNotEmpty) 'job': job,
    if (personSpec.isNotEmpty) 'personSpec': personSpec,
    if (entryLevel.isNotEmpty) 'entryLevel': entryLevel,
    if (hours > 0) 'hours': hours,
    if (schedule.isNotEmpty) 'schedule': schedule,
    if (afterJob.isNotEmpty) 'afterJob': afterJob,
    if (ai) 'ai': true,
  };

  String encode() => jsonEncode(toJson());
}

/// The line shown with material an AI wrote.
const aiCheckLine = 'Written by AI: check it against the reference.';

/// Hosts whose pages count as official or authoritative sources for
/// courses. A reference from anywhere else shows "Unchecked source".
const checkedLibrary = {
  'england.nhs.uk',
  'nhs.uk',
  'e-lfh.org.uk',
  'learninghub.nhs.uk',
  'skillsforhealth.org.uk',
  'nhsemployers.org',
  'gov.uk',
  'legislation.gov.uk',
  'ico.org.uk',
  'cqc.org.uk',
  'hscni.net',
  'digital.nhs.uk',
  'dsptoolkit.nhs.uk',
  'digital-transformation.hee.nhs.uk',
  'hee.nhs.uk',
  'leadershipacademy.nhs.uk',
  'learn.microsoft.com',
  'bcs.org',
  'axelos.com',
  'peoplecert.org',
  'apm.org.uk',
  'highwaycodeuk.co.uk',
  'kingsfund.org.uk',
  'nuffieldtrust.org.uk',
  'open.edu',
};

/// Whether [url]'s host is in [checkedLibrary] (or a subdomain of one).
bool isLibrarySource(String url) {
  final host = Uri.tryParse(url.trim())?.host.toLowerCase() ?? '';
  if (host.isEmpty) return false;
  return checkedLibrary.any((h) => host == h || host.endsWith('.$h'));
}

/// A reference's cost from a plan: "free", "free (account needed)", a price
/// such as "£150", or a short paid label such as "$434 exam" or "see CIPS page".
/// Returns the item extras to keep: `access` (free or paid) and `price`, the
/// text shown after the Free or Paid label.
Map<String, String> costExtras(Object? cost) {
  final c = _str(cost, 40);
  final lower = c.toLowerCase();
  if (c.isEmpty) return const {};
  if (lower == 'free') return {'access': Access.free.key};
  if (lower.startsWith('free (')) return {'access': Access.free.key, 'price': c.substring(5)};
  if (RegExp(r'^£\s?\d[\d,]*(\.\d{1,2})?$').hasMatch(c)) {
    return {'access': Access.paid.key, 'price': c.replaceAll(' ', '')};
  }
  if (lower.startsWith('paid')) {
    final rest = c.substring(4).replaceFirst(RegExp(r'^[\s;:,.-]+'), '');
    return {'access': Access.paid.key, if (rest.isNotEmpty) 'price': rest};
  }
  if (lower.startsWith('see ') || RegExp(r'[£$€]\s?\d').hasMatch(c)) {
    return {'access': Access.paid.key, 'price': c};
  }
  return const {};
}

/// The synced pref holding a topic's lesson parts.
String lessonKey(String topicId) => 'vidya.lesson.$topicId';

/// The synced pref holding a program's overview.
String overviewKey(String programId) => 'vidya.overview.$programId';

extension LessonBook on LearningBook {
  Future<String> _pref(String key) async {
    final row = await (db.select(db.prefs)..where((p) => p.id.equals(key))).getSingleOrNull();
    return row == null || row.deleted ? '' : row.value;
  }

  Future<void> _setPref(String key, String value) async {
    if (await _pref(key) == value) return;
    await save(db.prefs, PrefsCompanion.insert(id: key, value: value, deleted: const Value(false)), key);
  }

  Future<Lesson?> lesson(String topicId) async => Lesson.decode(await _pref(lessonKey(topicId)));

  /// Saves the lesson parts a plan sent for a topic (the plan owns them).
  Future<void> saveLesson(String topicId, Lesson l) => _setPref(lessonKey(topicId), l.encode());

  Future<ProgramOverview?> overview(String programId) async =>
      ProgramOverview.decode(await _pref(overviewKey(programId)));

  Future<void> saveOverview(String programId, ProgramOverview o) =>
      _setPref(overviewKey(programId), o.encode());
}
