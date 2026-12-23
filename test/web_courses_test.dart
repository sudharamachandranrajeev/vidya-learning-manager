import 'dart:async';

import 'package:brahma_core/brahma_core.dart' show Store;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vidya/app/providers.dart';
import 'package:vidya/domain/book.dart';
import 'package:vidya/domain/built_in.dart';
import 'package:vidya/domain/for_you.dart';
import 'package:vidya/domain/resources.dart';
import 'package:vidya/domain/web_courses.dart';

import 'app_harness.dart';
import 'support.dart';

const _day = '2026-12-23';

/// Remembers what it was asked and answers with [answer].
class _Fake implements ResourceCatalogue {
  _Fake(this.id, this.answer);
  @override
  final String id;
  Future<List<Resource>> Function(String query) answer;
  final asked = <String>[];
  @override
  String get name => id;
  @override
  Future<List<Resource>> search(String query) {
    asked.add(query);
    return answer(query);
  }
}

Resource _course(
  String title, {
  String from = 'a',
  Access access = Access.free,
  String type = 'course',
  String kind = 'Module',
  String summary = '',
}) => Resource(
  catalogue: from,
  title: title,
  url: 'https://example.org/$from/${title.toLowerCase().replaceAll(' ', '-')}',
  source: 'Example',
  type: type,
  kind: kind,
  access: access,
  summary: summary,
);

