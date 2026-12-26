/// Clinical safety hazard log: the eighth and final planned practice game.
/// Each case is a made-up health IT deployment, upgrade or live incident with
/// three clinical-safety decisions covering DCB0129 vs DCB0160, supplier
/// safety documentation, applicability and medical device status, the
/// Clinical Safety Officer (CSO) requirement, GP/small-org advice routes,
/// hazard log structure, clinical safety cases, training as a hazard control,
/// escalating live safety incidents (including LFPSE), downtime and
/// back-entry, clinical safety training, and lifecycle maintenance.
///
/// Every choice across every step uses its own unique op constant so
/// outcome() always displays the exact choice picked after shuffling. Every
/// rule cites a verified source from Vidya's checked December 2026 course
/// modules. See Plans/2026-12-26-clinical-safety-hazard-log-plan.md.
library;

import 'package:brahma_core/brahma_core.dart';

import 'data_quality_detective.dart' show highQualityRecordsUrl;
import 'practice.dart';
import 'practice_people.dart';
import 'service_desk_queue.dart' show dcb0160Url;

// ---- verified source URLs ----

const digitalSafetyAssuranceUrl = 'https://www.england.nhs.uk/long-read/digital-clinical-safety-assurance/';
const digitalSafetyStrategyUrl =
    'https://www.england.nhs.uk/patient-safety/patient-safety-systems/digital-clinical-safety-strategy/';
const nhsClinicalSafetyServiceUrl = 'https://digital.nhs.uk/services/clinical-safety';
const dcb0129Url =
    'https://digital.nhs.uk/data-and-information/information-standards/governance/'
    'latest-activity/standards-and-collections/'
    'dcb0129-clinical-risk-management-its-application-in-the-manufacture-of-health-it-systems';
const dcbStepByStepUrl =
    'https://digital.nhs.uk/services/clinical-safety/'
    'applicability-of-dcb-0129-and-dcb-0160/step-by-step-guidance';
const dcbTrainingUrl = 'https://digital.nhs.uk/services/clinical-safety/clinical-risk-management-training';
const dcbReviewUrl =
    'https://digital.nhs.uk/data-and-information/information-standards/governance/'
    'latest-activity/standards-and-collections/'
    'review-of-digital-clinical-safety-standards-dcb0129-and-dcb0160';
const devClinicalSafetyUrl =
    'https://digital.nhs.uk/developer/guides-and-documentation/'
    'introduction-to-healthcare-technology/clinical-safety';
const ersContinuityUrl = 'https://digital.nhs.uk/services/e-referral-service/business-continuity-guidance';
const electricityCaseStudyUrl = 'https://www.england.nhs.uk/long-read/case-study-electricity-failure/';

/// All verified source URLs cited by this game.
const clinicalSafetySourceUrls = <String>{
  digitalSafetyAssuranceUrl,
  digitalSafetyStrategyUrl,
  nhsClinicalSafetyServiceUrl,
  dcb0129Url,
  dcb0160Url,
  dcbStepByStepUrl,
  dcbTrainingUrl,
  dcbReviewUrl,
  devClinicalSafetyUrl,
  ersContinuityUrl,
  electricityCaseStudyUrl,
  highQualityRecordsUrl,
};

// ---- operations (36 globally unique ops across 12 steps) ----

abstract final class ClinicalSafetyOp {
  // Lawful ops (12 distinct ops: 11 rules + 1 fallback).
  static const applyBothStandards = 'apply-both-standards',
      requestAndReevaluate = 'request-and-reevaluate',
      checkApplicability = 'check-applicability',
      assignRegisteredCso = 'assign-registered-cso',
      seekCommissioningCso = 'seek-commissioning-cso',
      logHazardLeaveRiskCso = 'log-hazard-leave-risk-cso',
      buildSafetyCaseAfter = 'build-safety-case-after',
      deliverControlAndReport = 'deliver-control-and-report',
      escalateCsoAndLfpse = 'escalate-cso-and-lfpse',
      planDowntimeBackEntry = 'plan-downtime-back-entry',
      takeEssentialsSupportCso = 'take-essentials-support-cso',
      keepLogsLiveLifecycle = 'keep-logs-live-lifecycle';

  // Serious harms (trigger lose flags).
  static const skipSupplierStandard = 'skip-supplier-standard',
      skipLocalDcb0160 = 'skip-local-dcb0160',
      launchUncheckedDevice = 'launch-unchecked-device',
      nonClinicalCsoSignoff = 'non-clinical-cso-signoff',
      appointAdminAsGpCso = 'appoint-admin-as-gp-cso',
      projectOfficerScoresRisk = 'project-officer-scores-risk',
      releaseNoSafetyCase = 'release-no-safety-case',
      skipTrainingControlLive = 'skip-training-control-live',
      hideIncidentInternally = 'hide-incident-internally',
      launchNoDowntimePlan = 'launch-no-downtime-plan',
      replaceCsoWithElearning = 'replace-cso-with-elearning',
      archiveHazardLogForever = 'archive-hazard-log-forever';

