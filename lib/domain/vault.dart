/// Shared learning vault (Part C): imports notes from `bridge_learning_notes`
/// or `shared-learning-notes.json` without duplicates, exports own notes as
/// one Markdown file each with YAML frontmatter, and exchanges compact daily
/// "Today" summaries through `bridge_today_summary`.
library;

import 'dart:convert';
import 'dart:io';

import 'package:brahma_core/brahma_core.dart';
import 'package:drift/drift.dart';

import '../db/database.dart';
import 'book.dart';
import 'daily.dart';
import 'study_items.dart' show isPlanNote;

/// Another app's daily summary card from `bridge_today_summary`.
typedef OtherAppToday = ({String source, String day, TodaySummary summary, String updated});

extension LearningVault on LearningBook {
  /// Imports [notes] into `learn_notes`, skipping any note whose title+source
  /// tag (or title+day) already exists. Preserves the `learned` tag and adds
  /// `from-<source>` when [SharedLearningNote.source] is set.
  Future<int> importSharedNotes(List<SharedLearningNote> notes, {required String today}) =>
      db.transaction(() async {
        final existing = await (db.select(db.learnNotes)..where((n) => n.deleted.not())).get();
        final byTitleDay = {for (final n in existing) '${n.created}|${n.title.trim().toLowerCase()}'};
        final byTitleSource = <String>{};
        for (final n in existing) {
          for (final t in n.tags.split(',')) {
            final tag = t.trim().toLowerCase();
            if (tag.startsWith('from-')) byTitleSource.add('$tag|${n.title.trim().toLowerCase()}');
          }
        }
        var added = 0;
        for (final note in notes) {
          final title = note.title.trim();
          if (title.isEmpty) continue;
          final day = note.day.trim().isNotEmpty ? note.day.trim() : today;
          final src = note.source.trim().toLowerCase();
          final srcTag = src.isEmpty ? '' : 'from-$src';
          final keyDay = '$day|${title.toLowerCase()}';
          final keySrc = srcTag.isEmpty ? '' : '$srcTag|${title.toLowerCase()}';
          if (byTitleDay.contains(keyDay) || (keySrc.isNotEmpty && byTitleSource.contains(keySrc))) {
            continue;
          }
          final tags = <String>{
            for (final t in note.tags)
              if (t.trim().isNotEmpty) t.trim().toLowerCase(),
            if (srcTag.isNotEmpty) srcTag,
          };
          final body = StringBuffer(note.body.trim());
          if (note.url.trim().isNotEmpty && !body.toString().contains(note.url.trim())) {
            if (body.isNotEmpty) body.write('\n\n');
            body.write('Source: ${note.url.trim()}');
          }
          await saveNote(title, body.toString(), tags.join(', '), today: day);
          byTitleDay.add(keyDay);
          if (keySrc.isNotEmpty) byTitleSource.add(keySrc);
          added++;
        }
        return added;
      });

  /// Reads non-deleted rows from `bridge_learning_notes` and merges any new
  /// ones into `learn_notes`. Returns how many notes were added.
  Future<int> importBridgeNotes({required String today}) async {
    final rows = await (db.select(db.bridgeLearningNotes)..where((r) => r.deleted.not())).get();
    if (rows.isEmpty) return 0;
    final notes = <SharedLearningNote>[
      for (final r in rows)
        SharedLearningNote(
          id: r.id,
          source: r.source,
          day: r.day,
          title: r.title,
          body: r.body,
          tags: _decodeTags(r.tags),
          url: r.url,
          updated: r.updated,
        ),
    ];
    return importSharedNotes(notes, today: today);
  }

