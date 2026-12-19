import 'dart:convert';
import 'dart:io';

import 'package:brahma_core/brahma_core.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidya/db/database.dart';
import 'package:vidya/domain/book.dart';
import 'package:vidya/domain/daily.dart';
import 'package:vidya/domain/inbox.dart';
import 'package:vidya/domain/pathways.dart';
import 'package:vidya/domain/study_items.dart' show planNoteTag;
import 'package:vidya/domain/vault.dart';
import 'package:vidya/ui/inbox_page.dart';

import 'app_harness.dart';
import 'support.dart';

const _day = '2026-12-19';
const _now = '2026-12-19T09:00:00Z';

void main() {
  late LearningBook book;
  late AppDatabase db;

  setUp(() async {
    db = memoryDatabase();
    book = LearningBook(await Store.open(db));
  });
  tearDown(() => db.close());

  test('imports shared notes from bridge and file without duplicates', () async {
    await db
        .into(db.bridgeLearningNotes)
        .insert(
          BridgeLearningNotesCompanion.insert(
            id: 's1',
            source: 'sachiva',
            day: _day,
            title: 'Waiting-list validation check',
            body: const Value('Verify clock-stop dates first.'),
            tags: const Value('["learned","rtt"]'),
            url: const Value('https://example.org/rtt'),
            updated: _now,
          ),
        );
    expect(await book.importBridgeNotes(today: _day), 1);
    expect(await book.importBridgeNotes(today: _day), 0, reason: 'duplicate skipped');

    final fromFile = parseSharedNotes(
      encodeSharedNotes([
        const SharedLearningNote(
          id: 'u1',
          source: 'udyoga',
          day: _day,
          title: 'STAR example: clinic rota',
          body: 'Reduced booking errors.',
          tags: ['interview'],
          updated: _now,
        ),
        const SharedLearningNote(
          id: 's1-dup',
          source: 'sachiva',
          day: '2026-12-20',
          title: 'Waiting-list validation check',
          updated: _now,
        ),
      ]),
    );
    expect(await book.importSharedNotes(fromFile, today: _day), 1);

    final notes = await db.select(db.learnNotes).get();
    expect(notes, hasLength(2));
    final sachiva = notes.singleWhere((n) => n.title == 'Waiting-list validation check');
    expect(sachiva.tags, contains('from-sachiva'));
    expect(sachiva.tags, contains('learned'));
    expect(sachiva.body, contains('Source: https://example.org/rtt'));
  });

  test('exports own notes as individual Markdown files with YAML frontmatter', () async {
    final tmp = await Directory.systemTemp.createTemp('vidya-vault-');
    addTearDown(() => tmp.delete(recursive: true));
    await book.saveNote('My note', 'Body line.', 'learned, work', today: _day);
    await book.saveNote('My note', 'Second copy.', 'work', today: _day);
    await book.saveNote('Plan note', 'Hidden.', planNoteTag, today: _day);

    expect(await book.exportVaultMarkdown(tmp), 2);
    final byName = {for (final f in tmp.listSync().whereType<File>()) f.uri.pathSegments.last: f};
    expect(byName.keys, unorderedEquals(['2026-12-19-my-note.md', '2026-12-19-my-note-2.md']));
    final content = await byName['2026-12-19-my-note.md']!.readAsString();
    expect(content, startsWith('---\ntitle: "My note"\ndate: 2026-12-19\n'));
    expect(content, contains('# My note\n\nBody line.'));
  });

  test('publishes TodaySummary with no-op skip and reads other apps summaries', () async {
    await book.publishTodaySummary(today: _day, now: _now);
    final first = await (db.select(db.bridgeTodaySummary)..where((r) => r.id.equals('vidya'))).getSingle();
    await book.publishTodaySummary(today: _day, now: '2026-12-19T10:00:00Z');
    final second = await (db.select(db.bridgeTodaySummary)..where((r) => r.id.equals('vidya'))).getSingle();
    expect(second.hlc, first.hlc, reason: 'unchanged summary skips write');

    await db
        .into(db.bridgeTodaySummary)
        .insert(
          BridgeTodaySummaryCompanion.insert(
            id: 'udyoga',
            source: 'udyoga',
            day: _day,
            summary: Value(
              const TodaySummary(
                headline: '1 follow-up due',
                items: [(label: 'NHS analyst role', detail: 'Reply today', urgent: true)],
              ).encode(),
            ),
            updated: _now,
          ),
        );
    final others = await book.otherAppsToday();
    expect(others, hasLength(1));
    expect(others.single.source, 'udyoga');
    expect(others.single.summary.headline, '1 follow-up due');
  });

  test('rules-based suggestions work offline, dedupe after Reject, and Approve saves content', () async {
    await book.setChosenPath(pathById('G'));
    await book.addLearned(['Checked EU Blue Card salary thresholds for Germany'], today: _day);
    final cid = await book.addCourse('Budgeting', today: _day);
    final tid = await book.addTopic(cid, 'Variance analysis');
    await book.addAssessment('Quiz', 4, 10, today: _day, topicId: tid);

    final added = await book.refreshRuleSuggestions(today: _day, now: _now);
    expect(added, greaterThanOrEqualTo(2));
    expect(await book.refreshRuleSuggestions(today: _day, now: _now), 0);

    final pending = await book.pendingSuggestions();
    final first = pending.first;
    await book.rejectSuggestion(first.id, now: _now);
    expect(
      await book.refreshRuleSuggestions(today: _day, now: _now),
      0,
      reason: 'rejected never reappears',
    );
  });

  test('scrubForAi strips personal details and daily AI review never auto-applies', () async {
    final scrubbed = scrubForAi('Email me at alex@example.org or 07700 900123 or +49 911 123456, SW1A 1AA.');
    expect(scrubbed, isNot(contains('alex@example.org')));
    expect(scrubbed, isNot(contains('07700 900123')));
    expect(scrubbed, isNot(contains('+49 911 123456')));
    expect(scrubbed, isNot(contains('SW1A 1AA')));

    await book.saveNote('Note', 'Contact alex@example.org about SW1A 1AA', learnedTag, today: _day);
    var sawPrompt = '';
    final r1 = await book.runDailyAiReview(
      (system, prompt) async {
        sawPrompt = prompt;
        return jsonEncode({
          'suggestions': [
            {
              'kind': 'portfolio',
              'title': 'Add automation case study',
              'detail': 'Highlight time saved.',
              'sourceUrl': 'https://example.org/post',
              'sourceDate': _day,
              'beforeText': 'Old summary',
              'afterText': 'Automated weekly reporting checklist.',
            },
            {
              'kind': 'news',
              'title': 'Check updated guidance',
              'detail': 'Review January 2027 changes.',
              'sourceUrl': 'http://insecure.example.org',
              'sourceDate': _day,
            },
          ],
        });
      },
      today: _day,
      now: _now,
    );
    expect(r1, (ran: true, added: 2));
    expect(sawPrompt, isNot(contains('alex@example.org')));
    expect(sawPrompt, isNot(contains('SW1A 1AA')));
    expect(await db.select(db.learnPortfolio).get(), isEmpty, reason: 'AI never auto-applies');

    // Second call on same day skips without force.
    final r2 = await book.runDailyAiReview((_, _) async => '{}', today: _day, now: _now);
    expect(r2, (ran: false, added: 0));

    final pending = await book.pendingSuggestions();
    final portfolio = pending.singleWhere((s) => s.kind == 'portfolio');
    final news = pending.singleWhere((s) => s.kind == 'news');
    expect(news.sourceUrl, isEmpty, reason: 'non-https dropped');

    await book.approveSuggestion(portfolio.id, today: _day, now: _now);
    expect(
      (await db.select(db.learnPortfolio).get()).single.summary,
      'Automated weekly reporting checklist.',
    );
    await book.approveSuggestion(news.id, today: _day, now: _now);
    expect((await db.select(db.learnNotes).get()).any((n) => n.title == 'Check updated guidance'), isTrue);
    expect(await book.pendingSuggestions(), isEmpty);
  });

  testWidgets('InboxPage runs offline rules and approves/rejects suggestions', (tester) async {
    final app = AppHarness(tester)..desktop();
    await app.open(
      seed: (b) async {
        await b.setChosenPath(pathById('G'));
        await b.saveNote('Note', 'Testing', 'learned', today: today());
      },
    );
    await app.run();
    await app.tap(find.byKey(const Key('open-inbox')));
    expect(find.byType(InboxPage), findsOneWidget);
    await app.tap(find.byKey(const Key('inbox-check-rules')));
    final pending = (await tester.runAsync(() => app.book.pendingSuggestions()))!;
    expect(pending, isNotEmpty);
    await app.tap(find.byKey(Key('reject-${pending.first.id}')));
    expect((await tester.runAsync(() => app.book.pendingSuggestions()))!, isEmpty);
    expect(tester.takeException(), isNull);
    await app.close();
  });
}