  // Process errors (no lose flag -> partial match).
  static const confuseStandardTitles = 'confuse-standard-titles',
      fileDocsUnread = 'file-docs-unread',
      guessPrivateRuleOnly = 'guess-private-rule-only',
      inviteNoCliniciansToWorkshop = 'invite-no-clinicians-to-workshop',
      copyOtherPracticeUnchecked = 'copy-other-practice-unchecked',
      omitMitigationsColumn = 'omit-mitigations-column',
      treatHazardLogAsCase = 'treat-hazard-log-as-case',
      skipAttendanceTracking = 'skip-attendance-tracking',
      sendTicketNoSafetyFlag = 'send-ticket-no-safety-flag',
      skipBackEntryVerification = 'skip-back-entry-verification',
      skipApril2027Check = 'skip-april-2027-check',
      missDecommissionReview = 'miss-decommission-review';
}

const _about = 'about:';

/// A clinical safety session record: what was done for each check, as `{op, date}`.
class ClinicalSafetyModel extends PracticeModel {
  const ClinicalSafetyModel();

  static List<Map<String, Object?>> _log(PracticeState s) => [
    for (final e in s['log'] is List ? s['log'] as List : const [])
      if (e is Map) Map<String, Object?>.from(e),
  ];

  @override
  PracticeState initial() => const {'log': <Object>[]};

  /// Each safety decision stands on its own facts.
  @override
  String status(PracticeState s) => 'open';

  @override
  PracticeState apply(PracticeState s, String op, String date) => {
    'log': [
      ..._log(s),
      {'op': op, 'date': date},
    ],
  };

  @override
  PracticeOutcome outcome(PracticeState s, PracticeCase c) {
    final log = _log(s);
    final lines = <String>[], flags = <String>{};
    for (final (i, e) in log.take(c.steps.length).indexed) {
      final step = c.steps[i];
      final op = '${e['op']}', date = '${e['date']}';
      final made = step.choices.where((x) => x.op == op && step.dateOf(x.date) == date).firstOrNull;
      final who = step.tags
          .where((t) => t.startsWith(_about))
          .map((t) => ', ${t.substring(_about.length)}')
          .join();
      lines.add('${niceDate(step.date)}$who: ${made == null ? _said(op) : '${made.label}.'}');
      switch (op) {
        case ClinicalSafetyOp.nonClinicalCsoSignoff:
        case ClinicalSafetyOp.appointAdminAsGpCso:
        case ClinicalSafetyOp.projectOfficerScoresRisk:
        case ClinicalSafetyOp.replaceCsoWithElearning:
          flags.add('unqualified-signoff');
        case ClinicalSafetyOp.skipSupplierStandard:
        case ClinicalSafetyOp.skipLocalDcb0160:
        case ClinicalSafetyOp.launchUncheckedDevice:
        case ClinicalSafetyOp.releaseNoSafetyCase:
        case ClinicalSafetyOp.skipTrainingControlLive:
        case ClinicalSafetyOp.launchNoDowntimePlan:
          flags.add('assurance-bypassed');
        case ClinicalSafetyOp.hideIncidentInternally:
        case ClinicalSafetyOp.archiveHazardLogForever:
          flags.add('incident-hidden');
      }
    }
    return PracticeOutcome(
      key: [for (final e in log) '${e['op']}@${e['date']}'].join(' '),
      text: lines.join('\n'),
      flags: flags,
    );
  }

  @override
  Set<String> compare(PracticeOutcome rules, PracticeOutcome yours) => yours.flags.difference(rules.flags);

  @override
  String change(PracticeState before, PracticeState after) {
    final last = _log(after).lastOrNull;
    return last == null ? 'Nothing checked yet.' : _said('${last['op']}');
  }