  /// Writes every non-deleted, non-plan note as one `.md` file inside [folder]
  /// (`YYYY-MM-DD-slug.md`, collision-safe) with YAML frontmatter.
  /// Returns how many files were written.
  Future<int> exportVaultMarkdown(Directory folder) async {
    await folder.create(recursive: true);
    final rows = await (db.select(db.learnNotes)..where((n) => n.deleted.not())).get();
    final own = rows.where((n) => !isPlanNote(n)).toList()..sort((a, b) => a.created.compareTo(b.created));
    final used = <String>{};
    var count = 0;
    for (final n in own) {
      final date = n.created.length >= 10 ? n.created.substring(0, 10) : 'undated';
      final slug = _slug(n.title);
      var name = '$date-$slug';
      var i = 2;
      while (!used.add(name.toLowerCase())) {
        name = '$date-$slug-$i';
        i++;
      }
      final tags = [
        for (final t in n.tags.split(','))
          if (t.trim().isNotEmpty) t.trim(),
      ];
      final b = StringBuffer()
        ..writeln('---')
        ..writeln('title: "${_yamlEscape(n.title)}"')
        ..writeln('date: $date')
        ..writeln('updated: ${n.updated}')
        ..writeln('tags: [${tags.map((t) => '"${_yamlEscape(t)}"').join(', ')}]')
        ..writeln('---')
        ..writeln()
        ..writeln('# ${n.title}');
      if (n.body.trim().isNotEmpty) {
        b
          ..writeln()
          ..writeln(n.body.trim());
      }
      final file = File('${folder.path}${Platform.pathSeparator}$name.md');
      await file.writeAsString('${b.toString().trimRight()}\n');
      count++;
    }
    return count;
  }

  /// Publishes Vidya's compact [TodaySummary] to `bridge_today_summary`
  /// (`id = 'vidya'`), skipping the write when nothing changed.
  Future<void> publishTodaySummary({required String today, required String now}) async {
    final s = await stats(today);
    final pendingInbox = (await (db.select(
      db.learnSuggestions,
    )..where((r) => r.deleted.not() & r.status.equals('pending'))).get()).length;
    final learnedToday = learnedOn(s.notes, today).length;
    final weak = weakTopics(s);
    final items = <TodayItem>[
      (
        label: learnedToday > 0 ? 'Daily check-in done ($learnedToday logged)' : 'Daily check-in waiting',
        detail: learnedToday > 0 ? 'Saved to your vault' : 'Add one line on what you learned today',
        urgent: false,
      ),
      if (weak.isNotEmpty)
        (
          label: 'Retake weak quiz: ${weak.first.topic.title}',
          detail: 'Best score ${weak.first.percent}%',
          urgent: true,
        ),
      if (pendingInbox > 0)
        (
          label: '$pendingInbox suggestion${pendingInbox == 1 ? '' : 's'} waiting in Inbox',
          detail: 'Review and approve or reject',
          urgent: false,
        ),
    ];
    final openQuests = s.quests.where((q) => !q.done).length;
    final headline = openQuests == 0
        ? 'Today\'s quests complete'
        : '$openQuests quest${openQuests == 1 ? '' : 's'} left today';
    final encoded = TodaySummary(headline: headline, items: items).encode();
    final old = await (db.select(
      db.bridgeTodaySummary,
    )..where((r) => r.id.equals('vidya'))).getSingleOrNull();
    if (old != null && !old.deleted && old.day == today && old.summary == encoded) return;
    await save(
      db.bridgeTodaySummary,
      BridgeTodaySummaryCompanion.insert(
        id: 'vidya',
        source: 'vidya',
        day: today,
        summary: Value(encoded),
        updated: now,
      ),
      'vidya',
    );
  }

  /// Daily summary cards written by other Brahma apps (`udyoga`, `sachiva`).
  Future<List<OtherAppToday>> otherAppsToday() async {
    final rows = await (db.select(
      db.bridgeTodaySummary,
    )..where((r) => r.deleted.not() & r.source.equals('vidya').not())).get();
    final out = <OtherAppToday>[
      for (final r in rows)
        (source: r.source, day: r.day, summary: TodaySummary.parse(r.summary), updated: r.updated),
    ];
    return out..sort((a, b) => a.source.compareTo(b.source));
  }
}

List<String> _decodeTags(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return const [];
  if (trimmed.startsWith('[')) {
    try {
      final list = jsonDecode(trimmed);
      if (list is List) {
        return [
          for (final x in list)
            if (x is String && x.trim().isNotEmpty) x.trim(),
        ];
      }
    } on FormatException {
      // Fall through to comma-split.
    }
  }
  return [
    for (final t in trimmed.split(','))
      if (t.trim().isNotEmpty) t.trim(),
  ];
}

String _slug(String title) {
  final s = title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');
  if (s.isEmpty) return 'note';
  return s.length > 48 ? s.substring(0, 48).replaceAll(RegExp(r'-+$'), '') : s;
}

String _yamlEscape(String s) => s.replaceAll('\\', '\\\\').replaceAll('"', '\\"').replaceAll('\n', ' ');
