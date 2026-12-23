import 'package:brahma_core/brahma_core.dart' show Store;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidya/db/database.dart';
import 'package:vidya/domain/book.dart';
import 'package:vidya/domain/built_in.dart';
import 'package:vidya/domain/catalogue.dart';

import 'app_harness.dart';
import 'support.dart';

const _day = '2026-12-23';

void main() {
  test('every built-in course has a valid category and all categories are used', () {
    expect(builtInCourses, hasLength(30));
    final known = builtInCategories.toSet();
    final seen = <String>{};
    for (final b in builtInCourses) {
      expect(known, contains(b.category), reason: b.title);
      seen.add(b.category);
    }
    expect(seen, known);
  });

  group('catalogue', () {
    late LearningBook book;
    setUp(() async => book = LearningBook(await Store.open(memoryDatabase())));
    tearDown(() => book.db.close());

    Future<List<CatalogueEntry>> all() async =>
        catalogue(await book.stats(_day), await book.db.select(book.db.learnItems).get());

    test('holds each built-in course once, and everything of your own', () async {
      expect(await all(), hasLength(30));
      final id = await book.addProgram(' working in germany ', '', today: _day);
      await book.addCourse('Forms and offices', today: _day, programId: id);
      await book.addProgram('Pottery', 'Make a teapot', today: _day);
      await book.addCourse('Loose course', today: _day);
      final list = await all();
      expect(list, hasLength(32));
      final germany = list.singleWhere((e) => e.builtIn?.title == 'Working in Germany');
      expect((germany.added, germany.program?.id, germany.stage), (true, id, Stage.notStarted));
      expect(
        [
          for (final e in list)
            if (e.category == ownCategory) e.title,
        ],
        ['Pottery', 'Loose course'],
      );
    });

    test('searches titles, descriptions, categories and the courses inside', () async {
      final id = await book.addProgram('Pottery', 'Make a teapot', today: _day);
      await book.addCourse('Glazing basics', today: _day, programId: id);
      final list = await all();
      List<String> find(String q) => [
        for (final e in list)
          if (e.matches(q)) e.title,
      ];
      expect(find('  GLAZING '), ['Pottery']);
      expect(find('teapot'), ['Pottery']);
      expect(find('Germany'), containsAll(['Working in Germany', 'German for work: first steps']));
      expect(find('no-such-course-xyz'), isEmpty);
      expect(find(' '), hasLength(31));
    });

    test('stages follow what was studied', () async {
      final c = await book.addCourse('Loose course', today: _day);
      final topic = await book.addTopic(c, 'Topic');
      await book.addTopic(c, 'Second');
      await book.addItem(topic, 'video', 'A video');
      Future<Stage> stage() async => (await all()).last.stage;
      expect(await stage(), Stage.notStarted);
      final video = (await book.db.select(book.db.learnItems).get()).single;
      await book.saveItem(video.copyWith(stoppedAt: '2:10'));
      expect(await stage(), Stage.inProgress);
      for (final t in await book.db.select(book.db.learnTopics).get()) {
        expect(await stage(), Stage.inProgress);
        await book.setTopicDone(t, true, today: _day);
      }
      expect(await stage(), Stage.done);
    });
  });

  group('catalogue stages', () {
    late LearningBook book;
    setUp(() async => book = LearningBook(await Store.open(memoryDatabase())));
    tearDown(() => book.db.close());

    Future<CatalogueEntry> entry(String title) async => catalogue(
      await book.stats(_day),
      await book.db.select(book.db.learnItems).get(),
    ).singleWhere((e) => e.added && e.title == title);
    Future<Course> course(String id) =>
        (book.db.select(book.db.learnCourses)..where((c) => c.id.equals(id))).getSingle();
    Future<void> mark(String id, String status) async =>
        book.save(book.db.learnCourses, (await course(id)).copyWith(status: status), id);

    test('a course marked in progress is in progress, alone or in a program', () async {
      final loose = await book.addCourse('Loose', today: _day);
      final id = await book.addProgram('Pottery', '', today: _day);
      final inside = await book.addCourse('Glazing', today: _day, programId: id);
      expect((await entry('Pottery')).stage, Stage.notStarted);
      await mark(loose, 'doing');
      await mark(inside, 'doing');
      expect((await entry('Loose')).stage, Stage.inProgress);
      expect((await entry('Pottery')).stage, Stage.inProgress);
    });

    test('a dropped course does not start its program, and an empty program is not started', () async {
      final id = await book.addProgram('Pottery', '', today: _day);
      expect((await entry('Pottery')).stage, Stage.notStarted);
      final c = await book.addCourse('Glazing', today: _day, programId: id);
      await book.addTopic(c, 'Two');
      final one = await book.addTopic(c, 'One');
      final topic = await (book.db.select(book.db.learnTopics)..where((t) => t.id.equals(one))).getSingle();
      await book.setTopicDone(topic, true, today: _day);
      expect((await entry('Pottery')).stage, Stage.inProgress);
      await mark(c, 'dropped');
      expect((await entry('Pottery')).stage, Stage.notStarted);
    });

    test('two programs with one title are both listed; a deleted one is not', () async {
      final one = await book.addProgram('Working in Germany', 'Move to Nuremberg', today: _day);
      await book.addProgram('Working in Germany', '', today: _day);
      Future<List<CatalogueEntry>> both() async => [
        for (final e in catalogue(await book.stats(_day), const []))
          if (e.added) e,
      ];
      expect([
        for (final e in await both()) e.category,
      ], unorderedEquals(['Working in Germany', ownCategory]));
      // Your own goal shows, and both it and the description can be searched.
      final mine = (await both()).firstWhere((e) => e.program!.id == one);
      expect((mine.about, mine.matches('nuremberg')), ('Move to Nuremberg', true));
      await book.removeProgram(one);
      expect(await both(), hasLength(1));
    });
  });

  testWidgets('a course added here joins Your courses with its progress', (tester) async {
    final app = AppHarness(tester)..desktop();
    await app.open();
    await app.run();
    await app.go('All courses');
    const title = 'German for work: first steps';
    await app.tap(find.byKey(const ValueKey('library.add.$title')));
    await app.waitFor(find.byKey(const ValueKey('library.open.$title')));
    expect(find.text('Your courses'), findsNothing);
    // Leaving the page and coming back is enough.
    await app.go('Home');
    await app.go('All courses');
    expect(find.text('Your courses'), findsOneWidget);
    expect(find.byKey(const ValueKey('library.open.$title')), findsNothing);
    // So is opening it.
    const other = 'Working in Germany';
    await app.tap(find.byKey(const ValueKey('library.add.$other')));
    await app.waitFor(find.byKey(const ValueKey('library.open.$other')));
    await app.tap(find.byKey(const ValueKey('library.open.$other')));
    await tester.pageBack();
    await app.settle();
    expect(find.byKey(const ValueKey('library.open.$other')), findsNothing);
    expect(find.text('0%'), findsNWidgets(2));
    expect(find.text('Not started 30'), findsOneWidget);
    expect(find.text('Done 0'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await app.close();
  });

  testWidgets('All courses: one list with search, category and progress filters, Add and Open', (
    tester,
  ) async {
    final app = AppHarness(tester)..desktop();
    await app.open();
    await app.run();
    await app.go('All courses');
    Finder key(String k) => find.byKey(ValueKey(k));

    expect(find.text('Showing 30 of 30 courses.'), findsOneWidget);
    expect(find.text('Your courses'), findsNothing);
    expect(key('library.cat.$ownCategory'), findsNothing);

    await tester.enterText(key('library.search'), 'Germany');
    await app.settle();
    expect(key('library.add.Working in Germany'), findsOneWidget);
    expect(key('library.add.German for work: first steps'), findsOneWidget);
    expect(key('library.add.The UK driving test'), findsNothing);
    await app.tap(key('library.cat.Everyday skills'));
    expect(find.text('No courses match.'), findsOneWidget);
    await app.tapText('Clear filters');
    expect(find.text('Showing 30 of 30 courses.'), findsOneWidget);

    await app.tap(key('library.cat.Working in Germany'));
    expect(find.text('Showing 2 of 30 courses.'), findsOneWidget);
    await app.tap(key('library.add.German for work: first steps'));
    await app.waitFor(key('library.open.German for work: first steps'));
    // It keeps its place for now, and is not listed twice.
    expect(key('library.add.German for work: first steps'), findsNothing);
    expect(find.text('Your courses'), findsNothing);

    await app.tap(key('library.cat.all'));
    await app.tap(key('library.stage.inProgress'));
    expect(find.text('No courses match.'), findsOneWidget);
    await app.tap(key('library.stage.notStarted'));
    expect(find.text('Showing 30 of 30 courses.'), findsOneWidget);
    await app.tap(key('library.open.German for work: first steps'));
    expect(find.text('Overall'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await app.close();
  });

  testWidgets('on a phone your courses lead, and large text fits', (tester) async {
    final app = AppHarness(tester)..phone();
    await app.open(
      seed: (b) async {
        await b.addProgram('Pottery', 'Make a teapot', today: _day);
        final c = await b.addCourse('Under way', today: _day);
        final one = await b.addTopic(c, 'One');
        await b.addTopic(c, 'Two');
        final topic = await (b.db.select(b.db.learnTopics)..where((t) => t.id.equals(one))).getSingle();
        await b.setTopicDone(topic, true, today: _day);
      },
    );
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await app.run();
    await app.go('All courses');
    expect(find.text('Your courses'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Under way')).dy,
      lessThan(tester.getTopLeft(find.text('Pottery')).dy),
    );
    await app.tap(find.byKey(const ValueKey('library.stage.inProgress')));
    expect(find.text('Showing 1 of 32 courses.'), findsOneWidget);
    expect(find.text('Pottery'), findsNothing);
    expect(tester.takeException(), isNull);
    await app.close();
  });
}