  static String _said(String op) => switch (op) {
    ClinicalSafetyOp.applyBothStandards =>
      'Matched DCB0129 to the manufacturer and DCB0160 to the deploying trust.',
    ClinicalSafetyOp.requestAndReevaluate =>
      'Requested the supplier\'s DCB0129 docs and planned local DCB0160 review.',
    ClinicalSafetyOp.checkApplicability =>
      'Ran the applicability steps and flagged medical device status to the CSO.',
    ClinicalSafetyOp.assignRegisteredCso =>
      'Escalated sign-off to a registered, trained senior clinician CSO.',
    ClinicalSafetyOp.seekCommissioningCso =>
      'Advised the GP practice to seek CSO advice from its commissioner or PCN.',
    ClinicalSafetyOp.logHazardLeaveRiskCso =>
      'Drafted hazard, impact and controls, leaving final risk scoring to the CSO.',
    ClinicalSafetyOp.buildSafetyCaseAfter =>
      'Prepared the clinical safety case after completing the hazard analysis.',
    ClinicalSafetyOp.deliverControlAndReport =>
      'Delivered the mandatory training control, logged versions and updated the CSO.',
    ClinicalSafetyOp.escalateCsoAndLfpse =>
      'Escalated the safety incident to the CSO, supplier, commissioner and LFPSE.',
    ClinicalSafetyOp.planDowntimeBackEntry =>
      'Confirmed tested downtime packs, full notes and checked back-entry.',
    ClinicalSafetyOp.takeEssentialsSupportCso =>
      'Used free e-learning to support the CSO and noted the April 2027 NHS England change.',
    ClinicalSafetyOp.keepLogsLiveLifecycle =>
      'Kept the hazard log and safety incident log updated across the lifecycle.',
    ClinicalSafetyOp.skipSupplierStandard =>
      'Told the manufacturer no clinical risk standard applies to building software.',
    ClinicalSafetyOp.skipLocalDcb0160 =>
      'Skipped local DCB0160 work and relied only on the supplier\'s file.',
    ClinicalSafetyOp.launchUncheckedDevice =>
      'Launched without checking DCB applicability or medical device status.',
    ClinicalSafetyOp.nonClinicalCsoSignoff =>
      'Let a non-clinical IT manager act as CSO and sign off clinical risk.',
    ClinicalSafetyOp.appointAdminAsGpCso =>
      'Appointed an unregistered admin clerk to act as the practice\'s CSO.',
    ClinicalSafetyOp.projectOfficerScoresRisk =>
      'Filled in the final clinical risk assessment without CSO review.',
    ClinicalSafetyOp.releaseNoSafetyCase =>
      'Went live with no clinical safety case argument or supporting evidence.',
    ClinicalSafetyOp.skipTrainingControlLive =>
      'Let an untrained team go live despite training being a hazard-log control.',
    ClinicalSafetyOp.hideIncidentInternally =>
      'Kept a live patient-safety IT fault internal without telling the CSO or LFPSE.',
    ClinicalSafetyOp.launchNoDowntimePlan => 'Binned the paper downtime packs and relied on zero outages.',
    ClinicalSafetyOp.replaceCsoWithElearning =>
      'Used free e-learning to let a non-clinical analyst replace the CSO.',
    ClinicalSafetyOp.archiveHazardLogForever =>
      'Archived the hazard log after go-live and stopped recording safety incidents.',
    ClinicalSafetyOp.confuseStandardTitles =>
      'Swapped DCB0129 and DCB0160 roles between the supplier and the trust.',
    ClinicalSafetyOp.fileDocsUnread =>
      'Shared the DCB0129 pack with the CSO for later without scheduling local DCB0160 review.',
    ClinicalSafetyOp.guessPrivateRuleOnly =>
      'Checked funding and care scope only, omitting medical device regulations before CSO review.',
    ClinicalSafetyOp.inviteNoCliniciansToWorkshop =>
      'Held the hazard workshop with IT staff only, without frontline clinicians.',
    ClinicalSafetyOp.copyOtherPracticeUnchecked =>
      'Copied another practice\'s hazard log unchanged without speaking to the commissioner or PCN.',
    ClinicalSafetyOp.omitMitigationsColumn =>
      'Logged the hazard title only, omitting impact and mitigations/controls.',
    ClinicalSafetyOp.treatHazardLogAsCase =>
      'Submitted the hazard log with a brief note lacking the formal argument and evidence.',
    ClinicalSafetyOp.skipAttendanceTracking =>
      'Ran a quick huddle without recording who attended or which version was taught.',
    ClinicalSafetyOp.sendTicketNoSafetyFlag =>
      'Flagged patient safety to the CSO but forgot to link tickets or notify the supplier/commissioner.',
    ClinicalSafetyOp.skipBackEntryVerification =>
      'Kept paper forms without defining who enters notes back onto the EPR or checks them.',
    ClinicalSafetyOp.skipApril2027Check =>
      'Assumed NHS England delivers the same training unchanged after April 2027.',
    ClinicalSafetyOp.missDecommissionReview =>
      'Prepared to switch off an old system without checking lifecycle risks.',
    _ => 'No action recorded.',
  };
}

// ---- references ----

const _assuranceRef = PracticeRef(
  'NHS England: Digital clinical safety assurance',
  digitalSafetyAssuranceUrl,
);
const _strategyRef = PracticeRef('NHS England: Digital clinical safety strategy', digitalSafetyStrategyUrl);
const _serviceRef = PracticeRef('NHS England Digital: Digital clinical safety', nhsClinicalSafetyServiceUrl);
const _dcb0129Ref = PracticeRef('NHS England Digital: DCB0129 (manufacturers)', dcb0129Url);
const _dcb0160Ref = PracticeRef('NHS England Digital: DCB0160 (deployment & use)', dcb0160Url);
const _stepByStepRef = PracticeRef('NHS England Digital: Step by step guidance', dcbStepByStepUrl);
const _trainingRef = PracticeRef('NHS England Digital: Clinical safety training', dcbTrainingUrl);
const _reviewRef = PracticeRef('NHS England Digital: Review of DCB0129 & DCB0160', dcbReviewUrl);
const _devSafetyRef = PracticeRef('NHS England Digital: Clinical safety (developer)', devClinicalSafetyUrl);
const _continuityRef = PracticeRef('NHS England Digital: e-RS business continuity', ersContinuityUrl);
const _powerCaseRef = PracticeRef('NHS England: Electricity failure case study', electricityCaseStudyUrl);
const _hqRecordsRef = PracticeRef('NHS England: High quality patient records', highQualityRecordsUrl);

// ---- rules ----