void main() {
  late LearningBook book;
  var closed = 0;
  setUp(() async => book = LearningBook(await Store.open(memoryDatabase())));
  tearDown(() => book.db.close());

  test('every built-in course has a plain phrase to search for', () {
    expect(searchWords.keys.toSet(), {for (final b in builtInCourses) b.title});
    for (final w in searchWords.values) {
      expect(w, matches(r'^[a-z]+( [a-z]+){0,2}$'));
    }
  });

  test('only set phrases leave the device, never what the learner typed', () async {
    final p = await book.addProgram('Power BI for Jane at Acme', 'Private goal', today: _day);
    final c = await book.addCourse('Power BI reports for Acme', today: _day, programId: p);
    await book.addTopic(c, 'Excel and SQL for Jane');
    await book.addProgram('NHS leadership', '', today: _day);
    final web = _Fake('a', (_) async => const []);
    final r = await book.refreshWebCourses([web], today: _day);
    expect(r.failed, isEmpty);
    expect(web.asked, hasLength(webSubjects));
    expect(web.asked, containsAll(['power bi', 'healthcare leadership']));
    expect(searchWords.values.toSet().containsAll(web.asked), isTrue);
  });

  test('a new learner is looked up one subject of each kind, and the next week others', () async {
    Future<List<BuiltInCourse>> at(int week) async =>
        refreshSubjects(await book.stats(_day), const [], week: week);
    final a = await at(0), b = await at(1);
    expect({for (final x in a) x.category}, builtInCategories.toSet());
    expect(a.map((x) => x.title), isNot(equals(b.map((x) => x.title))));
    final path = refreshSubjects(await book.stats(_day), const [], pathway: ['NHS leadership']);
    expect(path.map((x) => x.title), contains('NHS leadership'));
  });

  test('paid courses, old books, videos and other subjects are left out', () async {
    final web = _Fake(
      'a',
      (q) async => [
        _course('$q basics'),
        _course('$q paid', access: Access.paid),
        _course('$q unsure', access: Access.unknown),
        _course('$q on video', type: 'video'),
        _course('$q old book', type: 'book', kind: 'Book, 1987', access: Access.borrow),
        _course('$q new book', type: 'book', kind: 'Book, 2021', access: Access.borrow),
        _course('Something else'),
      ],
    );
    await book.refreshWebCourses([web], today: _day);
    final found = await book.webCourses();
    expect(found, hasLength(webSubjects * 2));
    expect(found.every((x) => x.title.endsWith('basics') || x.title.endsWith('new book')), isTrue);
    final c = found.first.candidate!;
    expect(c.builtIn, isNull);
    expect(c.source, 'Example, free');
    expect(c.related, {found.first.subject});
  });

  test('the words of a subject must be together, or all in the title', () async {
    await book.addProgram('Quality improvement and Lean', '', today: _day);
    final web = _Fake(
      'a',
      (q) async => [
        if (q == 'quality improvement') ...[
          _course(
            'Implement code improvements',
            summary: 'Raise the quality of code, one improvement at a time.',
          ),
          _course('Improvement in hospitals', summary: 'The basics of Quality-improvement, for any team.'),
          _course('Improvement of quality'),
        ],
      ],
    );
    await book.refreshWebCourses([web], today: _day);
    expect(web.asked, contains('quality improvement'));
    expect(
      {for (final x in await book.webCourses()) x.title},
      {'Improvement in hospitals', 'Improvement of quality'},
    );
  });

  test('a short word must be the whole word', () async {
    await book.addProgram('Data skills at work: Excel, Power BI and SQL', '', today: _day);
    final web = _Fake(
      'a',
      (q) async => [
        if (q == 'power bi') ...[_course('The Power of Big Ideas'), _course('Get started with Power BI')],
      ],
    );
    await book.refreshWebCourses([web], today: _day);
    expect(web.asked, contains('power bi'));
    expect([for (final x in await book.webCourses()) x.title], ['Get started with Power BI']);
  });

  test('a catalogue that fails is asked once and keeps what it had', () async {
    final a = _Fake('a', (q) async => [_course('$q one')]);
    final b = _Fake('b', (q) async => [_course('$q two', from: 'b')]);
    await book.refreshWebCourses([a, b], today: _day);
    b.asked.clear();
    b.answer = (_) async => throw const ResourceError('is busy');
    a.answer = (q) async => [_course('$q three')];
    final r = await book.refreshWebCourses([a, b], today: '2026-12-30');
    expect(r.failed, ['b']);
    expect(b.asked, hasLength(1));
    final titles = [for (final x in await book.webCourses()) x.title];
    expect(titles.where((t) => t.endsWith('two')), hasLength(webSubjects));
    expect(titles.where((t) => t.endsWith('three')), hasLength(webSubjects));
    expect(titles.where((t) => t.endsWith('one')), isEmpty);
    expect(await book.lastWebRefresh(), '2026-12-30');
  });

  test('offline keeps everything and tries again the next day', () async {
    final a = _Fake('a', (q) async => [_course('$q one')]);
    await book.refreshWebCourses([a], today: _day);
    a.answer = (_) async => throw const ResourceError('could not connect');
    await book.refreshWebCourses([a], today: '2026-12-30');
    expect(await book.webCourses(), hasLength(webSubjects));
    expect(await book.lastWebRefresh(), _day);
    expect(await book.isWebRefreshDue('2026-12-30'), isFalse);
    expect(await book.isWebRefreshDue('2026-12-31'), isTrue);
  });

  test('Microsoft being offline counts as a failure, though an old copy is kept', () async {
    var asked = 0;
    final cache = MemoryResourceCache();
    await cache.write('mslearn', '[]', DateTime.utc(2026, 12, 1));
    final ms = MicrosoftLearnCatalogue(
      MockClient((_) async {
        asked++;
        throw http.ClientException('offline');
      }),
      cache,
      keepOld: false,
      now: () => DateTime.utc(2026, 12, 23),
    );
    final r = await book.refreshWebCourses([ms], today: _day);
    expect(r.failed, ['Microsoft Learn']);
    expect(asked, 1);
    expect(await book.lastWebRefresh(), '');
  });

  test('it is due weekly', () {
    bool due(String last, String today, [String tried = '']) =>
        webRefreshDue(last: last, tried: tried, today: today);
    expect(due('', _day), isTrue);
    expect(due(_day, '2026-12-29', _day), isFalse);
    expect(due(_day, '2026-12-30', _day), isTrue);
    expect(due(_day, '2026-12-30', '2026-12-30'), isFalse);
  });

  test('switched off, nothing is asked; switched off midway, the rest is not', () async {
    await book.setWebRefreshOn(false);
    final a = _Fake('a', (q) async => [_course('$q one')]);
    expect((await book.refreshWebCourses([a], today: _day)).stopped, isTrue);
    expect(a.asked, isEmpty);

    await book.setWebRefreshOn(true);
    a.answer = (_) async {
      await book.setWebRefreshOn(false);
      return const [];
    };
    expect((await book.refreshWebCourses([a], today: _day)).stopped, isTrue);
    expect(a.asked, hasLength(1));
  });

  testWidgets('it runs by itself when due, and Refresh now runs it again', (tester) async {
    final a = _Fake('a', (q) async => [_course('$q one')]);
    final app = AppHarness(tester)..phone();
    await app.open();
    await app.run(
      overrides: [
        webRefreshAllowedProvider.overrideWithValue(true),
        webRefreshCataloguesProvider.overrideWithValue(() => (catalogues: [a], close: () => closed++)),
      ],
    );
    await app.go('For you');
    await app.waitFor(find.textContaining('New courses last looked for'));
    expect(a.asked, hasLength(webSubjects));
    await app.tap(find.byKey(const Key('web-refresh-now')));
    await app.waitFor(find.textContaining('courses and books to choose from'));
    expect(closed, 2);
    expect(a.asked, hasLength(webSubjects * 2));
    expect(tester.takeException(), isNull);
    await app.close();
  });

  testWidgets('switching off in Settings ends a refresh that is running', (tester) async {
    final answer = Completer<List<Resource>>();
    final a = _Fake('a', (_) => answer.future);
    final app = AppHarness(tester)..phone();
    await app.open();
    await app.run(
      overrides: [
        webRefreshAllowedProvider.overrideWithValue(true),
        webRefreshCataloguesProvider.overrideWithValue(
          () => (
            catalogues: [a],
            close: () {
              if (!answer.isCompleted) answer.completeError(const ResourceError('closed'));
            },
          ),
        ),
      ],
    );
    await app.go('Settings');
    await app.waitFor(find.text('Looking for new courses…'));
    await app.tap(find.byKey(const Key('web-refresh-on')));
    await app.waitFor(find.text('The weekly look for new courses is off'));
    expect(a.asked, hasLength(1));
    expect(await tester.runAsync(() => app.book.lastWebRefresh()), '');
    await app.close();
  });

  testWidgets('by itself a test never goes online', (tester) async {
    final app = AppHarness(tester)..phone();
    await app.open();
    await app.run();
    await app.go('For you');
    expect(find.byKey(const Key('web-refresh-now')), findsNothing);
    expect(await tester.runAsync(() => app.book.isWebRefreshDue(_day)), isTrue);
    await app.close();
  });

  testWidgets('with the switch off, opening the app asks nothing', (tester) async {
    final a = _Fake('a', (_) async => const []);
    final app = AppHarness(tester)..phone();
    await app.open(seed: (b) => b.setWebRefreshOn(false));
    await app.run(
      overrides: [
        webRefreshAllowedProvider.overrideWithValue(true),
        webRefreshCataloguesProvider.overrideWithValue(() => (catalogues: [a], close: () => closed++)),
      ],
    );
    await app.go('For you');
    await app.waitFor(find.text('The weekly look for new courses is off'));
    final now = tester.widget<TextButton>(find.byKey(const Key('web-refresh-now'), skipOffstage: false));
    expect(now.onPressed, isNull);
    expect(a.asked, isEmpty);
    await app.close();
  });
}
