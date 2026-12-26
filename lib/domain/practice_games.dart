/// The practice games Vidya ships (see practice.dart), and which program
/// pages offer them.
library;

import 'clean_the_list.dart';
import 'clinic_scheduler.dart';
import 'clinical_safety_hazard_log.dart';
import 'confidential_call.dart';
import 'data_quality_detective.dart';
import 'practice.dart';
import 'rtt_clock.dart';
import 'service_desk_queue.dart';
import 'whos_next.dart';

const practiceGames = <PracticeGame>[
  RttClockGame(),
  ClinicSchedulerGame(),
  ConfidentialCallGame(),
  WhosNextGame(),
  CleanTheListGame(),
  ServiceDeskQueueGame(),
  DataQualityDetectiveGame(),
  ClinicalSafetyHazardLogGame(),
];

/// The game with [id], null when there is none.
PracticeGame? practiceGame(String id) => practiceGames.where((g) => g.id == id).firstOrNull;

/// The games a program titled [programTitle] offers.
List<PracticeGame> gamesFor(String programTitle) => [
  for (final g in practiceGames)
    if (g.programs.contains(programTitle.trim().toLowerCase())) g,
];