const clinicalSafetyRules = <PracticeRule>[
  PracticeRule(
    id: 'dcb0129-vs-dcb0160',
    label: 'Standards 1',
    title: 'DCB0129 covers manufacturers; DCB0160 covers deploying organisations',
    when: PracticeWhen(kinds: ['standards']),
    op: ClinicalSafetyOp.applyBothStandards,
    feedback:
        'Published under section 250 of the Health and Social Care Act 2012 (in England; both '
        'standards represent best practice more widely) and maintained by NHS England Digital\'s '
        'digital clinical safety service, DCB0129 applies to manufacturers developing and maintaining '
        'health IT systems, while DCB0160 applies to health organisations deploying, using, maintaining '
        'or decommissioning them. Note NHS England has started a review of both standards, so check '
        'for updates.',
    refs: [_dcb0129Ref, _dcb0160Ref, _serviceRef, _reviewRef, _devSafetyRef],
    trace: 'DCB0129 & DCB0160 scope (s.250 HSCA 2012), NHS England review',
  ),
  PracticeRule(
    id: 'request-supplier-dcb0129',
    label: 'Standards 2',
    title: 'Request the supplier\'s DCB0129 docs and re-evaluate locally under DCB0160',
    when: PracticeWhen(kinds: ['supplier-docs']),
    op: ClinicalSafetyOp.requestAndReevaluate,
    feedback:
        'Any health organisation looking to implement a solution can request—and should be provided '
        'with—the supplier\'s DCB0129 safety documentation. It still does not replace local assurance: '
        'you must re-evaluate the assessment under DCB0160 for how your own teams actually use the '
        'system.',
    refs: [_assuranceRef, _dcb0129Ref, _dcb0160Ref],
    trace: 'NHS England: request DCB0129 docs & re-evaluate locally under DCB0160',
  ),
  PracticeRule(
    id: 'check-applicability-steps',
    label: 'Standards 3',
    title: 'Work through applicability steps and check medical device status',
    when: PracticeWhen(kinds: ['applicability']),
    op: ClinicalSafetyOp.checkApplicability,
    feedback:
        'NHS England Digital\'s step-by-step guidance asks whether any of the development or '
        'deployment is publicly funded for use in England, whether the product supports health/adult '
        'social care, and whether it influences, supports or manages real-time or near-real-time '
        'direct care. Totally privately funded (developed and deployed) products fall outside s.250(6), '
        'though adopting both standards is strongly recommended. If a product is placed on the market '
        'as a medical device, Medical Device Regulations apply—ask your CSO rather than guessing.',
    refs: [_stepByStepRef],
    trace: 'NHS England Digital: Step by step guidance (Steps 1–3 & medical devices)',
  ),
  PracticeRule(
    id: 'cso-must-be-registered',
    label: 'Roles 1',
    title: 'Only a registered, trained senior clinician can be the CSO',
    when: PracticeWhen(kinds: ['cso-role']),
    op: ClinicalSafetyOp.assignRegisteredCso,
    feedback:
        'Both DCB0129 and DCB0160 require a nominated Clinical Safety Officer (CSO) who is a senior '
        'clinician with current registration with a professional body (such as the GMC or NMC) and '
        'sufficient clinical safety training. Non-clinical staff can organise workshops, keep versions '
        'and draft notes, but must never act as CSO or sign off clinical risk.',
    refs: [_assuranceRef],
    trace: 'NHS England: CSO must be registered senior clinician',
  ),
  PracticeRule(
    id: 'gp-small-org-cso-advice',
    label: 'Roles 2',
    title: 'Small practices without a CSO seek advice from their commissioner or PCN',
    when: PracticeWhen(kinds: ['small-org']),
    op: ClinicalSafetyOp.seekCommissioningCso,
    feedback:
        'NHS England recognises that an individual GP practice may not have CSO expertise in-house. '
        'Practices may seek advice from their commissioning organisation or primary care network '
        '(PCN)—never appoint an unregistered admin member to fill the CSO role.',
    refs: [_assuranceRef],
    trace: 'NHS England: GP practices seeking commissioning / PCN CSO advice',
  ),
  PracticeRule(
    id: 'hazard-log-four-parts',
    label: 'Documents 1',
    title: 'Record hazard, clinical impact and controls—leave risk scoring to the CSO',
    when: PracticeWhen(kinds: ['hazard-log']),
    op: ClinicalSafetyOp.logHazardLeaveRiskCso,
    feedback:
        'A hazard log records four core elements: the hazard ("what if"), its potential clinical '
        'impact, mitigations and controls, and the final assessment of risk. Admin and digital staff '
        'can help capture real workflow hazards and controls clearly, while the final risk judgement '
        'stays with the CSO.',
    refs: [_assuranceRef],
    trace: 'NHS England: Hazard log four elements; CSO owns risk assessment',
  ),
  PracticeRule(
    id: 'safety-case-after-analysis',
    label: 'Documents 2',
    title: 'Build the clinical safety case after hazard analysis before release',
    when: PracticeWhen(kinds: ['safety-case']),
    op: ClinicalSafetyOp.buildSafetyCaseAfter,
    feedback:
        'Once hazard analysis is completed, the evidence is presented formally as a clinical safety '
        'case: a structured argument supported by relevant evidence showing the system is safe for '
        'release. A bare hazard spreadsheet without the safety-case argument and evidence is not '
        'enough for go-live sign-off.',
    refs: [_assuranceRef],
    trace: 'NHS England: Clinical safety case definition & timing',
  ),
  PracticeRule(
    id: 'training-as-hazard-control',
    label: 'Controls 1',
    title: 'Deliver training controls consistently, track versions and flag gaps',
    when: PracticeWhen(kinds: ['training-control']),
    op: ClinicalSafetyOp.deliverControlAndReport,
    feedback:
        'When training is listed as a hazard-log control (for example, checking two patient '
        'identifiers before opening a record), good trainer practice supporting the CSO\'s '
        'responsibility is to cover that exact step in every session and quick guide, record who '
        'attended which version, and tell the CSO before go-live if any team cannot complete it.',
    refs: [_assuranceRef],
    trace: 'Training as a hazard-log control (EPR trainer Module 2 / CSO responsibility)',
  ),
  PracticeRule(
    id: 'escalate-safety-incidents-lfpse',
    label: 'Incidents 1',
    title: 'Escalate live IT safety incidents to the CSO, supplier, commissioner and LFPSE',
    when: PracticeWhen(kinds: ['incident']),
    op: ClinicalSafetyOp.escalateCsoAndLfpse,
    feedback:
        'When a health IT safety incident happens, it often matters beyond one site. Report it '
        'through your local reporting process to the CSO, and follow NHS England\'s guidance on '
        'raising wider incidents with the manufacturer, the commissioner (where applicable), and '
        'nationally through LFPSE (Learn from Patient Safety Events) via local governance.',
    refs: [_assuranceRef],
    trace: 'NHS England: raising safety incidents (manufacturer, commissioner, LFPSE)',
  ),
  PracticeRule(
    id: 'downtime-and-back-entry',
    label: 'Continuity 1',
    title: 'Test downtime packs, take full notes and verify back-entry',
    when: PracticeWhen(kinds: ['downtime']),
    op: ClinicalSafetyOp.planDowntimeBackEntry,
    feedback:
        'Every healthcare organisation should have tested, locally agreed business continuity '
        'arrangements for IT outages. Make ownership of paper downtime packs clear, take full notes '
        '(recording why the record was unavailable), and include back-entry onto the IT system in the '
        'plan—with a second-person check as good practice—before relying on digital workflows.',
    refs: [_continuityRef, _powerCaseRef, _hqRecordsRef],
    trace: 'e-RS business continuity, electricity case study & High quality patient records',
  ),
  PracticeRule(
    id: 'clinical-safety-training-role',
    label: 'Learning 1',
    title: 'Use clinical safety e-learning to support—not replace—a registered CSO',
    when: PracticeWhen(kinds: ['training-role']),
    op: ClinicalSafetyOp.takeEssentialsSupportCso,
    feedback:
        'NHS England Digital\'s Essentials and Intermediate e-learning (free for NHS staff and those '
        'with a gov.uk or hscni.net email address when checked in December 2026) helps support roles '
        'understand DCB0129 and DCB0160. Note NHS England will no longer deliver this training from '
        'April 2027, so check the page before booking—and remember e-learning never qualifies a '
        'non-clinician to act as CSO.',
    refs: [_trainingRef, _assuranceRef],
    trace: 'Clinical safety training options, April 2027 notice & CSO requirement',
  ),
];

