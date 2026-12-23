/// Unified suggestion inbox (Part C): nothing applies itself. Rules-based
/// suggestions run locally with AI off; the optional daily AI review runs
/// at most once per day (unless forced) after scrubbing emails, phones and
/// UK postcodes. Every suggestion keeps its origin, source URL and date, and
/// waits for explicit Approve / Reject.
library;

import 'dart:convert';

import 'package:brahma_core/brahma_core.dart' show addDays, newId;
import 'package:drift/drift.dart';

import '../db/database.dart';
import 'book.dart';
import 'built_in.dart';
import 'daily.dart';
import 'pathways.dart';

/// Local setting key storing the day the daily AI review last ran.
const dailyAiLastDayKey = 'vidya.inbox.ai.lastDay';

/// Local setting key storing the day the offline rules last ran.
const dailyRulesLastDayKey = 'vidya.inbox.rules.lastDay';

/// Synced pref marking a suggestion the learner has answered (added or put
/// away). Kept apart from the suggestion's own row: another device that has
/// not synced yet can work the same suggestion out again, and its newer row
/// must not bring back what was already answered.
String answeredKey(String id) => 'vidya.inbox.answered.$id';

/// How an [answeredKey] value starts when the answer was "Not for me"; the
/// title follows, for the list of what was put away.
const _putAway = 'no ';

/// The id under which the built-in course [title] is suggested.
String courseSuggestionId(String title) => 'rule.course.${_keyPart(title)}';

