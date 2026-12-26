import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:brahma_core/brahma_core.dart' show DeviceFacts, deviceFactsProvider, today;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidya/app/app.dart';
import 'package:vidya/app/providers.dart';
import 'package:vidya/domain/book.dart';
import 'package:vidya/domain/clean_the_list.dart';
import 'package:vidya/domain/clinic_scheduler.dart';
import 'package:vidya/domain/clinical_safety_hazard_log.dart';
import 'package:vidya/domain/confidential_call.dart';
import 'package:vidya/domain/curriculum.dart';
import 'package:vidya/domain/daily.dart';
import 'package:vidya/domain/data_quality_detective.dart';
import 'package:vidya/domain/pathways.dart';
import 'package:vidya/domain/practice.dart';
import 'package:vidya/domain/service_desk_queue.dart';
import 'package:vidya/domain/whos_next.dart';

import 'app_harness.dart';
import 'clean_the_list_test.dart' show lawfulCleanListChoices;
import 'clinic_scheduler_test.dart' show lawfulClinicChoices;
import 'clinical_safety_hazard_log_test.dart' show lawfulClinicalSafetyChoices;
import 'confidential_call_test.dart' show lawfulConfidentialChoices;
import 'data_quality_detective_test.dart' show lawfulDataQualityChoices;
import 'service_desk_queue_test.dart' show lawfulServiceDeskChoices;
import 'whos_next_test.dart' show lawfulWhosNextChoices;
import 'seed.dart';
import 'work_log_page_test.dart' show seedLog;