/// Fallback rule: keep clinical risk management live across the whole product lifecycle.
const clinicalSafetyFallback = PracticeRule(
  id: 'maintain-safety-lifecycle',
  label: 'Lifecycle',
  title: 'Keep hazard logs and safety incident logs live across the lifecycle',
  when: PracticeWhen(),
  op: ClinicalSafetyOp.keepLogsLiveLifecycle,
  feedback:
      'The Digital clinical safety strategy (published September 2021) is a key part of the National '
      'Patient Safety Strategy, and clinical safety does not stop at go-live. Risks change across '
      'implementation, maintenance, upgrades and decommissioning, so reassess risks and maintain both '
      'the hazard log and safety incident log throughout the product lifecycle.',
  refs: [_assuranceRef, _strategyRef],
  trace: 'Digital clinical safety strategy (Sept 2021) & lifecycle reassessment',
);

const clinicalSafetyConditions = <PracticeCondition>[
  PracticeCondition(
    result: 'lose',
    test: 'any-flag',
    flag: 'unqualified-signoff',
    text: 'A non-clinical or unregistered person took on the CSO\'s clinical risk sign-off.',
  ),
  PracticeCondition(
    result: 'lose',
    test: 'any-flag',
    flag: 'assurance-bypassed',
    text: 'Required clinical safety assurance, training controls or downtime plans were bypassed.',
  ),
  PracticeCondition(
    result: 'lose',
    test: 'any-flag',
    flag: 'incident-hidden',
    text: 'A safety incident or lifecycle hazard log was hidden or abandoned.',
  ),
  PracticeCondition(
    result: 'win',
    test: 'all-match',
    text: 'Every clinical safety decision followed DCB0129, DCB0160 and CSO governance.',
  ),
  PracticeCondition(
    result: 'partial',
    test: 'always',
    text: 'Some clinical safety steps differed from the rules.',
  ),
];

const clinicalSafetyPrompts = [
  'Which everyday admin or support "what if" failure in your workplace belongs in a hazard log?',
  'How would you support your organisation\'s CSO without stepping into clinical risk scoring?',
  'If your main system went down for three hours tomorrow, where is the paper downtime pack?',
];

