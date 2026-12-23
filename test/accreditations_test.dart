import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidya/domain/accreditations.dart';
import 'package:vidya/domain/built_in.dart';
import 'package:vidya/domain/for_you.dart';

import 'app_harness.dart';

void main() {
  final raw = File(accreditationsAsset).readAsStringSync();
  final all = parseAccreditations(raw);

  group('the list', () {
    test('every entry is complete and can be followed up', () {
      expect(all, isNotEmpty);
      expect({for (final a in all) a.id}, hasLength(all.length));
      final titles = {for (final b in builtInCourses) b.title};
      for (final a in all) {
        for (final t in [a.title, a.awardedBy, a.about, a.cost, a.verifiedBy]) {
          expect(t.trim(), isNotEmpty, reason: a.id);
        }
        expect(accreditationCountries, contains(a.country), reason: a.id);
        for (final link in [a.url, a.verifiedUrl]) {
          final uri = Uri.parse(link);
          expect(uri.scheme, 'https', reason: a.id);
          expect(uri.host, contains('.'), reason: a.id);
          expect(uri.userInfo, isEmpty, reason: a.id);
        }
        expect(a.checked, matches(r'^\d{4}-\d{2}-\d{2}$'), reason: a.id);
        expect(titles.containsAll(a.courses), isTrue, reason: a.id);
      }
    });

    test('every section has entries, and every built-in course has one', () {
      expect({for (final a in all) a.section}, AccreditationSection.values.toSet());
      final covered = {for (final a in all) ...a.courses};
      expect([
        for (final b in builtInCourses)
          if (!covered.contains(b.title)) b.title,
      ], isEmpty);
    });
  });

  Accreditation entry(Map<String, Object> change) =>
      Accreditation.fromJson({...(jsonDecode(raw) as List).first as Map<String, dynamic>, ...change});

  test('an entry is old six months after it was checked', () {
    final a = entry({'checked': '2026-12-23'});
    expect(a.isOld('2026-12-23'), isFalse);
    expect(a.isOld('2027-06-22'), isFalse);
    expect(a.isOld('2027-06-23'), isTrue);
  });

  test('courses can be picked by For you; memberships and providers cannot', () {
    final fits = [builtInCourses.first.title];
    final c = entry({'section': 'free', 'courses': fits}).candidate!;
    expect(c.builtIn, isNull);
    expect(c.url, startsWith('https://'));
    expect(c.category, builtInCourses.first.category);
    expect(c.related, fits.toSet());
    expect(entry({'section': 'membership', 'courses': fits}).candidate, isNull);
    expect(entry({'section': 'provider', 'courses': fits}).candidate, isNull);
    expect(entry({'section': 'free', 'courses': <String>[]}).candidate, isNull);
    // Never the same id as one of Vidya's own.
    final own = {for (final b in builtInCourses) Candidate.vidya(b).id};
    expect(own.intersection({for (final a in all) ?a.candidate?.id}), isEmpty);
  });

  testWidgets('search and filter on a phone with large text', (tester) async {
    final app = AppHarness(tester)..phone();
    await app.open();
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await app.run();
    await app.go('Accreditations');
    await app.waitFor(find.byKey(const ValueKey('accreditations.search')));
    expect(find.text('All ${all.length}'), findsOneWidget);
    final first = all.firstWhere((a) => a.section == AccreditationSection.certification);
    expect(find.byKey(ValueKey('accreditation-${first.id}'), skipOffstage: false), findsOneWidget);
    expect(find.byKey(ValueKey('open-${first.id}'), skipOffstage: false), findsOneWidget);

    await app.tap(find.byKey(const ValueKey('accreditations.free-only')));
    final free = all.where((a) => a.isFree).length;
    expect(find.text('All $free'), findsOneWidget);
    await app.tap(find.byKey(const ValueKey('accreditations.free-only')));

    await app.tap(find.byKey(const ValueKey('accreditations.Germany')));
    await app.tap(find.byKey(const ValueKey('accreditations.membership')));
    final some = all.where((a) => a.country == 'Germany' && a.section == AccreditationSection.membership);
    expect(
      find.text('Showing ${some.length} of ${all.length} entries.', skipOffstage: false),
      findsOneWidget,
    );
    await app.tap(find.byKey(const ValueKey('accreditations.all')));
    await app.tap(find.byKey(const ValueKey('accreditations.everywhere')));

    await tester.enterText(find.byKey(const ValueKey('accreditations.search')), 'zzzz');
    await app.settle();
    expect(find.text('Nothing matches.'), findsOneWidget);
    await app.tap(find.text('Clear filters'));
    expect(find.text('All ${all.length}'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await app.close();
  });
}