/// Renders the main pages with the real fonts to PNG files, for checking
/// the look and for the README. Runs only when VIDYA_SHOTS names an
/// output folder: `VIDYA_SHOTS=/tmp/shots flutter test test/screenshots_test.dart`.
void main() {
  final out = Platform.environment['VIDYA_SHOTS'];

  Future<void> loadFonts() async {
    Future<void> family(String name, List<String> files) async {
      final loader = FontLoader(name);
      for (final f in files) {
        loader.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
      }
      await loader.load();
    }

    await family('Inter', [
      for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) 'assets/fonts/Inter-$w.ttf',
    ]);
    await family('PlusJakartaSans', [
      for (final w in ['Medium', 'SemiBold', 'Bold', 'ExtraBold']) 'assets/fonts/PlusJakartaSans-$w.ttf',
    ]);
    final flutterRoot = Platform.environment['FLUTTER_ROOT'] ?? '';
    final icons = File('$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (icons.existsSync()) await family('MaterialIcons', [icons.path]);
  }

  testWidgets('screenshots', skip: out == null, (tester) async {
    await tester.runAsync(loadFonts);
    // Tests draw elevation as black outlines unless told otherwise.
    debugDisableShadows = false;
    final key = GlobalKey();
    var n = 0;

    Future<void> shot(String name) async {
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final bytes = await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: tester.view.devicePixelRatio);
        return image.toByteData(format: ui.ImageByteFormat.png);
      });
      File('$out/${(++n).toString().padLeft(2, '0')}-$name.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes!.buffer.asUint8List());
    }

    Widget app(AppHarness h) => RepaintBoundary(
      key: key,
      child: ProviderScope(
        overrides: vidyaOverrides(h.session),
        retry: (_, _) => null,
        child: const VidyaApp(),
      ),
    );

    for (final dark in [false, true]) {
      tester.platformDispatcher.platformBrightnessTestValue = dark ? Brightness.dark : Brightness.light;
      final h = AppHarness(tester);
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      await h.open(seed: seedBook);
      await tester.pumpWidget(app(h));
      await h.settle();
      final mode = dark ? 'dark' : 'light';
      await shot('home-$mode');
      if (!dark) {
        for (final page in [
          'All courses',
          'For you',
          'Accreditations',
          'More',
          'Progress',
          'Achievements',
          'Review',
          'Skills',
          'Portfolio',
          'Notes',
        ]) {
          await h.go(page);
          await shot('${page.toLowerCase().replaceAll(' ', '-')}-$mode');
        }
      }
      await h.close();
    }
    tester.platformDispatcher.clearPlatformBrightnessTestValue();
    tester.view.reset();

    final h = AppHarness(tester)..desktop();
    await h.open(seed: seedBook);
    await tester.pumpWidget(app(h));
    await h.settle();
    await shot('home-desktop');
    await h.go('More');
    await shot('more-desktop');
    await h.go('Progress');
    await shot('progress-desktop');
    await h.close();
    debugDisableShadows = true;
  });

  // The Clinic scheduler game on a phone, light and dark: the ready screen,
  // a slot, its feedback and the results. Only with VIDYA_SHOTS.
  // Home with several courses and suggestions, as someone well into it sees it.
  testWidgets('full page screenshots', skip: out == null, (tester) async {
    await tester.runAsync(loadFonts);
    debugDisableShadows = false;
    final key = GlobalKey();
    for (final wide in [true, false]) {
      for (final dark in [false, true]) {
        tester.platformDispatcher.platformBrightnessTestValue = dark ? Brightness.dark : Brightness.light;
        final h = AppHarness(tester);
        tester.view.physicalSize = wide ? const Size(2640, 1720) : const Size(780, 2900);
        tester.view.devicePixelRatio = 2;
        await h.open(
          seed: (b) async {
            await seedBook(b);
            await b.setChosenPath(pathById('G'));
            await seedLog(b);
            for (final (name, topics, done) in [
              (
                'Clinic administration',
                ['Clinic templates', 'Letters', 'Outcomes', 'Booking without double-booking'],
                3,
              ),
              ('Clear writing at work', ['One idea per paragraph', 'Plain words', 'Subject lines'], 0),
            ]) {
              final c = await b.addCourse(name, today: '2026-10-01');
              for (final t in topics) {
                await b.addTopic(c, t);
              }
              final rows = await b.db.select(b.db.learnTopics).get();
              for (final t in rows.where((r) => r.courseId == c && topics.take(done).contains(r.title))) {
                await b.setTopicDone(t, true, today: '2026-10-02');
              }
            }
          },
        );
        await tester.pumpWidget(
          RepaintBoundary(
            key: key,
            child: ProviderScope(
              overrides: vidyaOverrides(h.session),
              retry: (_, _) => null,
              child: const VidyaApp(),
            ),
          ),
        );
        await h.waitFor(find.byTooltip('Not for me'));
        await h.settle();
        for (final page in ['home', 'courses', 'for-you', 'accreditations']) {
          if (page == 'courses') await h.go('All courses');
          if (page == 'for-you') await h.go('For you');
          if (page == 'accreditations') {
            await h.go('Accreditations');
            await h.waitFor(find.text('Certifications'));
          }
          final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final bytes = await tester.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: 2);
            return image.toByteData(format: ui.ImageByteFormat.png);
          });
          File('$out/full-$page-${wide ? 'desktop' : 'phone'}-${dark ? 'dark' : 'light'}.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(bytes!.buffer.asUint8List());
        }
        await h.close();
      }
    }
    tester.platformDispatcher.clearPlatformBrightnessTestValue();
    tester.view.reset();
    debugDisableShadows = true;
  });

  testWidgets('clinic scheduler screenshots', skip: out == null, (tester) async {
    await tester.runAsync(loadFonts);
    debugDisableShadows = false;
    final key = GlobalKey();
    const program = 'NHS administrator (Band 2 to 4)';
    for (final dark in [false, true]) {
      final mode = dark ? 'dark' : 'light';
      Future<void> shot(String name) async {
        final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final bytes = await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: tester.view.devicePixelRatio);
          return image.toByteData(format: ui.ImageByteFormat.png);
        });
        File('$out/clinic-$name-$mode.png')
          ..createSync(recursive: true)
          ..writeAsBytesSync(bytes!.buffer.asUint8List());
      }

      tester.platformDispatcher.platformBrightnessTestValue = dark ? Brightness.dark : Brightness.light;
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      final h = AppHarness(tester);
      late PracticeScenario scenario;
      await h.open(
        seed: (b) async {
          await b.addProgram(program, 'Learn the job', today: today());
          const game = ClinicSchedulerGame();
          final check = await b.startPlay(game, mode: checkMode, today: today(), seed: 7);
          final c = (await b.savedPlay(check))!.scenario;
          await b.choosePlay(check, lawfulClinicChoices(c), game.model, now: '2026-12-22T10:00:00Z');
          final run = await b.startPlay(game, mode: practiceMode, today: today(), seed: 8);
          scenario = (await b.savedPlay(run))!.scenario;
        },
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: ProviderScope(
            overrides: vidyaOverrides(h.session),
            retry: (_, _) => null,
            child: const VidyaApp(),
          ),
        ),
      );
      await h.settle();
      await h.go('All courses');
      await h.tapText(program);
      await h.tap(find.byKey(const Key('practice-tile-clinic-scheduler')));
      await shot('1-game');
      await h.tap(find.byKey(const Key('practice-continue')));
      await shot('2-ready');
      await h.tap(find.byKey(const Key('practice-begin')));
      await shot('3-slot');
      final lawful = lawfulClinicChoices(scenario);
      for (final (i, _) in lawful.indexed) {
        await h.tap(find.byKey(Key('choice-${i == 0 ? 'give-middle' : lawful[i]}')));
        if (i == 0) await shot('4-feedback');
        await h.tap(find.byKey(const Key('practice-next')));
      }
      await shot('5-results');
      await h.close();
    }
    tester.platformDispatcher.clearPlatformBrightnessTestValue();
    tester.view.reset();
    debugDisableShadows = true;
  });

  testWidgets('confidential call screenshots', skip: out == null, (tester) async {
    await tester.runAsync(loadFonts);
    debugDisableShadows = false;
    final key = GlobalKey();
    const program = 'NHS administrator (Band 2 to 4)';
    for (final dark in [false, true]) {
      final mode = dark ? 'dark' : 'light';
      Future<void> shot(String name) async {
        final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final bytes = await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: tester.view.devicePixelRatio);
          return image.toByteData(format: ui.ImageByteFormat.png);
        });
        File('$out/confidential-call-$name-$mode.png')
          ..createSync(recursive: true)
          ..writeAsBytesSync(bytes!.buffer.asUint8List());
      }

      tester.platformDispatcher.platformBrightnessTestValue = dark ? Brightness.dark : Brightness.light;
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      final h = AppHarness(tester);
      late PracticeScenario scenario;
      await h.open(
        seed: (b) async {
          await b.addProgram(program, 'Learn the job', today: today());
          const game = ConfidentialCallGame();
          final check = await b.startPlay(game, mode: checkMode, today: today(), seed: 7);
          final c = (await b.savedPlay(check))!.scenario;
          await b.choosePlay(check, lawfulConfidentialChoices(c), game.model, now: '2026-12-25T10:00:00Z');
          final run = await b.startPlay(game, mode: practiceMode, today: today(), seed: 8);
          scenario = (await b.savedPlay(run))!.scenario;
        },
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: ProviderScope(
            overrides: vidyaOverrides(h.session),
            retry: (_, _) => null,
            child: const VidyaApp(),
          ),
        ),
      );
      await h.settle();
      await h.go('All courses');
      await h.tapText(program);
      await h.tap(find.byKey(const Key('practice-tile-confidential-call')));
      await shot('1-game');
      await h.tap(find.byKey(const Key('practice-continue')));
      await shot('2-ready');
      await h.tap(find.byKey(const Key('practice-begin')));
      await shot('3-call');
      final lawful = lawfulConfidentialChoices(scenario);
      for (final (i, x) in scenario.steps.indexed) {
        final pick = i == 0 ? x.$2.choices.firstWhere((c) => c.id != lawful[i]).id : lawful[i];
        await h.tap(find.byKey(Key('choice-$pick')));
        if (i == 0) await shot('4-feedback');
        await h.tap(find.byKey(const Key('practice-next')));
      }
      await shot('5-results');
      await h.close();
    }
    tester.platformDispatcher.clearPlatformBrightnessTestValue();
    tester.view.reset();
    debugDisableShadows = true;
  });

  testWidgets('whos next screenshots', skip: out == null, (tester) async {
    await tester.runAsync(loadFonts);
    debugDisableShadows = false;
    final key = GlobalKey();
    const program = 'NHS administrator (Band 2 to 4)';
    for (final dark in [false, true]) {
      final mode = dark ? 'dark' : 'light';
      Future<void> shot(String name) async {
        final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final bytes = await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: tester.view.devicePixelRatio);
          return image.toByteData(format: ui.ImageByteFormat.png);
        });
        File('$out/whos-next-$name-$mode.png')
          ..createSync(recursive: true)
          ..writeAsBytesSync(bytes!.buffer.asUint8List());
      }

      tester.platformDispatcher.platformBrightnessTestValue = dark ? Brightness.dark : Brightness.light;
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      final h = AppHarness(tester);
      late PracticeScenario scenario;
      await h.open(
        seed: (b) async {
          await b.addProgram(program, 'Learn the job', today: today());
          const game = WhosNextGame();
          final check = await b.startPlay(game, mode: checkMode, today: today(), seed: 7);
          final c = (await b.savedPlay(check))!.scenario;
          await b.choosePlay(check, lawfulWhosNextChoices(c), game.model, now: '2026-12-26T10:00:00Z');
          final run = await b.startPlay(game, mode: practiceMode, today: today(), seed: 8);
          scenario = (await b.savedPlay(run))!.scenario;
        },
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: ProviderScope(
            overrides: vidyaOverrides(h.session),
            retry: (_, _) => null,
            child: const VidyaApp(),
          ),
        ),
      );
      await h.settle();
      await h.go('All courses');
      await h.tapText(program);
      await h.tap(find.byKey(const Key('practice-tile-whos-next')));
      await shot('1-game');
      await h.tap(find.byKey(const Key('practice-continue')));
      await shot('2-ready');
      await h.tap(find.byKey(const Key('practice-begin')));
      await shot('3-inbox');
      final lawful = lawfulWhosNextChoices(scenario);
      for (final (i, x) in scenario.steps.indexed) {
        final pick = i == 0 ? x.$2.choices.firstWhere((c) => c.id != lawful[i]).id : lawful[i];
        await h.tap(find.byKey(Key('choice-$pick')));
        if (i == 0) await shot('4-feedback');
        await h.tap(find.byKey(const Key('practice-next')));
      }
      await shot('5-results');
      await h.close();
    }
    tester.platformDispatcher.clearPlatformBrightnessTestValue();
    tester.view.reset();
    debugDisableShadows = true;
  });

  testWidgets('clean the list screenshots', skip: out == null, (tester) async {
    await tester.runAsync(loadFonts);
    debugDisableShadows = false;
    final key = GlobalKey();
    const program = 'NHS administrator (Band 2 to 4)';
    for (final dark in [false, true]) {
      final mode = dark ? 'dark' : 'light';
      Future<void> shot(String name) async {
        final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final bytes = await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: tester.view.devicePixelRatio);
          return image.toByteData(format: ui.ImageByteFormat.png);
        });
        File('$out/clean-the-list-$name-$mode.png')
          ..createSync(recursive: true)
          ..writeAsBytesSync(bytes!.buffer.asUint8List());
      }

      tester.platformDispatcher.platformBrightnessTestValue = dark ? Brightness.dark : Brightness.light;
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      final h = AppHarness(tester);
      late PracticeScenario scenario;
      await h.open(
        seed: (b) async {
          await b.addProgram(program, 'Learn the job', today: today());
          const game = CleanTheListGame();
          final check = await b.startPlay(game, mode: checkMode, today: today(), seed: 7);
          final c = (await b.savedPlay(check))!.scenario;
          await b.choosePlay(check, lawfulCleanListChoices(c), game.model, now: '2026-12-26T10:00:00Z');
          final run = await b.startPlay(game, mode: practiceMode, today: today(), seed: 8);
          scenario = (await b.savedPlay(run))!.scenario;
        },
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: ProviderScope(
            overrides: vidyaOverrides(h.session),
            retry: (_, _) => null,
            child: const VidyaApp(),
          ),
        ),
      );
      await h.settle();
      await h.go('All courses');
      await h.tapText(program);
      await h.tap(find.byKey(const Key('practice-tile-clean-the-list')));
      await shot('1-game');
      await h.tap(find.byKey(const Key('practice-continue')));
      await shot('2-ready');
      await h.tap(find.byKey(const Key('practice-begin')));
      await shot('3-list');
      final lawful = lawfulCleanListChoices(scenario);
      for (final (i, x) in scenario.steps.indexed) {
        final pick = i == 0 ? x.$2.choices.firstWhere((c) => c.id != lawful[i]).id : lawful[i];
        await h.tap(find.byKey(Key('choice-$pick')));
        if (i == 0) await shot('4-feedback');
        await h.tap(find.byKey(const Key('practice-next')));
      }
      await shot('5-results');
      await h.close();
    }
    tester.platformDispatcher.clearPlatformBrightnessTestValue();
    tester.view.reset();
    debugDisableShadows = true;
  });

  testWidgets('service desk queue screenshots', skip: out == null, (tester) async {
    await tester.runAsync(loadFonts);
    debugDisableShadows = false;
    final key = GlobalKey();
    const program = 'IT service management and business analysis';
    for (final dark in [false, true]) {
      final mode = dark ? 'dark' : 'light';
      Future<void> shot(String name) async {
        final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final bytes = await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: tester.view.devicePixelRatio);
          return image.toByteData(format: ui.ImageByteFormat.png);
        });
        File('$out/service-desk-queue-$name-$mode.png')
          ..createSync(recursive: true)
          ..writeAsBytesSync(bytes!.buffer.asUint8List());
      }

      tester.platformDispatcher.platformBrightnessTestValue = dark ? Brightness.dark : Brightness.light;
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      final h = AppHarness(tester);
      late PracticeScenario scenario;
      await h.open(
        seed: (b) async {
          await b.addProgram(program, 'Learn service desk skills', today: today());
          const game = ServiceDeskQueueGame();
          final check = await b.startPlay(game, mode: checkMode, today: today(), seed: 7);
          final c = (await b.savedPlay(check))!.scenario;
          await b.choosePlay(check, lawfulServiceDeskChoices(c), game.model, now: '2026-12-26T10:00:00Z');
          final run = await b.startPlay(game, mode: practiceMode, today: today(), seed: 8);
          scenario = (await b.savedPlay(run))!.scenario;
        },
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: ProviderScope(
            overrides: vidyaOverrides(h.session),
            retry: (_, _) => null,
            child: const VidyaApp(),
          ),
        ),
      );
      await h.settle();
      await h.go('All courses');
      await h.tapText(program);
      await h.tap(find.byKey(const Key('practice-tile-service-desk-queue')));
      await shot('1-game');
      await h.tap(find.byKey(const Key('practice-continue')));
      await shot('2-ready');
      await h.tap(find.byKey(const Key('practice-begin')));
      await shot('3-queue');
      final lawful = lawfulServiceDeskChoices(scenario);
      for (final (i, x) in scenario.steps.indexed) {
        final pick = i == 0 ? x.$2.choices.firstWhere((c) => c.id != lawful[i]).id : lawful[i];
        await h.tap(find.byKey(Key('choice-$pick')));
        if (i == 0) await shot('4-feedback');
        await h.tap(find.byKey(const Key('practice-next')));
      }
      await shot('5-results');
      await h.close();
    }
    tester.platformDispatcher.clearPlatformBrightnessTestValue();
    tester.view.reset();
    debugDisableShadows = true;
  });

  testWidgets('data quality detective screenshots', skip: out == null, (tester) async {
    await tester.runAsync(loadFonts);
    debugDisableShadows = false;
    final key = GlobalKey();
    const program = 'Data skills at work: Excel, Power BI and SQL';
    for (final dark in [false, true]) {
      final mode = dark ? 'dark' : 'light';
      Future<void> shot(String name) async {
        final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final bytes = await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: tester.view.devicePixelRatio);
          return image.toByteData(format: ui.ImageByteFormat.png);
        });
        File('$out/data-quality-detective-$name-$mode.png')
          ..createSync(recursive: true)
          ..writeAsBytesSync(bytes!.buffer.asUint8List());
      }

      tester.platformDispatcher.platformBrightnessTestValue = dark ? Brightness.dark : Brightness.light;
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      final h = AppHarness(tester);
      late PracticeScenario scenario;
      await h.open(
        seed: (b) async {
          await b.addProgram(program, 'Master data quality', today: today());
          const game = DataQualityDetectiveGame();
          final check = await b.startPlay(game, mode: checkMode, today: today(), seed: 7);
          final c = (await b.savedPlay(check))!.scenario;
          await b.choosePlay(check, lawfulDataQualityChoices(c), game.model, now: '2026-12-26T10:00:00Z');
          final run = await b.startPlay(game, mode: practiceMode, today: today(), seed: 8);
          scenario = (await b.savedPlay(run))!.scenario;
        },
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: ProviderScope(
            overrides: vidyaOverrides(h.session),
            retry: (_, _) => null,
            child: const VidyaApp(),
          ),
        ),
      );
      await h.settle();
      await h.go('All courses');
      await h.tapText(program);
      await h.tap(find.byKey(const Key('practice-tile-data-quality-detective')));
      await shot('1-game');
      await h.tap(find.byKey(const Key('practice-continue')));
      await shot('2-ready');
      await h.tap(find.byKey(const Key('practice-begin')));
      await shot('3-dataset');
      final lawful = lawfulDataQualityChoices(scenario);
      for (final (i, x) in scenario.steps.indexed) {
        final pick = i == 0 ? x.$2.choices.firstWhere((c) => c.id != lawful[i]).id : lawful[i];
        await h.tap(find.byKey(Key('choice-$pick')));
        if (i == 0) await shot('4-feedback');
        await h.tap(find.byKey(const Key('practice-next')));
      }
      await shot('5-results');
      await h.close();
    }
    tester.platformDispatcher.clearPlatformBrightnessTestValue();
    tester.view.reset();
    debugDisableShadows = true;
  });

  testWidgets('clinical safety hazard log screenshots', skip: out == null, (tester) async {
    await tester.runAsync(loadFonts);
    debugDisableShadows = false;
    final key = GlobalKey();
    const program = 'NHS and HSC digital roles';
    for (final dark in [false, true]) {
      final mode = dark ? 'dark' : 'light';
      Future<void> shot(String name) async {
        final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final bytes = await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: tester.view.devicePixelRatio);
          return image.toByteData(format: ui.ImageByteFormat.png);
        });
        File('$out/clinical-safety-hazard-log-$name-$mode.png')
          ..createSync(recursive: true)
          ..writeAsBytesSync(bytes!.buffer.asUint8List());
      }

      tester.platformDispatcher.platformBrightnessTestValue = dark ? Brightness.dark : Brightness.light;
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      final h = AppHarness(tester);
      late PracticeScenario scenario;
      await h.open(
        seed: (b) async {
          await b.addProgram(program, 'Move into NHS digital', today: today());
          const game = ClinicalSafetyHazardLogGame();
          final check = await b.startPlay(game, mode: checkMode, today: today(), seed: 7);
          final c = (await b.savedPlay(check))!.scenario;
          await b.choosePlay(check, lawfulClinicalSafetyChoices(c), game.model, now: '2026-12-26T10:00:00Z');
          final run = await b.startPlay(game, mode: practiceMode, today: today(), seed: 8);
          scenario = (await b.savedPlay(run))!.scenario;
        },
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: ProviderScope(
            overrides: vidyaOverrides(h.session),
            retry: (_, _) => null,
            child: const VidyaApp(),
          ),
        ),
      );
      await h.settle();
      await h.go('All courses');
      await h.tapText(program);
      await h.tap(find.byKey(const Key('practice-tile-clinical-safety-hazard-log')));
      await shot('1-game');
      await h.tap(find.byKey(const Key('practice-continue')));
      await shot('2-ready');
      await h.tap(find.byKey(const Key('practice-begin')));
      await shot('3-system');
      final lawful = lawfulClinicalSafetyChoices(scenario);
      for (final (i, x) in scenario.steps.indexed) {
        final pick = i == 0 ? x.$2.choices.firstWhere((c) => c.id != lawful[i]).id : lawful[i];
        await h.tap(find.byKey(Key('choice-$pick')));
        if (i == 0) await shot('4-feedback');
        await h.tap(find.byKey(const Key('practice-next')));
      }
      await shot('5-results');
      await h.close();
    }
    tester.platformDispatcher.clearPlatformBrightnessTestValue();
    tester.view.reset();
    debugDisableShadows = true;
  });

  // The daily check-in, the career pathway and the weekly review, on a phone,
  // light and dark. Only with VIDYA_SHOTS, like the rest.
  testWidgets('daily and pathway screenshots', skip: out == null, (tester) async {
    await tester.runAsync(loadFonts);
    debugDisableShadows = false;
    final key = GlobalKey();

    Future<void> shot(String name) async {
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final bytes = await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: tester.view.devicePixelRatio);
        return image.toByteData(format: ui.ImageByteFormat.png);
      });
      File('$out/daily-$name.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes!.buffer.asUint8List());
    }

    Future<void> seed(LearningBook b) async {
      await seedBook(b, today: today());
      await b.addLearned(['What a pre-mortem is', 'Reversible and one-way decisions'], today: today());
      await b.setChosenPath(pathById('B'));
      await b.addProgram('Data skills at work: Excel, Power BI and SQL', '', today: today());
    }

    for (final dark in [false, true]) {
      tester.platformDispatcher.platformBrightnessTestValue = dark ? Brightness.dark : Brightness.light;
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      final h = AppHarness(tester);
      await h.open(seed: seed);
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: ProviderScope(
            overrides: vidyaOverrides(h.session),
            retry: (_, _) => null,
            child: const VidyaApp(),
          ),
        ),
      );
      await h.settle();
      final mode = dark ? 'dark' : 'light';
      await h.tap(find.byKey(const Key('today-check-in')));
      await shot('checkin-$mode');
      await h.go('Progress');
      await tester.ensureVisible(find.text('See the route'));
      await h.settle();
      await h.tapText('See the route');
      await shot('pathway-$mode');
      await h.go('Home');
      await h.tap(find.byKey(const Key('today-check-in')));
      await tester.ensureVisible(find.text('Weekly review'));
      await h.settle();
      await h.tapText('Weekly review');
      await shot('week-review-$mode');
      await h.close();
    }
    tester.platformDispatcher.clearPlatformBrightnessTestValue();
    tester.view.reset();
    debugDisableShadows = true;
  });

  // "From your work" (L8): Sachiva's synthetic work log on Home, its page,
  // Settings and the framework page, on a phone and a desktop, light and
  // dark. Only with VIDYA_SHOTS, like the rest.
  testWidgets('work log screenshots', skip: out == null, (tester) async {
    await tester.runAsync(loadFonts);
    debugDisableShadows = false;
    final key = GlobalKey();

    Future<void> shot(String name) async {
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final bytes = await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: tester.view.devicePixelRatio);
        return image.toByteData(format: ui.ImageByteFormat.png);
      });
      File('$out/worklog-$name.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes!.buffer.asUint8List());
    }

    Future<void> seed(LearningBook b) async {
      await seedBook(b, today: today());
      await seedLog(b);
      await b.importCurriculum(
        parseCurriculum(
          jsonEncode({
            'format': 'vidya-curriculum',
            'version': 3,
            'program': {'title': 'Band 4 admin'},
            'framework': {
              'id': 'admin-ksf',
              'name': 'Admin KSF (made up)',
              'status': 'final',
              'standards': [
                {'id': 'communication', 'title': 'Communicating well'},
                {'id': 'accuracy', 'title': 'Getting details right'},
              ],
            },
            'courses': [
              {
                'title': 'Admin basics',
                'topics': [
                  {'title': 'Letters'},
                ],
              },
            ],
          }),
        ),
        today: today(),
      );
    }

    for (final (size, ratio, form) in [
      (const Size(1170, 2532), 3.0, 'phone'),
      (const Size(1400, 900), 1.0, 'desktop'),
    ]) {
      for (final dark in [false, true]) {
        tester.platformDispatcher.platformBrightnessTestValue = dark ? Brightness.dark : Brightness.light;
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = ratio;
        final h = AppHarness(tester);
        await h.open(seed: seed);
        await tester.pumpWidget(
          RepaintBoundary(
            key: key,
            child: ProviderScope(
              overrides: [
                ...vidyaOverrides(h.session),
                // Settings checks the device, with a 15-second limit.
                deviceFactsProvider.overrideWith((ref) async => const DeviceFacts()),
              ],
              retry: (_, _) => null,
              child: const VidyaApp(),
            ),
          ),
        );
        await h.settle();
        final tag = '$form-${dark ? 'dark' : 'light'}';
        await tester.ensureVisible(find.byKey(const Key('home-suggested')));
        await h.settle();
        await shot('home-$tag');
        await h.go('For you');
        // The work log loads from the disk; a busy computer needs longer.
        for (var i = 0; i < 20 && find.byKey(const Key('worklog-see-all')).evaluate().isEmpty; i++) {
          await h.settle();
        }
        await h.tap(find.byKey(const Key('worklog-see-all')));
        await shot('page-$tag');
        await tester.ensureVisible(find.byKey(const Key('worklog-milestones')));
        await h.settle();
        await shot('milestones-$tag');
        await tester.pageBack();
        await h.settle();
        await h.go('Settings');
        await tester.ensureVisible(find.byKey(const Key('worklog-settings')));
        await h.settle();
        await shot('settings-$tag');
        await h.go('All courses');
        await h.tapText('Band 4 admin');
        await h.tap(find.byKey(const Key('framework-tile')));
        await tester.ensureVisible(find.byKey(const Key('framework-work-communication')));
        await h.settle();
        await shot('framework-$tag');
        await h.close();
      }
    }
    tester.platformDispatcher.clearPlatformBrightnessTestValue();
    tester.view.reset();
    debugDisableShadows = true;
  });
}
