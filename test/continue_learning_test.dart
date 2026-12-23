import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidya/app/modules.dart';
import 'package:vidya/domain/book.dart';
import 'package:vidya/domain/continue_learning.dart';
import 'package:vidya/domain/inbox.dart';
import 'package:vidya/domain/pathways.dart';
import 'package:vidya/ui/common.dart';
import 'package:vidya/ui/daily_pages.dart';
import 'package:vidya/ui/inbox_page.dart';
import 'package:vidya/ui/soft.dart';
import 'package:vidya/ui/zen.dart';
import 'package:brahma_core/brahma_core.dart' show Store, today;

import 'app_harness.dart';
import 'support.dart';

const _day = '2026-12-23';

Future<List<Enrolled>> _list(LearningBook b) async =>
    continueLearning(await b.stats(_day), await b.db.select(b.db.learnItems).get());

void main() {
  late LearningBook book;

  setUp(() async => book = LearningBook(await Store.open(memoryDatabase())));
  tearDown(() => book.db.close());

  test('the most recently studied comes first, with its progress and next topic', () async {
    final old = await book.addProgram('Older plan', '', today: '2026-12-01');
    final oldCourse = await book.addCourse('Older course', today: '2026-12-01', programId: old);
    await book.addTopic(oldCourse, 'First');
    await book.addTopic(oldCourse, 'Second');
    final newer = await book.addProgram('Newer plan', '', today: '2026-12-10');
    final newerCourse = await book.addCourse('Newer course', today: '2026-12-10', programId: newer);
    await book.addTopic(newerCourse, 'Only');
    expect((await _list(book)).map((e) => e.title), ['Newer plan', 'Older plan']);

    // Finishing a topic in the older one brings it to the top.
    final topics = await book.db.select(book.db.learnTopics).get();
    await book.setTopicDone(topics.firstWhere((t) => t.title == 'First'), true, today: '2026-12-20');
    final list = await _list(book);
    expect(list.map((e) => e.title), ['Older plan', 'Newer plan']);
    expect((list.first.progress, list.first.topicsDone, list.first.topics), (0.5, 1, 2));
    expect(list.first.next?.topic.title, 'Second');
    expect((list.first.started, list.last.started), (true, false));
  });

  test('a course added today does not push out the one being studied', () async {
    final a = await book.addCourse('Being studied', today: '2026-12-01');
    final topic = await book.addTopic(a, 'Topic');
    await book.addItem(topic, 'video', 'A video');
    await book.addItem(topic, 'video', 'A second video');
    final items = await book.db.select(book.db.learnItems).get();
    // A finished video counts, before its topic is.
    await book.setItemDone(items.first, true, today: '2026-12-10');
    await book.addTopic(await book.addCourse('Just added', today: _day), 'Topic');
    final list = await _list(book);
    expect(list.map((e) => e.title), ['Being studied', 'Just added']);
    expect((list.first.started, list.first.lastDay), (true, '2026-12-10'));
    expect(list.last.started, false);
  });

  test('finished, paused and dropped ones are left out; a course with no program is in', () async {
    final done = await book.addProgram('Finished', '', today: _day);
    final c = await book.addCourse('Finished course', today: _day, programId: done);
    await book.addTopic(c, 'Topic');
    final topic = (await book.db.select(book.db.learnTopics).get()).single;
    await book.setTopicDone(topic, true, today: _day);
    await book.addProgram('Paused', '', today: _day);
    final paused = (await book.db.select(book.db.learnPrograms).get()).firstWhere((p) => p.title == 'Paused');
    await book.save(book.db.learnPrograms, paused.copyWith(status: 'paused'), paused.id);
    await book.addCourse('On its own', today: _day);
    final dropped = await book.addCourse('Dropped', today: _day);
    final row = (await book.db.select(book.db.learnCourses).get()).firstWhere((x) => x.id == dropped);
    await book.save(book.db.learnCourses, row.copyWith(status: 'dropped'), row.id);
    final list = await _list(book);
    expect(list.map((e) => e.title), ['On its own']);
    expect(list.single.program, isNull);
  });

  test('takeInTurn shares the places and stops at the limit', () {
    expect(
      takeInTurn([
        ['a', 'b', 'c', 'd'],
        ['x'],
      ], 4),
      ['a', 'x', 'b', 'c'],
    );
    expect(
      takeInTurn([
        <String>[],
        ['x', 'y'],
      ], 5),
      ['x', 'y'],
    );
    expect(takeInTurn(<List<String>>[[], []], 5), isEmpty);
  });

  test('the offline check runs once a day', () async {
    await book.setChosenPath(pathById('G'));
    expect(await book.refreshRulesDaily(today: _day, now: '${_day}T09:00:00Z'), greaterThan(0));
    final first = (await book.pendingSuggestions()).first;
    await book.rejectSuggestion(first.id, now: '${_day}T09:01:00Z');
    expect(await book.refreshRulesDaily(today: _day, now: '${_day}T10:00:00Z'), 0);
    await book.refreshRulesDaily(today: '2026-12-24', now: '2026-12-24T09:00:00Z');
    expect((await book.pendingSuggestions()).map((s) => s.id), isNot(contains(first.id)));
  });

  testWidgets('Home: a course past its date and a due card wait in the Today row', (tester) async {
    final app = AppHarness(tester)..phone();
    await app.open(
      seed: (b) async {
        await b.addCourse('Late course', today: '2026-01-01', due: '2026-01-10');
        await b.saveCard('Question', 'Answer', today: today());
      },
    );
    await app.run();
    expect(find.text('1 review due'), findsOneWidget);
    await app.tap(find.byKey(const Key('today-past-due')));
    expect(find.textContaining('Was due'), findsOneWidget);
    await app.tapText('Late course');
    expect(tester.takeException(), isNull);
    await app.go('Home');
    await app.tap(find.byKey(const Key('today-check-in')));
    await tester.enterText(find.byKey(const ValueKey('check-in-field')), 'What a pre-mortem is');
    await app.tap(find.byKey(const ValueKey('check-in-save')));
    await app.go('Home');
    expect(find.text('Noted today'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await app.close();
  });

  testWidgets('Home on a wide window: one large course beside Today, the rest as tiles', (tester) async {
    final app = AppHarness(tester)..desktop();
    await app.open(
      seed: (b) async {
        for (final (i, name) in ['One', 'Two', 'Three', 'Four'].indexed) {
          final c = await b.addCourse(name, today: '2026-12-0${i + 1}');
          await b.addTopic(c, 'Topic $name');
        }
      },
    );
    await app.run();
    await app.waitFor(find.text('Four'));
    final lead = tester.getRect(find.byKey(const Key('home-continue')));
    final today = tester.getRect(find.byKey(const Key('home-today')));
    expect(
      find.descendant(of: find.byKey(const Key('home-continue')), matching: find.text('Four')),
      findsOneWidget,
    );
    expect((lead.top, lead.height), (today.top, today.height));
    expect(lead.width, greaterThan(today.width * 1.8));
    // One filled button leads; the other courses go on through their arrow.
    expect(find.widgetWithText(FilledButton, 'Start'), findsOneWidget);
    expect(find.byTooltip('Start'), findsNWidgets(2));
    expect(find.text('One'), findsNothing);
    expect(find.text('1 more of yours'), findsOneWidget);
    await app.tap(find.byTooltip('Start').first);
    expect(find.text('Topic Three'), findsWidgets);
    expect(tester.takeException(), isNull);
    await app.close();
  });

  testWidgets('choosing a pathway suggests its next course straight away', (tester) async {
    final app = AppHarness(tester)..phone();
    await app.open();
    await app.run();
    // Today's check has run and found nothing.
    await app.waitFor(find.text('Choose a pathway'));
    await app.tap(find.text('Choose a pathway'));
    await app.tap(find.byKey(const ValueKey('pathway-pick')));
    await app.tap(find.textContaining('Path G').last);
    await tester.pageBack();
    await app.settle();
    await app.waitFor(find.textContaining('Next stage on Path G'));
    expect(find.textContaining('Next stage on Path G'), findsOneWidget);
    await app.close();
  });

  testWidgets('a check-in half typed is still there after going back', (tester) async {
    final app = AppHarness(tester)..phone();
    await app.open();
    await app.run();
    final row = find.byKey(const Key('today-check-in')), field = find.byKey(const ValueKey('check-in-field'));
    await app.waitFor(row);
    await app.tap(row);
    await tester.enterText(field, 'Half a thought');
    await tester.pageBack();
    await app.settle();
    await app.tap(row);
    expect(find.text('Half a thought'), findsOneWidget);
    await app.tap(find.byKey(const ValueKey('check-in-save')));
    expect(tester.widget<TextField>(field).controller!.text, isEmpty);
    await app.close();
  });

  testWidgets('leaving straight after Add or Save still finishes the job', (tester) async {
    final app = AppHarness(tester)..phone();
    await app.open(
      seed: (b) async {
        await b.setChosenPath(pathById('G'));
        await b.refreshRuleSuggestions(today: today(), now: '2026-12-23T09:00:00Z');
      },
    );
    await app.run();
    final id = (await tester.runAsync(() => app.book.pendingSuggestions()))!.single.id;
    final add = find.byKey(Key('suggested-add-$id'));
    await app.waitFor(add);
    await tester.ensureVisible(add);
    await tester.pump();
    await tester.tap(add);
    // Home closes before the course has loaded.
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.pushReplacement(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: CheckInCard())));
    await app.settle();
    await app.settle();
    expect(tester.takeException(), isNull);
    final programs = await tester.runAsync(() => app.book.db.select(app.book.db.learnPrograms).get());
    expect(programs, hasLength(1));
    final row = await tester.runAsync(
      () => (app.book.db.select(app.book.db.learnSuggestions)..where((r) => r.id.equals(id))).getSingle(),
    );
    expect(row!.status, 'approved');

    await tester.enterText(find.byKey(const ValueKey('check-in-field')), 'One thing');
    await tester.tap(find.byKey(const ValueKey('check-in-save')));
    nav.pushReplacement(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('Elsewhere'))));
    await app.settle();
    await app.settle();
    expect(tester.takeException(), isNull);
    nav.pushReplacement(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: CheckInCard())));
    await app.settle();
    expect(find.text('One thing'), findsOneWidget, reason: 'listed under today');
    final field = tester.widget<TextField>(find.byKey(const ValueKey('check-in-field')));
    expect(field.controller!.text, isEmpty, reason: 'and not left in the box');
    await app.close();
  });

  testWidgets('a note moves up when the menu comes back', (tester) async {
    final app = AppHarness(tester)..phone();
    await app.open();
    await app.run();
    openForYou(tester.element(find.byKey(const Key('home-browse'))));
    await app.settle();
    notify(tester.element(find.byType(InboxPage)), 'A short note');
    // The note is put up a moment after it is asked for, then slides in.
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
    final low = tester.getBottomLeft(find.text('A short note')).dy;
    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.getBottomLeft(find.text('A short note')).dy, lessThan(low - 60));
    await app.close();
  });

  test('tinted buttons and the menu read clearly, day and night', () {
    for (final b in Brightness.values) {
      final kit = vidyaKit(b);
      expect(contrastRatio(softLabel(kit), softTint(kit)), greaterThanOrEqualTo(4.5), reason: '$b button');
      expect(contrastRatio(kit.muted, kit.card), greaterThanOrEqualTo(4.5), reason: '$b quiet text');
      // Quiet text on the leading card stops short of the ring, where the
      // light is at most half as strong as in the corner.
      final lit = Color.alphaBlend(
        kit.primary.withValues(alpha: b == Brightness.dark ? 0.11 : 0.07),
        kit.card,
      );
      expect(contrastRatio(kit.muted, lit), greaterThanOrEqualTo(4.5), reason: '$b on the leading card');
    }
  });

  test('Help says where the screens under More are', () {
    for (final d in moreScreens) {
      expect(guideTexts[d.hint], startsWith('More, then ${d.label}: '));
    }
  });

  testWidgets('a row that is put away leaves while the rest close up', (tester) async {
    Widget list(List<String> names, {bool still = false}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: still),
        child: ClosingList(
          children: [for (final n in names) SizedBox(key: ValueKey(n), height: 50, child: Text(n))],
        ),
      ),
    );
    await tester.pumpWidget(list(['a', 'b', 'c']));
    final start = tester.getTopLeft(find.text('c')).dy;
    await tester.pumpWidget(list(['a', 'c']));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('b'), findsOneWidget);
    expect(tester.getTopLeft(find.text('c')).dy, allOf(lessThan(start), greaterThan(start - 50)));
    await tester.pumpAndSettle();
    expect(find.text('b'), findsNothing);
    expect(tester.getTopLeft(find.text('c')).dy, start - 50);
    // Reduced motion: gone at once.
    await tester.pumpWidget(list(['c'], still: true));
    expect(find.text('a'), findsNothing);
  });

  testWidgets('"Not for me" on Home puts a suggestion away', (tester) async {
    final app = AppHarness(tester)..phone();
    await app.open(seed: (b) => b.setChosenPath(pathById('G')));
    await app.run();
    final s = (await tester.runAsync(() => app.book.pendingSuggestions()))!.first;
    await app.waitFor(find.byKey(Key('suggested-${s.id}')));
    expect(find.byKey(Key('suggested-${s.id}')), findsOneWidget);
    await app.tap(find.byKey(Key('suggested-no-${s.id}')));
    await app.waitFor(find.textContaining('Nothing new right now'));
    expect(find.byKey(Key('suggested-${s.id}')), findsNothing);
    expect(find.textContaining('Nothing new right now'), findsOneWidget);
    // The note about it sits above the menu, not over it.
    final note = tester.getRect(find.text('Not suggested again.'));
    final menu = tester.getRect(find.byTooltip('For you').last);
    expect(note.bottom, lessThan(menu.top));
    await app.close();
  });
}