/// Removes emails, UK/German phone numbers, and UK postcodes before sending
/// text to an external AI provider.
String scrubForAi(String text) => text
    .replaceAll(RegExp(r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}'), '[email removed]')
    .replaceAll(RegExp(r'\b[A-Z]{1,2}\d[A-Z\d]?\s*\d[A-Z]{2}\b', caseSensitive: false), '[postcode removed]')
    .replaceAll(RegExp(r'(?<!\w)(?:\+44|0)\s?\d(?:[\s-]?\d){8,10}(?!\w)'), '[phone removed]')
    .replaceAll(RegExp(r'(?<!\w)\+49(?:[\s-]?\d){7,13}(?!\w)'), '[phone removed]');

const _validKinds = {'course', 'review', 'portfolio', 'material', 'news', 'job'};

/// Keyword hints mapping recent `learned` notes to built-in courses when no
/// AI is enabled.
const _noteCourseKeywords = <(String keyword, String courseTitle)>[
  ('germany', 'Working in Germany'),
  ('blue card', 'Working in Germany'),
  ('nuremberg', 'Working in Germany'),
  ('chancenkarte', 'Working in Germany'),
  ('german', 'German for work: first steps'),
  ('budget', 'Finance basics for budget holders'),
  ('variance', 'Finance basics for budget holders'),
  ('accrual', 'Finance basics for budget holders'),
  ('ai agent', 'Working alongside AI agents and new systems'),
  ('prompt injection', 'Working alongside AI agents and new systems'),
  ('pre-mortem', 'Conscious decision-making at work'),
  ('optimism bias', 'Conscious decision-making at work'),
  ('power bi', 'Data skills at work: Excel, Power BI and SQL'),
  ('power automate', 'Workflow automation with Power Automate'),
  ('clinical coding', 'Medical terminology and clinical coding'),
];

const _pathwayTitle = 'Add next pathway course: ';
String _pathwayDetail(CareerPath p) => 'Next stage on Path ${p.id}: ${p.title}.';

String _keyPart(String s) =>
    s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');

/// A course by its own name; anything else by the suggestion's title.
String _plainTitle(SuggestionRow r) =>
    r.kind == 'course' && r.actionPayload.isNotEmpty ? r.actionPayload : r.title;

extension SuggestionInbox on LearningBook {
  /// Pending suggestions, newest first. Leaves out any already answered on
  /// another device, courses the learner has added since, and the next stage
  /// of a pathway no longer followed.
  Future<List<SuggestionRow>> pendingSuggestions() async {
    final rows =
        await (db.select(db.learnSuggestions)
              ..where((r) => r.deleted.not() & r.status.equals('pending'))
              ..orderBy([(r) => OrderingTerm.desc(r.updated), (r) => OrderingTerm.desc(r.created)]))
            .get();
    if (rows.isEmpty) return rows;
    final answered = await _answered();
    final path = await chosenPath();
    bool leftPath(SuggestionRow r) =>
        r.title.startsWith(_pathwayTitle) && (path == null || r.detail != _pathwayDetail(path));
    final added = {
      for (final p in await (db.select(db.learnPrograms)..where((p) => p.deleted.not())).get())
        p.title.trim().toLowerCase(),
    };
    return [
      for (final r in rows)
        if (!answered.contains(r.id) &&
            !leftPath(r) &&
            !(r.kind == 'course' && added.contains(r.actionPayload.trim().toLowerCase())))
          r,
    ];
  }

  Future<Set<String>> _answered() async {
    final prefix = answeredKey('');
    final rows = await (db.select(db.prefs)..where((p) => p.deleted.not() & p.id.like('$prefix%'))).get();
    return {for (final r in rows) r.id.substring(prefix.length)};
  }

  Future<void> _setAnswered(String id, {String? putAway}) => save(
    db.prefs,
    PrefsCompanion.insert(
      id: answeredKey(id),
      value: putAway == null ? 'yes' : '$_putAway$putAway',
      deleted: const Value(false),
    ),
    answeredKey(id),
  );

  /// What the learner put away with "Not for me", by title: ids of
  /// suggestions and of course picks.
  Future<List<({String id, String title})>> putAway() async {
    final prefix = answeredKey('');
    final out = <String, String>{};
    for (final r in await (db.select(
      db.learnSuggestions,
    )..where((r) => r.deleted.not() & r.status.equals('rejected'))).get()) {
      out[r.id] = _plainTitle(r);
    }
    for (final p in await (db.select(
      db.prefs,
    )..where((p) => p.deleted.not() & p.id.like('$prefix%'))).get()) {
      final id = p.id.substring(prefix.length);
      if (p.value.startsWith(_putAway)) out[id] = p.value.substring(_putAway.length);
    }
    return [for (final MapEntry(:key, :value) in out.entries) (id: key, title: value)]
      ..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
  }

  /// Puts the course pick [id] away for good, and the daily check's
  /// suggestion of the same course with it.
  Future<void> putAwayPick(String id, String title, {required String now}) => db.transaction(() async {
    final row = await (db.select(db.learnSuggestions)..where((r) => r.id.equals(id))).getSingleOrNull();
    if (row != null && !row.deleted) {
      await save(db.learnSuggestions, row.copyWith(status: 'rejected', updated: now), id);
    }
    await _setAnswered(id, putAway: title);
  });

  /// Undoes "Not for me": [id] may be suggested again.
  Future<void> bringBack(String id, {required String now}) => db.transaction(() async {
    final row = await (db.select(db.learnSuggestions)..where((r) => r.id.equals(id))).getSingleOrNull();
    if (row != null && !row.deleted && row.status == 'rejected') {
      await save(db.learnSuggestions, row.copyWith(status: 'pending', updated: now), id);
    }
    final key = answeredKey(id);
    final pref = await (db.select(db.prefs)..where((p) => p.id.equals(key))).getSingleOrNull();
    if (pref != null) await save(db.prefs, pref.copyWith(deleted: true), key);
  });

  /// Gives answers from before 0.14.0 a record of their own, so another
  /// device's daily check cannot undo them. Runs at start, before a sync.
  Future<void> recordOldAnswers() async {
    final answered = await _answered();
    final rows = await (db.select(
      db.learnSuggestions,
    )..where((r) => r.origin.equals('rules') & r.status.equals('pending').not())).get();
    for (final r in rows) {
      if (answered.add(r.id)) {
        await _setAnswered(r.id, putAway: r.status == 'rejected' ? _plainTitle(r) : null);
      }
    }
  }

  /// Generates local rules-based suggestions (works 100% with AI off).
  /// Deterministic IDs ensure rejected or already-pending items never reappear.
  Future<int> refreshRuleSuggestions({required String today, required String now}) async {
    final s = await stats(today);
    await recordOldAnswers();
    final rows = await db.select(db.learnSuggestions).get();
    final answered = await _answered();
    final existing = {for (final r in rows) r.id, ...answered};
    final addedPrograms = {
      for (final p in s.programs)
        if (!p.deleted) p.title.trim().toLowerCase(),
    };
    final builtInTitles = {for (final b in builtInCourses) b.title};
    var added = 0;

    Future<void> addOnce({
      required String id,
      required String kind,
      required String title,
      required String detail,
      String actionPayload = '',
    }) async {
      if (existing.contains(id)) return;
      await save(
        db.learnSuggestions,
        LearnSuggestionsCompanion.insert(
          id: id,
          kind: kind,
          title: title,
          detail: Value(detail),
          sourceDate: Value(today),
          origin: const Value('rules'),
          status: const Value('pending'),
          actionPayload: Value(actionPayload),
          created: now,
          updated: now,
        ),
        id,
      );
      existing.add(id);
      added++;
    }

    // 1. Next unadded course on the chosen career pathway.
    final path = await chosenPath();
    if (path != null) {
      for (final title in path.courses) {
        // One put away does not hold back the courses after it.
        final id = courseSuggestionId(title);
        if (!addedPrograms.contains(title.toLowerCase()) &&
            builtInTitles.contains(title) &&
            !answered.contains(id)) {
          final detail = _pathwayDetail(path);
          // Suggested before, for another pathway or from a note.
          final waiting = rows.where((r) => r.id == id && !r.deleted && r.status == 'pending').firstOrNull;
          if (waiting != null && waiting.detail != detail) {
            await save(
              db.learnSuggestions,
              waiting.copyWith(title: '$_pathwayTitle$title', detail: detail, updated: now),
              id,
            );
            added++;
          }
          await addOnce(
            id: id,
            kind: 'course',
            title: '$_pathwayTitle$title',
            detail: detail,
            actionPayload: title,
          );
          break;
        }
      }
    }

    // 2. Weak quizzes (<70% best score) from the last 14 days.
    final cutoff = addDays(today, -14);
    final recentWeakIds = {
      for (final a in s.assessments)
        if (!a.deleted && a.topicId != null && a.day.compareTo(cutoff) >= 0) a.topicId!,
    };
    for (final w in weakTopics(s).where((w) => recentWeakIds.contains(w.topic.id)).take(3)) {
      await addOnce(
        id: 'rule.review.${_keyPart(w.topic.id)}',
        kind: 'review',
        title: 'Revisit quiz: ${w.topic.title}',
        detail: 'Best score so far is ${w.percent}%. A quick retry locks it in.',
        actionPayload: w.topic.id,
      );
    }

    // 3. Recent `learned` notes matching unadded built-in course topics.
    final noteText = [
      for (final n in s.notes)
        if (!n.deleted && isLearnedNote(n) && n.created.compareTo(cutoff) >= 0)
          '${n.title} ${n.body}'.toLowerCase(),
    ].join('\n');
    for (final (keyword, courseTitle) in _noteCourseKeywords) {
      if (noteText.contains(keyword) &&
          builtInTitles.contains(courseTitle) &&
          !addedPrograms.contains(courseTitle.toLowerCase())) {
        await addOnce(
          id: courseSuggestionId(courseTitle),
          kind: 'course',
          title: 'Explore: $courseTitle',
          detail: 'Suggested from your recent notes mentioning "$keyword".',
          actionPayload: courseTitle,
        );
      }
    }

    return added;
  }

  /// Runs [refreshRuleSuggestions] the first time it is asked each day.
  /// Returns how many were added.
  Future<int> refreshRulesDaily({required String today, required String now}) async {
    if (await db.localSetting(dailyRulesLastDayKey) == today) return 0;
    final added = await refreshRuleSuggestions(today: today, now: now);
    await db.setLocalSetting(dailyRulesLastDayKey, today);
    return added;
  }

  /// Runs the optional daily AI review once per day (unless [force] is true).
  /// Scrubs personal details before sending notes to [ask], and inserts every
  /// returned suggestion as `pending` (nothing ever auto-applies).
  Future<({bool ran, int added})> runDailyAiReview(
    Future<String> Function(String system, String prompt) ask, {
    required String today,
    required String now,
    bool force = false,
  }) async {
    if (!force && await db.localSetting(dailyAiLastDayKey) == today) {
      return (ran: false, added: 0);
    }
    final s = await stats(today);
    final cutoff = addDays(today, -14);
    final recentNotes = [
      for (final n in s.notes)
        if (!n.deleted && n.created.compareTo(cutoff) >= 0)
          '- (${n.created}) ${scrubForAi(n.title)}: ${scrubForAi(n.body.length > 300 ? n.body.substring(0, 300) : n.body)}',
    ].take(20);
    final path = await chosenPath();
    final doneCourses = [
      for (final c in s.courses)
        if (!c.deleted && c.status == 'done') c.title,
    ].take(20);
    const system =
        'You review a learner\'s recent study notes and suggest concrete next steps: courses, '
        'reading materials, news to check, job leads, or portfolio wording edits. '
        'Never invent personal facts or URLs. Use empty sourceUrl if you have no verified link.\n\n'
        'Reply with ONE JSON object only:\n'
        '{"suggestions":[{"kind":"course|review|portfolio|material|news|job",'
        '"title":"short title","detail":"plain-English reason",'
        '"sourceUrl":"https://... or empty","sourceDate":"yyyy-MM-dd",'
        '"beforeText":"","afterText":""}]}';
    final prompt =
        'Date: $today\n'
        'Pathway: ${path == null ? 'none' : 'Path ${path.id}: ${path.title}'}\n'
        'Finished courses: ${doneCourses.isEmpty ? 'none' : doneCourses.join('; ')}\n'
        'Recent notes:\n${recentNotes.isEmpty ? '(none yet)' : recentNotes.join('\n')}';

    final reply = await ask(system, prompt);
    final parsed = _parseAiSuggestions(reply);
    final existingTitles = {
      for (final r in await db.select(db.learnSuggestions).get()) r.title.trim().toLowerCase(),
    };
    var added = 0;
    for (final item in parsed) {
      final key = item.title.trim().toLowerCase();
      if (key.isEmpty || !existingTitles.add(key)) continue;
      final id = 'ai.$today.${newId()}';
      await save(
        db.learnSuggestions,
        LearnSuggestionsCompanion.insert(
          id: id,
          kind: _validKinds.contains(item.kind) ? item.kind : 'material',
          title: item.title.trim(),
          detail: Value(item.detail.trim()),
          beforeText: Value(item.beforeText.trim()),
          afterText: Value(item.afterText.trim()),
          sourceUrl: Value(_httpsOrEmpty(item.sourceUrl)),
          sourceDate: Value(item.sourceDate.trim().isNotEmpty ? item.sourceDate.trim() : today),
          origin: const Value('ai'),
          status: const Value('pending'),
          created: now,
          updated: now,
        ),
        id,
      );
      added++;
    }
    await db.setLocalSetting(dailyAiLastDayKey, today);
    return (ran: true, added: added);
  }

  /// Approves a pending suggestion. Portfolio suggestions add a portfolio item;
  /// material/news/job suggestions save a note tagged `inbox` with source link
  /// and date; course/review suggestions mark approved (and return the row so
  /// the UI can offer opening or adding the built-in course).
  Future<SuggestionRow?> approveSuggestion(String id, {required String today, required String now}) =>
      db.transaction(() async {
        final row = await (db.select(db.learnSuggestions)..where((r) => r.id.equals(id))).getSingleOrNull();
        if (row == null || row.deleted || row.status != 'pending') return null;
        if (row.kind == 'portfolio') {
          await addPortfolio(
            row.title,
            today: today,
            url: row.sourceUrl,
            summary: row.afterText.isNotEmpty ? row.afterText : row.detail,
          );
        } else if (row.kind == 'material' || row.kind == 'news' || row.kind == 'job') {
          final body = StringBuffer(row.detail.trim());
          if (row.sourceUrl.isNotEmpty) {
            if (body.isNotEmpty) body.write('\n\n');
            body.write('Source: ${row.sourceUrl}');
          }
          if (row.sourceDate.isNotEmpty) {
            if (body.isNotEmpty) body.write('\n');
            body.write('Date: ${row.sourceDate}');
          }
          await saveNote(row.title, body.toString(), 'inbox, ${row.kind}', today: today);
        }
        await save(db.learnSuggestions, row.copyWith(status: 'approved', updated: now), row.id);
        await _setAnswered(row.id);
        return row;
      });

  /// Marks a pending suggestion rejected so it does not reappear.
  Future<void> rejectSuggestion(String id, {required String now}) async {
    final row = await (db.select(db.learnSuggestions)..where((r) => r.id.equals(id))).getSingleOrNull();
    if (row == null || row.deleted) return;
    await db.transaction(() async {
      await save(db.learnSuggestions, row.copyWith(status: 'rejected', updated: now), row.id);
      await _setAnswered(row.id, putAway: _plainTitle(row));
    });
  }
}

typedef _AiSuggestion = ({
  String kind,
  String title,
  String detail,
  String sourceUrl,
  String sourceDate,
  String beforeText,
  String afterText,
});

List<_AiSuggestion> _parseAiSuggestions(String raw) {
  final start = raw.indexOf('{');
  final end = raw.lastIndexOf('}');
  if (start < 0 || end <= start) return const [];
  try {
    final obj = jsonDecode(raw.substring(start, end + 1));
    if (obj is! Map || obj['suggestions'] is! List) return const [];
    String str(Object? v) => v is String ? v : '';
    return [
      for (final x in (obj['suggestions'] as List).take(20))
        if (x is Map && str(x['title']).trim().isNotEmpty)
          (
            kind: str(x['kind']).trim().toLowerCase(),
            title: str(x['title']),
            detail: str(x['detail']),
            sourceUrl: str(x['sourceUrl']),
            sourceDate: str(x['sourceDate']),
            beforeText: str(x['beforeText']),
            afterText: str(x['afterText']),
          ),
    ];
  } on FormatException {
    return const [];
  }
}

String _httpsOrEmpty(String url) {
  final u = url.trim();
  return u.startsWith('https://') ? u : '';
}