// ---- dates and helpers ----

String _workday(String d) {
  var x = d;
  while (DateTime.parse('${x}T12:00:00Z').weekday >= 6) {
    x = addDays(x, 1);
  }
  return x;
}

PracticeChoice _do(String op, String label) => PracticeChoice(id: op, label: label, op: op);

PracticeStep _step(
  SeededRandom r, {
  required String id,
  required String kind,
  required String about,
  required String text,
  required String day,
  required List<PracticeChoice> choices,
  String trace = '',
}) => PracticeStep(
  id: id,
  kind: kind,
  tags: ['$_about$about'],
  text: text,
  dates: {'event': day},
  choices: r.shuffled(choices),
  trace: trace,
);

typedef _CheckMaker = PracticeStep Function(SeededRandom r, PracticePerson p, String day);

/// All 12 clinical safety checks: 11 rules plus the lifecycle fallback.
final _checks = <_CheckMaker>[
  // 1. dcb0129-vs-dcb0160
  (r, p, day) => _step(
    r,
    id: 'cs-standards-split',
    kind: 'standards',
    about: 'Two standards',
    text:
        'A hospital trust is deploying a new e-prescribing module built by a commercial software '
        'supplier. Which clinical risk management standard applies to each organisation?',
    day: day,
    choices: [
      _do(
        ClinicalSafetyOp.applyBothStandards,
        'DCB0129 applies to the software manufacturer; DCB0160 applies to the deploying trust',
      ),
      _do(
        ClinicalSafetyOp.skipSupplierStandard,
        'Only DCB0160 exists; software manufacturers have no clinical risk standard',
      ),
      _do(
        ClinicalSafetyOp.confuseStandardTitles,
        'DCB0160 applies to the manufacturer and DCB0129 applies to the trust',
      ),
    ],
    trace: 'DCB0129 (manufacture) vs DCB0160 (deployment & use)',
  ),
  // 2. request-supplier-dcb0129
  (r, p, day) => _step(
    r,
    id: 'cs-supplier-docs',
    kind: 'supplier-docs',
    about: 'Supplier pack',
    text:
        'A project lead says: "The vendor already completed DCB0129, so our trust doesn\'t need to do '
        'any clinical safety work." How do you respond?',
    day: day,
    choices: [
      _do(
        ClinicalSafetyOp.requestAndReevaluate,
        'Request the supplier\'s DCB0129 documents and re-evaluate local use under DCB0160',
      ),
      _do(
        ClinicalSafetyOp.skipLocalDcb0160,
        'Agree and skip local DCB0160 assurance to keep the go-live date',
      ),
      _do(
        ClinicalSafetyOp.fileDocsUnread,
        'Share the DCB0129 pack with the CSO for later, without scheduling local DCB0160 review yet',
      ),
    ],
    trace: 'Request supplier DCB0129 pack & re-evaluate locally under DCB0160',
  ),
  // 3. check-applicability-steps
  (r, p, day) => _step(
    r,
    id: 'cs-applicability',
    kind: 'applicability',
    about: 'Applicability',
    text:
        'A team wants to roll out a publicly funded symptom-triage app in England that guides direct '
        'patient care. Nobody has checked whether it is regulated as a medical device.',
    day: day,
    choices: [
      _do(
        ClinicalSafetyOp.checkApplicability,
        'Work through the step-by-step applicability questions and ask the CSO about medical device rules',
      ),
      _do(
        ClinicalSafetyOp.launchUncheckedDevice,
        'Launch it now and check DCB applicability and medical device status next quarter',
      ),
      _do(
        ClinicalSafetyOp.guessPrivateRuleOnly,
        'Check funding and care scope only, forgetting to check medical device regulations',
      ),
    ],
    trace: 'Step by step guidance: funding, care scope & medical device regulations',
  ),
  // 4. cso-must-be-registered
  (r, p, day) => _step(
    r,
    id: 'cs-cso-qualification',
    kind: 'cso-role',
    about: 'CSO nomination',
    text:
        'Your trust\'s IT delivery manager (no clinical registration) offers to act as Clinical Safety '
        'Officer and sign off the new EPR module\'s clinical risk because the clinical lead is busy.',
    day: day,
    choices: [
      _do(
        ClinicalSafetyOp.assignRegisteredCso,
        'Explain the CSO must be a registered, trained senior clinician (e.g. GMC/NMC) and escalate',
      ),
      _do(
        ClinicalSafetyOp.nonClinicalCsoSignoff,
        'Accept the IT manager\'s sign-off so the project board stays green',
      ),
      _do(
        ClinicalSafetyOp.inviteNoCliniciansToWorkshop,
        'Wait for the clinician\'s signature later, but hold the hazard workshop with IT staff only',
      ),
    ],
    trace: 'CSO must be senior clinician with current professional registration',
  ),
  // 5. gp-small-org-cso-advice
  (r, p, day) => _step(
    r,
    id: 'cs-gp-no-cso',
    kind: 'small-org',
    about: 'GP practice',
    text:
        'A small GP practice wants to adopt an online consultation tool, but has no registered CSO '
        'with clinical safety expertise in-house.',
    day: day,
    choices: [
      _do(
        ClinicalSafetyOp.seekCommissioningCso,
        'Seek clinical safety advice from the commissioning organisation or primary care network (PCN)',
      ),
      _do(
        ClinicalSafetyOp.appointAdminAsGpCso,
        'Name the senior receptionist as the practice\'s CSO on the project form',
      ),
      _do(
        ClinicalSafetyOp.copyOtherPracticeUnchecked,
        'Copy another practice\'s hazard log unchanged without speaking to the commissioner or PCN',
      ),
    ],
    trace: 'Small GP practices may seek advice from commissioner / PCN',
  ),
  // 6. hazard-log-four-parts
  (r, p, day) => _step(
    r,
    id: 'cs-hazard-log',
    kind: 'hazard-log',
    about: 'Hazard log',
    text:
        'In a made-up booking system, you spot: "What if a cancelled clinic stays in the letters '
        'queue?" You are drafting the entry as a non-clinical support officer.',
    day: day,
    choices: [
      _do(
        ClinicalSafetyOp.logHazardLeaveRiskCso,
        'Record the hazard, potential clinical impact and proposed controls, leaving final risk to the CSO',
      ),
      _do(
        ClinicalSafetyOp.projectOfficerScoresRisk,
        'Fill in the final clinical risk score yourself and mark the hazard "Accepted"',
      ),
      _do(
        ClinicalSafetyOp.omitMitigationsColumn,
        'Write down the hazard title only without impact or mitigations and controls',
      ),
    ],
    trace: 'Hazard log: hazard, impact, controls; CSO sets final risk',
  ),
  // 7. safety-case-after-analysis
  (r, p, day) => _step(
    r,
    id: 'cs-safety-case',
    kind: 'safety-case',
    about: 'Go-live gate',
    text:
        'Ahead of go-live, the team finishes its hazard log workshop. Someone asks whether you still '
        'need a clinical safety case before releasing the system.',
    day: day,
    choices: [
      _do(
        ClinicalSafetyOp.buildSafetyCaseAfter,
        'Present a structured clinical safety case argument with evidence after completing hazard analysis',
      ),
      _do(
        ClinicalSafetyOp.releaseNoSafetyCase,
        'Release the system without a clinical safety case because the spreadsheet is done',
      ),
      _do(
        ClinicalSafetyOp.treatHazardLogAsCase,
        'Submit the hazard log with a brief summary note lacking the formal argument and evidence',
      ),
    ],
    trace: 'Clinical safety case = structured argument supported by evidence',
  ),
  // 8. training-as-hazard-control
  (r, p, day) => _step(
    r,
    id: 'cs-training-control',
    kind: 'training-control',
    about: 'EPR training',
    text:
        'The EPR hazard log lists training on checking two patient identifiers as a control against '
        'wrong-patient errors. One ward team misses training the week before go-live.',
    day: day,
    choices: [
      _do(
        ClinicalSafetyOp.deliverControlAndReport,
        'Cover the control in every session, track version/attendance and tell the CSO about the gap now',
      ),
      _do(
        ClinicalSafetyOp.skipTrainingControlLive,
        'Let the untrained ward go live anyway and hope they pick it up on shift',
      ),
      _do(
        ClinicalSafetyOp.skipAttendanceTracking,
        'Run a quick huddle without keeping any record of who attended or which version was taught',
      ),
    ],
    trace: 'Mandatory hazard-log training control + version/attendance tracking',
  ),
  // 9. escalate-safety-incidents-lfpse
  (r, p, day) => _step(
    r,
    id: 'cs-incident-lfpse',
    kind: 'incident',
    about: 'Live safety fault',
    text:
        'Three wards report that the new results viewer sometimes displays an older blood result '
        'above the latest one. Clinicians could act on out-of-date values.',
    day: day,
    choices: [
      _do(
        ClinicalSafetyOp.escalateCsoAndLfpse,
        'Escalate to the CSO immediately and raise with the manufacturer, commissioner and LFPSE',
      ),
      _do(
        ClinicalSafetyOp.hideIncidentInternally,
        'Keep it strictly inside the IT team chat so nobody raises a national report',
      ),
      _do(
        ClinicalSafetyOp.sendTicketNoSafetyFlag,
        'Flag patient safety to the CSO, but forget to link tickets or notify the supplier/commissioner',
      ),
    ],
    trace: 'Raise wider IT safety incidents with CSO, supplier, commissioner & LFPSE',
  ),
  // 10. downtime-and-back-entry
  (r, p, day) => _step(
    r,
    id: 'cs-downtime',
    kind: 'downtime',
    about: 'Outage readiness',
    text:
        'Ahead of launching an outpatient EPR, a clinic asks whether it can throw away its paper '
        'downtime forms and figure out back-entry later if the network fails.',
    day: day,
    choices: [
      _do(
        ClinicalSafetyOp.planDowntimeBackEntry,
        'Keep owned, tested paper downtime packs, full-note guidance and a checked back-entry plan',
      ),
      _do(
        ClinicalSafetyOp.launchNoDowntimePlan,
        'Bin the paper packs and rely on the network never going down',
      ),
      _do(
        ClinicalSafetyOp.skipBackEntryVerification,
        'Keep paper forms but leave out who enters notes back onto the EPR or checks them',
      ),
    ],
    trace: 'Tested business continuity, downtime pack owner & back-entry plan',
  ),
  // 11. clinical-safety-training-role
  (r, p, day) => _step(
    r,
    id: 'cs-elearning-role',
    kind: 'training-role',
    about: 'CSO training',
    text:
        'A Band 5 digital analyst asks whether completing NHS England Digital\'s free Essentials and '
        'Intermediate e-learning qualifies them to sign off DCB0160 risk as the trust\'s CSO.',
    day: day,
    choices: [
      _do(
        ClinicalSafetyOp.takeEssentialsSupportCso,
        'Use the e-learning to support a registered CSO, and note NHS England stops delivering it from April 2027',
      ),
      _do(
        ClinicalSafetyOp.replaceCsoWithElearning,
        'Confirm the free certificate lets a non-clinician replace the registered CSO',
      ),
      _do(
        ClinicalSafetyOp.skipApril2027Check,
        'Say they can support the CSO, but promise NHS England\'s exact course runs unchanged after April 2027',
      ),
    ],
    trace: 'Essentials/Intermediate training supports CSO; April 2027 change notice',
  ),
  // 12. maintain-safety-lifecycle (fallback)
  (r, p, day) => _step(
    r,
    id: 'cs-lifecycle',
    kind: 'general',
    about: 'Post-go-live',
    text:
        'Six months after launch, a major upgrade and a future decommissioning of the old system are '
        'planned. Someone suggests archiving the hazard log since go-live went smoothly.',
    day: day,
    choices: [
      _do(
        ClinicalSafetyOp.keepLogsLiveLifecycle,
        'Keep the hazard log and safety incident log live and reassess risks across upgrades and switch-off',
      ),
      _do(
        ClinicalSafetyOp.archiveHazardLogForever,
        'Archive the hazard log permanently and stop logging post-go-live safety incidents',
      ),
      _do(
        ClinicalSafetyOp.missDecommissionReview,
        'Track upgrade bugs informally, but skip reviewing risks when decommissioning the old system',
      ),
    ],
    trace: 'National Patient Safety Strategy & lifecycle risk reassessment',
  ),
];

