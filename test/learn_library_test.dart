import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidya/domain/built_in.dart';

import 'app_harness.dart';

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

  test('filterBuiltInCourses filters by query and category', () {
    final germany = filterBuiltInCourses(query: 'Germany');
    expect(germany.map((b) => b.title), contains('Working in Germany'));
    final germanCat = filterBuiltInCourses(category: 'Working in Germany');
    expect(
      germanCat.map((b) => b.title),
      unorderedEquals(['Working in Germany', 'German for work: first steps']),
    );
    final combined = filterBuiltInCourses(query: 'first steps', category: 'Working in Germany');
    expect(combined.map((b) => b.title), ['German for work: first steps']);
    expect(filterBuiltInCourses(query: 'no-such-course-xyz'), isEmpty);
  });

  testWidgets('Learn page has My learning and Course library tabs with search, filters, Add and Open', (
    tester,
  ) async {
    final app = AppHarness(tester)..desktop();
    await app.open();
    await app.run();
    await app.go('All courses');

    expect(find.text('My learning'), findsOneWidget);
    expect(find.text('Course library (30)'), findsOneWidget);
    expect(find.byKey(const ValueKey('learn.browseLibrary')), findsOneWidget);

    await app.tap(find.byKey(const ValueKey('learn.browseLibrary')));
    expect(find.byKey(const ValueKey('library.search')), findsOneWidget);
    expect(find.byKey(const ValueKey('library.add.Working in Germany')), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('library.search')), 'Germany');
    await app.settle();
    expect(find.byKey(const ValueKey('library.add.Working in Germany')), findsOneWidget);
    expect(find.byKey(const ValueKey('library.add.German for work: first steps')), findsOneWidget);
    expect(find.byKey(const ValueKey('library.add.The UK driving test')), findsNothing);

    await app.tap(find.byKey(const ValueKey('library.cat.Everyday skills')));
    expect(find.text('No courses match your search.'), findsOneWidget);
    await app.tapText('Clear filters');
    expect(find.text('Showing 30 of 30 built-in courses.'), findsOneWidget);

    await app.tap(find.byKey(const ValueKey('library.cat.Working in Germany')));
    expect(find.text('Showing 2 of 30 built-in courses.'), findsOneWidget);

    await app.tap(find.byKey(const ValueKey('library.add.German for work: first steps')));
    await app.settle();
    expect(find.byKey(const ValueKey('library.open.German for work: first steps')), findsOneWidget);
    expect(find.byKey(const ValueKey('library.add.German for work: first steps')), findsNothing);

    await app.close();
  });
}
