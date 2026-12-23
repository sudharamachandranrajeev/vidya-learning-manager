import 'dart:convert';

import 'package:brahma_core/brahma_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidya/domain/book.dart';
import 'package:vidya/domain/curriculum.dart';
import 'package:vidya/domain/job_course.dart';
import 'package:vidya/domain/readiness.dart' show JobReadiness;

import 'app_harness.dart';
import 'support.dart';

const today = '2026-12-16';

/// A made-up job with two criteria, one taught by a topic.
CurriculumPlan jobPlan() => parseCurriculum(
  jsonEncode({
    'format': 'vidya-curriculum',
    'version': 4,
    'program': {'title': 'Clinic clerk'},
    'criteria': [
      {'id': 'e1', 'text': 'Books appointments accurately', 'essential': true},
      {'id': 'd1', 'text': 'Knows a booking system', 'essential': false},
    ],
    'courses': [
      {
        'title': 'Booking',
        'topics': [
          {
            'title': 'Booking basics',
            'details': 'Check the patient first.',
            'criteria': ['e1'],
          },
        ],
      },
    ],
  }),
);

void main() {
  test('a job course request lists the person specification and where I stand, weakest first', () async {
    final db = memoryDatabase();
    addTearDown(db.close);
    final book = LearningBook(await Store.open(db));
    final r = await book.importCurriculum(jobPlan(), today: today);
    final readiness = await book.readiness(r.programId, today: today);
    final q = jobCourseRequest('Clinic clerk', readiness, hours: '9');
    expect(q.goal, contains('"Clinic clerk"'));
    expect(q.source, contains('- e1: Books appointments accurately (essential)'));
    expect(q.source, contains('- d1: Knows a booking system (desirable)'));
    expect(q.level, startsWith('Per criterion: '));
    expect(q.level, 'Per criterion: d1 missing; e1 weak');
    expect(q.other, contains('Use the program title exactly: "Clinic clerk"'));
    expect(q.hours, '9');
    final prompt = filledCurriculumPrompt(q);
    expect(prompt, contains('Books appointments accurately (essential)'));
    expect(prompt, contains('- How I learn best: not given'));
    expect(learnStyles, contains('A mix'));
  });

  test('a job with no criteria asks the AI to use what it knows', () async {
    final db = memoryDatabase();
    addTearDown(db.close);
    final book = LearningBook(await Store.open(db));
    final id = await book.addProgram('Porter', '', today: today);
    final q = jobCourseRequest('Porter', await book.readiness(id, today: today));
    expect(q.source, 'use what you know about this job');
    expect(q.level, '');
  });

  testWidgets('a job program offers a detailed course; the setup questions start filled in', (tester) async {
    final app = AppHarness(tester)..desktop();
    await app.open(seed: (b) => b.importCurriculum(jobPlan(), today: today));
    await app.run();
    await app.go('All courses');
    await app.tapText('Clinic clerk');
    await app.tapText('Detailed course for this job');
    expect(find.text('Make a plan with AI'), findsOneWidget);
    expect(find.textContaining('A detailed course for the job "Clinic clerk"'), findsOneWidget);
    expect(find.text('How you learn best (optional)'), findsOneWidget);
    await app.tapText('Videos');
    expect(tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Videos')).selected, isTrue);
    await app.tapText('Close');
    expect(find.text('Make a plan with AI'), findsNothing);
    await app.close();
  });
}