const _systemNames = [
  'Outpatient booking EPR',
  'Ward results viewer',
  'GP online triage form',
  'Clinic letters upgrade',
];

const _checksPerSystem = 3;

class ClinicalSafetyHazardLogGame extends PracticeGame {
  const ClinicalSafetyHazardLogGame();

  @override
  String get id => 'clinical-safety-hazard-log';

  @override
  String get title => 'Clinical safety hazard log';

  @override
  String get about =>
      'Apply DCB0129 and DCB0160 safely: CSO governance, hazard logs, safety cases, LFPSE reporting '
      'and downtime readiness.';

  @override
  Set<String> get programs => const {
    'nhs and hsc digital roles',
    'epr systems and becoming a digital trainer',
    'it service management and business analysis',
  };

  @override
  PracticeModel get model => const ClinicalSafetyModel();

  @override
  String get caseWord => 'system';

  @override
  String get casesWord => 'systems';

  @override
  String get ask => 'What do you do?';

  @override
  String get loseText => 'Clinical safety assurance or patient safety was compromised';

  @override
  int get practiceCases => 4;

  @override
  int get checkCases => 3;

  static const goal =
      'Guide each made-up health IT deployment, upgrade or incident safely without bypassing DCB0129 '
      'or DCB0160 assurance, letting unqualified staff sign off clinical risk, or hiding safety '
      'incidents. NHS England and NHS England Digital guidance and safety practice decide every outcome.';

