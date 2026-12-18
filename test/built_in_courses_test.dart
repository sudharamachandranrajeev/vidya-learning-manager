import 'dart:convert';
import 'dart:io';

import 'package:brahma_core/brahma_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidya/domain/book.dart';
import 'package:vidya/domain/built_in.dart';
import 'package:vidya/domain/curriculum.dart';
import 'package:vidya/domain/lesson.dart';

import 'support.dart';

Future<String> readAsset(String path) => File(path).readAsString();

/// Every course that ships with Vidya: each module reads as a format 4 plan,
/// they share one program, and each lesson keeps the accuracy rules.
void main() {
  for (final c in builtInCourses) {
    group(c.title, () {
      test('its modules are bundled and read as one detailed program', () async {
        final pubspec = File('pubspec.yaml').readAsStringSync();
        for (final m in c.modules) {
          expect(pubspec, contains(m.substring(0, m.lastIndexOf('/') + 1)), reason: '$m is not bundled');
        }
        final plans = await loadBuiltIn(c, readAsset);
        expect(
          plans.map((p) => p.title).toSet(),
          hasLength(1),
          reason: 'modules must share the program title',
        );
        expect(plans.any((p) => p.overview != null), isTrue, reason: 'no program overview');
      });

      test('each lesson has outcomes; each link is https; only free items are required', () async {
        for (final m in c.modules) {
          final raw = jsonDecode(await readAsset(m)) as Map<String, Object?>;
          expect(raw['version'], curriculumVersion, reason: m);
        }
        for (final p in await loadBuiltIn(c, readAsset)) {
          for (final course in p.courses) {
            for (final t in course.topics) {
              final l = t.lesson;
              if (l != null && t.details.isNotEmpty) {
                expect(l.outcomes, isNotEmpty, reason: '${t.title}: no outcomes');
              }
              for (final i in t.items) {
                if (i.url.isEmpty) continue;
                expect(Uri.parse(i.url).scheme, 'https', reason: i.url);
                final extra = i.content.isEmpty ? const {} : jsonDecode(i.content) as Map;
                if (i.required) {
                  expect(extra['access'], 'free', reason: '${i.title} is required but not free');
                }
              }
            }
          }
        }
      });

      test('adds in one go and again without duplicates', () async {
        final db = memoryDatabase();
        addTearDown(db.close);
        final book = LearningBook(await Store.open(db));
        for (var round = 0; round < 2; round++) {
          for (final p in await loadBuiltIn(c, readAsset)) {
            await book.importCurriculum(p, today: '2026-12-16');
          }
        }
        final programs = await (db.select(db.learnPrograms)..where((p) => p.deleted.equals(false))).get();
        expect(programs, hasLength(1));
        expect(await book.overview(programs.single.id), isNotNull);
      });
    });
  }

  test('every bundled plan file belongs to a listed course (no stray, unreviewed modules)', () {
    final listed = {for (final c in builtInCourses) ...c.modules};
    final files = Directory('assets/plans')
        .listSync(recursive: true)
        .whereType<File>()
        .map((f) => f.path.replaceAll(r'\', '/'))
        .where((p) => p.endsWith('.json'));
    expect(files.where((p) => !listed.contains(p)), isEmpty);
  });

  test('a lesson written by AI says so', () async {
    for (final c in builtInCourses) {
      for (final p in await loadBuiltIn(c, readAsset)) {
        for (final t in p.courses.expand((c) => c.topics)) {
          if (t.lesson case final l? when l.example.isNotEmpty) expect(l.ai, isTrue, reason: t.title);
        }
      }
    }
    expect(aiCheckLine, contains('AI'));
  });

  test('every cost in a built-in course is understood and fits', () async {
    for (final c in builtInCourses) {
      for (final m in c.modules) {
        final text = await readAsset(m);
        for (final hit in RegExp(r'"cost": "([^"]*)"').allMatches(text)) {
          final cost = hit.group(1)!;
          expect(cost.length, lessThanOrEqualTo(40), reason: '$m: $cost');
          expect(costExtras(cost)['access'], isNotNull, reason: '$m: $cost');
        }
      }
    }
  });

  test('Lesson.fromJson reads keyTerms using either meaning or definition', () {
    final l = Lesson.fromJson({
      'keyTerms': [
        {'term': 'A', 'meaning': 'From meaning'},
        {'term': 'B', 'definition': 'From definition'},
        {'term': 'C', 'meaning': '', 'definition': 'Fallback when meaning empty'},
        {'term': 'D', 'meaning': 'Preferred', 'definition': 'Ignored'},
        {'term': 'E'},
      ],
    });
    expect(l, isNotNull);
    expect(l!.keyTerms, [
      (term: 'A', meaning: 'From meaning'),
      (term: 'B', meaning: 'From definition'),
      (term: 'C', meaning: 'Fallback when meaning empty'),
      (term: 'D', meaning: 'Preferred'),
    ]);
  });
}