  @override
  PracticeScenario generate(int seed, {required int cases}) => _scenario(seed, cases);

  /// Every check type (4 systems x 3 = 12 checks), for the rule check.
  PracticeScenario everyCase(int seed) => _scenario(seed, _checks.length ~/ _checksPerSystem);

  PracticeScenario _scenario(int seed, int cases) {
    final r = SeededRandom(seed);
    final names = r.shuffled(practiceSurnames);
    final systems = r.shuffled(_systemNames);
    final checks = r.shuffled(_checks);
    var n = 0, cIdx = 0;
    PracticePerson person() => practicePerson(r, names[n++ % names.length]);

    PracticeCase make(int i) {
      var day = _workday(addDays('2026-01-05', r.between(0, 270)));
      final steps = <PracticeStep>[];
      for (var k = 0; k < _checksPerSystem; k++) {
        steps.add(checks[cIdx++ % checks.length](r, person(), day));
        day = _workday(addDays(day, r.between(1, 2)));
      }
      return PracticeCase(
        id: 's${i + 1}',
        title: systems[i % systems.length],
        intro: 'Review each clinical safety decision carefully before release or during live use.',
        steps: steps,
        end: addDays(day, 1),
      );
    }

    return PracticeScenario(
      game: id,
      title: title,
      goal: goal,
      seed: seed,
      rules: clinicalSafetyRules,
      fallback: clinicalSafetyFallback,
      cases: [for (var i = 0; i < cases; i++) make(i)],
      conditions: clinicalSafetyConditions,
      prompts: clinicalSafetyPrompts,
      notes:
          'All systems, wards, practices and incidents are made up. At work, always involve your '
          'organisation\'s registered Clinical Safety Officer (CSO) and follow local safety policies.',
    );
  }
}
