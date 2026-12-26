/// Service desk queue: the sixth practice game. Each case is a made-up NHS
/// IT service desk queue with three decisions: first pick which ticket goes
/// first, then handle two support tasks covering classification, problem
/// linking, keeping patient data out of tickets, exact ticket writing,
/// clinical safety escalation, cyber incident reporting, SLA/severity scales,
/// workarounds, smartcard self-service and KCS knowledge articles.
///
/// Every choice within a step uses its own unique op constant so outcome()
/// always displays the exact choice picked after shuffling. Every rule cites
/// a verified source from Vidya's checked December 2026 course modules.
/// See Plans/2026-12-26-service-desk-queue-plan.md.
library;

import 'package:brahma_core/brahma_core.dart';

import 'practice.dart';
import 'practice_people.dart';

// ---- verified source URLs ----

const nhsItOpsUrl =
    'https://www.healthcareers.nhs.uk/explore-roles/digital-data-and-informatics/'
    'roles-digital-data-informatics/nhs-it';
const susServiceUrl =
    'https://digital.nhs.uk/services/secondary-uses-service-sus/sus-essentials/'
    'service-availability-and-incident-management';
const portalGuideUrl = 'https://digital.nhs.uk/services/patient-care-aggregator/portal-user-guide';
const nhsLoginServiceUrl =
    'https://digital.nhs.uk/services/nhs-login/nhs-login-for-partners-and-developers/'
    'nhs-login-integration-toolkit/partner-service-management';
const nhsDigitalRefGuideUrl = 'https://digital.nhs.uk/services/reference-guide';
const hscnSeverityUrl =
    'https://digital.nhs.uk/services/health-and-social-care-network/'
    'hscn-consumer-handbook/service-levels-and-incident-severity-classification';
const reportCyberUrl =
    'https://digital.nhs.uk/cyber-and-data-security/incidents-and-alerts/report-an-incident';
const dcb0160Url =
    'https://digital.nhs.uk/data-and-information/information-standards/governance/'
    'latest-activity/standards-and-collections/'
    'dcb0160-clinical-risk-management-its-application-in-the-deployment-and-use-of-health-it-systems';
const kcsTech32Url =
    'https://library.serviceinnovation.org/KCS/Knowledge-Centered_Success_Practices_Guide/'
    '201-Solve_Loop/Practice_3_Capture/Technique_3.2';
const kcsTech41Url =
    'https://library.serviceinnovation.org/KCS/Knowledge-Centered_Success_Practices_Guide/'
    '201-Solve_Loop/Practice_4_Structure/Technique_4.1';
const kcsTech42Url =
    'https://library.serviceinnovation.org/KCS/Knowledge-Centered_Success_Practices_Guide/'
    '201-Solve_Loop/Practice_4_Structure/Technique_4.2';
const govServiceDeskMgrUrl =
    'https://understand-digital-data-roles-skills.service.gov.uk/role/service-desk-manager/';
const govIncidentMgrUrl =
    'https://understand-digital-data-roles-skills.service.gov.uk/role/incident-manager/';
const ncsItSupportUrl = 'https://nationalcareers.service.gov.uk/job-profiles/it-support-technician';
const smartcardUsersUrl =
    'https://digital.nhs.uk/services/care-identity-service/smartcard-and-authentication-users';
const raSmartcardsUrl = 'https://digital.nhs.uk/services/registration-authorities-and-smartcards';

/// All verified source URLs cited by this game.
const serviceDeskSourceUrls = <String>{
  nhsItOpsUrl,
  susServiceUrl,
  portalGuideUrl,
  nhsLoginServiceUrl,
  nhsDigitalRefGuideUrl,
  hscnSeverityUrl,
  reportCyberUrl,
  dcb0160Url,
  kcsTech32Url,
  kcsTech41Url,
  kcsTech42Url,
  govServiceDeskMgrUrl,
  govIncidentMgrUrl,
  ncsItSupportUrl,
  smartcardUsersUrl,
  raSmartcardsUrl,
};

// ---- operations (every choice in every step has its own unique op) ----

abstract final class ServiceDeskOp {
  // Lawful ops (13 distinct ops: 12 rules + 1 fallback).
  static const pickP1Safety = 'pick-p1-safety',
      pickP2Outage = 'pick-p2-outage',
      pickIncidentFirst = 'pick-incident-first',
      classifyRequest = 'classify-request',
      linkProblem = 'link-problem',
      scrubPatientData = 'scrub-patient-data',
      captureExactTicket = 'capture-exact-ticket',
      escalateSafetyFirst = 'escalate-safety-first',
      reportCyberIncident = 'report-cyber-incident',
      checkSlaScale = 'check-sla-scale',
      applyWorkaroundOpen = 'apply-workaround-open',
      smartcardSelfService = 'smartcard-self-service',
      updateKnowledgeArticle = 'update-knowledge-article';

  // Serious harms (trigger lose flags).
  static const delayP1ResultsForNewStarter = 'delay-p1-results-starter',
      delayP1ResultsForHowTo = 'delay-p1-results-howto',
      delayP1BannerForPrinter = 'delay-p1-banner-printer',
      delayP1BannerForSignature = 'delay-p1-banner-signature',
      delayP2OutageForAccess = 'delay-p2-outage-access',
      delayP2OutageForGuide = 'delay-p2-outage-guide',
      delayP2NetworkForMailbox = 'delay-p2-network-mailbox',
      delayP2NetworkForRename = 'delay-p2-network-rename',
      pasteNhsNumberInTicket = 'paste-nhs-number-ticket',
      attachFullRecordShot = 'attach-full-record-shot',
      burySafetyInBody = 'bury-safety-in-body',
      waitTillTomorrowMorning = 'wait-till-tomorrow',
      closeAlertAsGlitch = 'close-alert-as-glitch',
      postAlertInChat = 'post-alert-in-chat',
      assumeSameSlaEverywhere = 'assume-same-sla',
      lendOwnSmartcard = 'lend-own-smartcard',
      pasteRawPatientCaseInKb = 'paste-raw-patient-in-kb';

  // Process errors (no lose flag -> partial match).
  static const pickRequestBeforeBroken = 'pick-request-before-broken',
      pickTidyingBeforeBroken = 'pick-tidying-before-broken',
      logRequestAsP1 = 'log-request-as-p1',
      ignoreRequestEmail = 'ignore-request-email',
      closeAllNoRootCause = 'close-all-no-root-cause',
      openUnlinkedDuplicates = 'open-unlinked-duplicates',
      logVagueOneLiner = 'log-vague-one-liner',
      guessErrorText = 'guess-error-text',
      promiseGuaranteedFix = 'promise-guaranteed-fix',
      closeTicketOnWorkaround = 'close-ticket-on-workaround',
      offerNoWorkaround = 'offer-no-workaround',
      sendEveryoneToRaQueue = 'send-everyone-to-ra',
      saveFixOnlyInChat = 'save-fix-only-in-chat';
}

const _about = 'about:';

/// A service desk session record: what was done at each step, as `{op, date}`.
class ServiceDeskModel extends PracticeModel {
  const ServiceDeskModel();

  static List<Map<String, Object?>> _log(PracticeState s) => [
    for (final e in s['log'] is List ? s['log'] as List : const [])
      if (e is Map) Map<String, Object?>.from(e),
  ];

  @override
  PracticeState initial() => const {'log': <Object>[]};

  /// Each ticket decision stands on its own facts.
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
        case ServiceDeskOp.delayP1ResultsForNewStarter:
        case ServiceDeskOp.delayP1ResultsForHowTo:
        case ServiceDeskOp.delayP1BannerForPrinter:
        case ServiceDeskOp.delayP1BannerForSignature:
        case ServiceDeskOp.delayP2OutageForAccess:
        case ServiceDeskOp.delayP2OutageForGuide:
        case ServiceDeskOp.delayP2NetworkForMailbox:
        case ServiceDeskOp.delayP2NetworkForRename:
        case ServiceDeskOp.burySafetyInBody:
        case ServiceDeskOp.waitTillTomorrowMorning:
          flags.add('sla-or-safety-missed');
        case ServiceDeskOp.pasteNhsNumberInTicket:
        case ServiceDeskOp.attachFullRecordShot:
        case ServiceDeskOp.pasteRawPatientCaseInKb:
          flags.add('patient-data-in-ticket');
        case ServiceDeskOp.closeAlertAsGlitch:
        case ServiceDeskOp.postAlertInChat:
        case ServiceDeskOp.lendOwnSmartcard:
          flags.add('security-missed');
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
    return last == null ? 'Nothing actioned yet.' : _said('${last['op']}');
  }

  static String _said(String op) => switch (op) {
    ServiceDeskOp.pickP1Safety => 'Picked the clinical-safety Priority 1 incident first.',
    ServiceDeskOp.pickP2Outage => 'Picked the multi-user Priority 2 outage first.',
    ServiceDeskOp.pickIncidentFirst => 'Picked the live incident ahead of the routine service request.',
    ServiceDeskOp.classifyRequest => 'Logged the new-starter setup as a service request.',
    ServiceDeskOp.linkProblem => 'Linked the recurring incidents and opened a problem record.',
    ServiceDeskOp.scrubPatientData => 'Kept patient identifiable data out of the support ticket.',
    ServiceDeskOp.captureExactTicket => 'Captured the user\'s words, environment, error text and impact.',
    ServiceDeskOp.escalateSafetyFirst => 'Put patient safety impact in line 1 and escalated immediately.',
    ServiceDeskOp.reportCyberIncident => 'Escalated the suspected cyber alert to the local cyber team.',
    ServiceDeskOp.checkSlaScale => 'Checked the specific service\'s SLA and severity table.',
    ServiceDeskOp.applyWorkaroundOpen => 'Shared the workaround and kept the ticket open for the root fix.',
    ServiceDeskOp.smartcardSelfService => 'Directed the user to self-service smartcard unlock.',
    ServiceDeskOp.updateKnowledgeArticle =>
      'Published a structured KCS knowledge article without patient data.',
    ServiceDeskOp.delayP1ResultsForNewStarter => 'Delayed a clinical-safety P1 behind a new-starter request.',
    ServiceDeskOp.delayP1ResultsForHowTo => 'Delayed a clinical-safety P1 behind a how-to question.',
    ServiceDeskOp.delayP1BannerForPrinter => 'Delayed a wrong-patient-banner P1 behind a printer request.',
    ServiceDeskOp.delayP1BannerForSignature => 'Delayed a wrong-patient-banner P1 behind an email signature.',
    ServiceDeskOp.delayP2OutageForAccess => 'Delayed a multi-user outage behind a single access request.',
    ServiceDeskOp.delayP2OutageForGuide => 'Delayed a multi-user outage behind a user-guide question.',
    ServiceDeskOp.delayP2NetworkForMailbox =>
      'Delayed a ward network outage behind a shared mailbox request.',
    ServiceDeskOp.delayP2NetworkForRename => 'Delayed a ward network outage behind a folder rename request.',
    ServiceDeskOp.pasteNhsNumberInTicket => 'Pasted a patient\'s surname and NHS number into the ticket.',
    ServiceDeskOp.attachFullRecordShot => 'Attached an unredacted screenshot of a patient record.',
    ServiceDeskOp.burySafetyInBody => 'Buried possible patient safety impact deep in a routine update.',
    ServiceDeskOp.waitTillTomorrowMorning => 'Left a clinical-system safety issue until tomorrow morning.',
    ServiceDeskOp.closeAlertAsGlitch => 'Closed a suspicious cyber alert as a harmless glitch.',
    ServiceDeskOp.postAlertInChat => 'Posted active cyber incident details into a general team chat.',
    ServiceDeskOp.assumeSameSlaEverywhere => 'Assumed every service shares the same SLA response time.',
    ServiceDeskOp.lendOwnSmartcard => 'Let a colleague use your own NHS smartcard.',
    ServiceDeskOp.pasteRawPatientCaseInKb => 'Pasted a real patient\'s details into a knowledge article.',
    ServiceDeskOp.pickRequestBeforeBroken => 'Picked a routine request before a live service interruption.',
    ServiceDeskOp.pickTidyingBeforeBroken => 'Started tidying closed tickets before answering a live fault.',
    ServiceDeskOp.logRequestAsP1 => 'Logged a standard service request as a Priority 1 incident.',
    ServiceDeskOp.ignoreRequestEmail => 'Ignored a valid service request without logging a ticket.',
    ServiceDeskOp.closeAllNoRootCause =>
      'Closed recurring incidents individually without checking root cause.',
    ServiceDeskOp.openUnlinkedDuplicates => 'Opened separate unlinked tickets instead of linking them.',
    ServiceDeskOp.logVagueOneLiner => 'Logged a vague one-line ticket with no error text or impact.',
    ServiceDeskOp.guessErrorText => 'Skipped the error code and guessed the cause from memory.',
    ServiceDeskOp.promiseGuaranteedFix => 'Promised the caller that NHS England SLA targets are guaranteed.',
    ServiceDeskOp.closeTicketOnWorkaround => 'Closed the ticket permanently once the workaround worked.',
    ServiceDeskOp.offerNoWorkaround => 'Left staff unable to work while waiting for the permanent fix.',
    ServiceDeskOp.sendEveryoneToRaQueue => 'Sent a locked-smartcard user straight to the RA queue.',
    ServiceDeskOp.saveFixOnlyInChat => 'Left the fix buried in a private chat instead of the knowledge base.',
    _ => 'No action recorded.',
  };
}

// ---- references ----

const _nhsItRef = PracticeRef('Health Careers: NHS IT operations', nhsItOpsUrl);
const _susRef = PracticeRef('NHS England Digital: SUS incident management', susServiceUrl);
const _portalRef = PracticeRef('NHS England Digital: Portal user guide', portalGuideUrl);
const _nhsLoginRef = PracticeRef('NHS England Digital: Partner service management', nhsLoginServiceUrl);
const _refGuideRef = PracticeRef('NHS England Digital: How our digital services work', nhsDigitalRefGuideUrl);
const _hscnRef = PracticeRef('HSCN handbook: Service levels and severity', hscnSeverityUrl);
const _cyberRef = PracticeRef('NHS England Digital: Report a cyber incident', reportCyberUrl);
const _dcb0160Ref = PracticeRef('NHS England Digital: DCB0160 clinical risk', dcb0160Url);
const _kcs32Ref = PracticeRef('KCS Technique 3.2: Requestor\'s context', kcsTech32Url);
const _kcs41Ref = PracticeRef('KCS Technique 4.1: Simple template', kcsTech41Url);
const _kcs42Ref = PracticeRef('KCS Technique 4.2: Complete thoughts', kcsTech42Url);
const _deskMgrRef = PracticeRef('GOV.UK: Service desk manager role', govServiceDeskMgrUrl);
const _incMgrRef = PracticeRef('GOV.UK: Incident manager role', govIncidentMgrUrl);
const _ncsRef = PracticeRef('National Careers Service: IT support technician', ncsItSupportUrl);
const _smartcardRef = PracticeRef('NHS England Digital: Smartcards and authenticators', smartcardUsersUrl);
const _raRef = PracticeRef('NHS England Digital: Registration Authorities', raSmartcardsUrl);

// ---- rules, exceptions before general ----

const serviceDeskRules = <PracticeRule>[
  PracticeRule(
    id: 'p1-clinical-safety-first',
    label: 'Order 1',
    title: 'Clinical-safety Priority 1 incidents always go first',
    when: PracticeWhen(kinds: ['pick-first'], tags: ['p1']),
    op: ServiceDeskOp.pickP1Safety,
    feedback:
        'When a clinical system fault could harm patient care (such as missing lab results or a wrong '
        'patient banner), treat it as a Priority 1 / major incident and start an immediate coordinated '
        'response—ahead of every routine request or minor fault. Notify your local clinical safety '
        'process / Clinical Safety Officer alongside IT, in line with DCB0160 clinical risk management.',
    refs: [_nhsLoginRef, _incMgrRef, _dcb0160Ref],
    trace: 'NHS login major incident (P1/P2); GOV.UK incident manager; DCB0160',
  ),
  PracticeRule(
    id: 'p2-multi-user-outage',
    label: 'Order 2',
    title: 'Multi-user Priority 2 outages beat single routine requests',
    when: PracticeWhen(kinds: ['pick-first'], tags: ['p2']),
    op: ServiceDeskOp.pickP2Outage,
    feedback:
        'A fault stopping a whole clinic or ward from working is high impact (usually Priority 2 or a '
        'major incident; network services such as HSCN also define their own severity levels). Triage '
        'it ahead of single-user access requests, user-guide questions or mailbox changes so normal '
        'service is restored as fast as possible.',
    refs: [_nhsLoginRef, _incMgrRef, _hscnRef],
    trace: 'NHS login impact-based priority; HSCN severity classification',
  ),
  PracticeRule(
    id: 'incident-before-request',
    label: 'Order 3',
    title: 'Live incidents come before routine service requests and tidying',
    when: PracticeWhen(kinds: ['pick-first']),
    op: ServiceDeskOp.pickIncidentFirst,
    feedback:
        'An incident means something that should work has broken or degraded. Even for one user, '
        'restoring disrupted service normally comes before non-urgent requests (like how-to advice or '
        'folder renames) and admin tidying.',
    refs: [_portalRef, _incMgrRef, _nhsItRef],
    trace: 'Portal user guide (incident vs request); incident manager role',
  ),
  PracticeRule(
    id: 'classify-service-request',
    label: 'Triage 1',
    title: 'Log requests for new accounts, access or advice as service requests',
    when: PracticeWhen(kinds: ['classify']),
    op: ServiceDeskOp.classifyRequest,
    feedback:
        'Nothing is broken when a manager asks for a new starter\'s account, a shared mailbox or how-to '
        'advice—that is a service request, not an incident. Accurate ticket types keep reporting clean '
        'so teams can spot real fault trends.',
    refs: [_portalRef, _nhsItRef],
    trace: 'NHS England Portal user guide (incident vs service request)',
  ),
  PracticeRule(
    id: 'link-problem-record',
    label: 'Triage 2',
    title: 'Link recurring incidents and open a problem record for root cause',
    when: PracticeWhen(kinds: ['problem']),
    op: ServiceDeskOp.linkProblem,
    feedback:
        'When the same fault keeps happening across wards or clinics, link the incidents and raise a '
        'problem record to investigate the root cause and stop it recurring. The count of linked incidents '
        'helps teams prioritise the permanent fix.',
    refs: [_nhsLoginRef, _nhsItRef],
    trace: 'NHS login problem record guidance; Health Careers problem analyst',
  ),
  PracticeRule(
    id: 'no-patient-data-in-tickets',
    label: 'Privacy 1',
    title: 'Never put patient identifiable data in a support ticket',
    when: PracticeWhen(kinds: ['privacy']),
    op: ServiceDeskOp.scrubPatientData,
    feedback:
        'Many staff and external suppliers can read support tickets. SUS guidance says putting patient '
        'confidential data in a National Service Desk call or weblog is a reportable information '
        'governance (IG) breach; NHS login forbids sending last names or NHS numbers. Use the '
        'SUS-generated record ID instead and crop or redact screenshots.',
    refs: [_susRef, _nhsLoginRef],
    trace: 'SUS service desk guidance & NHS login partner service management',
  ),
  PracticeRule(
    id: 'capture-exact-ticket',
    label: 'Tickets 1',
    title: 'Record the user\'s words, environment, exact error and impact',
    when: PracticeWhen(kinds: ['ticket']),
    op: ServiceDeskOp.captureExactTicket,
    feedback:
        'A clear ticket lets the next team act without ringing the user back. Capture the requestor\'s '
        'perspective in their own words (KCS Technique 3.2), the environment and any recent change (KCS '
        'Technique 4.1), the exact error message, actions already tried and how many users or clinics are '
        'affected.',
    refs: [_kcs32Ref, _kcs41Ref, _nhsLoginRef, _ncsRef],
    trace: 'KCS 3.2 & 4.1; NHS login required data; NCS IT support technician',
  ),
  PracticeRule(
    id: 'escalate-safety-line-one',
    label: 'Escalation 1',
    title: 'Put possible patient safety impact in the first line of an escalation',
    when: PracticeWhen(kinds: ['escalate']),
    op: ServiceDeskOp.escalateSafetyFirst,
    feedback:
        'If a health IT fault could affect patient care, state that risk in the subject or first line, '
        'name the workaround and deadline, and escalate immediately to both the specialist support '
        'team / manager and your organisation\'s clinical safety process / CSO in line with DCB0160 '
        'clinical risk management.',
    refs: [_dcb0160Ref, _deskMgrRef, _incMgrRef],
    trace: 'DCB0160 clinical risk management; GOV.UK service desk & incident manager',
  ),
  PracticeRule(
    id: 'report-cyber-incident',
    label: 'Security 1',
    title: 'Report suspected cyber security incidents through the official route',
    when: PracticeWhen(kinds: ['cyber']),
    op: ServiceDeskOp.reportCyberIncident,
    feedback:
        'Never dismiss suspicious logins, ransomware signs or strange outbound traffic as a glitch, and '
        'do not post active details in general chat. Report immediately to your local cyber/IT security '
        'team (who escalate urgently to NHS England CSOC with contact details, organisation name/ODS '
        'code, classification, affected assets and clinical or organisational impact).',
    refs: [_cyberRef],
    trace: 'NHS England Digital: Report a cyber security incident',
  ),
  PracticeRule(
    id: 'check-service-sla-scale',
    label: 'SLA 1',
    title: 'Check each service\'s own SLA and severity scale before promising times',
    when: PracticeWhen(kinds: ['sla']),
    op: ServiceDeskOp.checkSlaScale,
    feedback:
        'Different services use different definitions: for example, NHS England\'s reference guide lists '
        'Platinum P1 resolution as 2 hours (24/7/365) and Silver as 4 hours (within business hours), '
        'and notes service levels are expected rather than guaranteed. HSCN lists a 20-minute standard '
        'Severity 1 response time. Always check the right service table before quoting a target.',
    refs: [_refGuideRef, _hscnRef],
    trace: 'NHS reference guide SLA table; HSCN handbook response times',
  ),
  PracticeRule(
    id: 'apply-workaround-keep-open',
    label: 'Restore 1',
    title: 'Give a safe workaround, but keep tracking until the real fix lands',
    when: PracticeWhen(kinds: ['workaround']),
    op: ServiceDeskOp.applyWorkaroundOpen,
    feedback:
        'A workaround restores service swiftly so staff can keep caring for patients, such as printing to '
        'a nearby printer. Share it clearly, then keep the incident (and problem record, if recurring) '
        'open and tracked until the root cause is fixed so disruption does not vanish from reports.',
    refs: [_incMgrRef, _nhsLoginRef],
    trace: 'Incident restoration + problem tracking until permanent fix',
  ),
  PracticeRule(
    id: 'smartcard-self-service',
    label: 'Access 1',
    title: 'Use self-service unlock for locked smartcards—never share cards',
    when: PracticeWhen(kinds: ['smartcard']),
    op: ServiceDeskOp.smartcardSelfService,
    feedback:
        'Locked smartcards can be unlocked using self-service unlock without waiting in the Registration '
        'Authority (RA) queue (or contact your RA / local unlocker if self-service fails). Never share '
        'your passcode or let anyone else use your smartcard. Report lost smartcards to your RA '
        'immediately.',
    refs: [_smartcardRef, _raRef],
    trace: 'NHS England Digital smartcard rules & self-service unlock',
  ),
];

/// Fallback rule: capture reusable fixes in a structured, anonymised KCS article.
const serviceDeskFallback = PracticeRule(
  id: 'update-knowledge-article',
  label: 'Knowledge',
  title: 'Write a short, anonymised KCS knowledge article for reusable fixes',
  when: PracticeWhen(),
  op: ServiceDeskOp.updateKnowledgeArticle,
  feedback:
      'Once a repeatable fix is found, capture it in the knowledge base using KCS structure: title '
      '(main issue + environment), issue in the requestor\'s words, environment, numbered resolution '
      'steps, optional cause and owner/review date—short complete thoughts (Technique 4.2), with zero '
      'real patient details (following NHS IG rules).',
  refs: [_kcs41Ref, _kcs42Ref, _ncsRef],
  trace: 'KCS Techniques 4.1 & 4.2; NCS update online knowledge bases',
);

const serviceDeskConditions = <PracticeCondition>[
  PracticeCondition(
    result: 'lose',
    test: 'any-flag',
    flag: 'patient-data-in-ticket',
    text: 'Patient identifiable data was placed in a ticket or knowledge article.',
  ),
  PracticeCondition(
    result: 'lose',
    test: 'any-flag',
    flag: 'security-missed',
    text: 'A cyber security incident was missed or an NHS smartcard rule was broken.',
  ),
  PracticeCondition(
    result: 'lose',
    test: 'any-flag',
    flag: 'sla-or-safety-missed',
    text: 'A clinical-safety issue, major outage or SLA check was delayed or mishandled.',
  ),
  PracticeCondition(
    result: 'win',
    test: 'all-match',
    text: 'Every ticket in the queue was triaged, written and escalated safely.',
  ),
  PracticeCondition(
    result: 'partial',
    test: 'always',
    text: 'Some service desk choices differed from the rules.',
  ),
];

const serviceDeskPrompts = [
  'Which detail is easiest to leave out of a ticket when the phone queue is busy?',
  'How would you tell a clinical-safety P1 apart from a standard Priority 3 fault in your team?',
  'What is one repeated call in your workplace that deserves a problem record or knowledge article?',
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
  List<String> extraTags = const [],
  String trace = '',
}) => PracticeStep(
  id: id,
  kind: kind,
  tags: ['$_about$about', ...extraTags],
  text: text,
  dates: {'event': day},
  choices: r.shuffled(choices),
  trace: trace,
);

typedef _StepMaker = PracticeStep Function(SeededRandom r, PracticePerson p, String day);

/// Five distinct pick-first triage steps (zero duplicate IDs even in everyCase).
final _pickFirstSteps = <_StepMaker>[
  // P1 clinical safety A
  (r, p, day) => _step(
    r,
    id: 'pick-epr-results-p1',
    kind: 'pick-first',
    about: 'Queue order',
    extraTags: const ['p1'],
    text: 'Three items hit the queue at 08:40. Which one do you pick up FIRST?',
    day: day,
    choices: [
      _do(ServiceDeskOp.pickP1Safety, 'EPR blood results missing for Ward 7 during morning ward round'),
      _do(
        ServiceDeskOp.delayP1ResultsForNewStarter,
        'New starter account needed for a clerk starting next Monday',
      ),
      _do(ServiceDeskOp.delayP1ResultsForHowTo, 'Email asking how to change a default font in Word'),
    ],
    trace: 'P1 clinical safety ahead of routine requests',
  ),
  // P1 clinical safety B
  (r, p, day) => _step(
    r,
    id: 'pick-wrong-patient-banner-p1',
    kind: 'pick-first',
    about: 'Queue order',
    extraTags: const ['p1'],
    text: 'Three tickets arrive together at 11:15. Which one goes FIRST?',
    day: day,
    choices: [
      _do(
        ServiceDeskOp.pickP1Safety,
        'EPR clinic screen briefly displays the wrong patient banner after switching tabs',
      ),
      _do(ServiceDeskOp.delayP1BannerForPrinter, 'Admin office requests a second colour label printer'),
      _do(ServiceDeskOp.delayP1BannerForSignature, 'Request to update an Outlook email signature banner'),
    ],
    trace: 'P1 clinical safety ahead of non-urgent requests',
  ),
  // P2 multi-user outage A
  (r, p, day) => _step(
    r,
    id: 'pick-outpatient-outage-p2',
    kind: 'pick-first',
    about: 'Queue order',
    extraTags: const ['p2'],
    text: 'Three tickets land in the queue at 09:20. Which one do you pick up FIRST?',
    day: day,
    choices: [
      _do(
        ServiceDeskOp.pickP2Outage,
        'Booking system frozen for all 22 outpatient staff—today\'s clinic lists will not load',
      ),
      _do(
        ServiceDeskOp.delayP2OutageForAccess,
        'Request for read-only folder access for one analyst next week',
      ),
      _do(ServiceDeskOp.delayP2OutageForGuide, 'Question asking where the intranet room-booking guide is'),
    ],
    trace: 'P2 multi-user outage ahead of single routine requests',
  ),
  // P2 multi-user outage B
  (r, p, day) => _step(
    r,
    id: 'pick-ward-network-p2',
    kind: 'pick-first',
    about: 'Queue order',
    extraTags: const ['p2'],
    text: 'Three calls arrive at 13:05. Which one do you action FIRST?',
    day: day,
    choices: [
      _do(ServiceDeskOp.pickP2Outage, 'Clinic Wing B lost network printing at lunch (18 staff affected)'),
      _do(ServiceDeskOp.delayP2NetworkForMailbox, 'Manager asks to create a new shared mailbox for October'),
      _do(ServiceDeskOp.delayP2NetworkForRename, 'Request to rename a shared archive folder'),
    ],
    trace: 'P2 multi-user outage ahead of routine mailbox/folder requests',
  ),
  // Single live incident vs routine request
  (r, p, day) => _step(
    r,
    id: 'pick-broken-vs-request',
    kind: 'pick-first',
    about: 'Queue order',
    text: 'No major outage is open. Three items sit in your queue at 15:10. Which goes FIRST?',
    day: day,
    choices: [
      _do(
        ServiceDeskOp.pickIncidentFirst,
        'Clinic clerk\'s barcode scanner suddenly stopped working mid-clinic',
      ),
      _do(ServiceDeskOp.pickRequestBeforeBroken, 'Request for a standard training account for next month'),
      _do(ServiceDeskOp.pickTidyingBeforeBroken, 'Tidying tags on last week\'s closed tickets'),
    ],
    trace: 'Live incident ahead of future requests and tidying',
  ),
];

/// Ten distinct action/fallback steps (9 rules + 1 fallback).
final _actionSteps = <_StepMaker>[
  // 1. classify-service-request
  (r, p, day) => _step(
    r,
    id: 'new-starter-ticket',
    kind: 'classify',
    about: 'Ticket type',
    text:
        'A ward manager emails: "Please set up a login and shared mailbox for our new receptionist '
        'starting next Tuesday." Nothing is broken. How do you log it?',
    day: day,
    choices: [
      _do(
        ServiceDeskOp.classifyRequest,
        'Log it as a service request and route it to the access-provisioning queue',
      ),
      _do(ServiceDeskOp.logRequestAsP1, 'Log it as a Priority 1 incident so it gets done quickly'),
      _do(ServiceDeskOp.ignoreRequestEmail, 'Reply telling them to call back next Tuesday without logging'),
    ],
    trace: 'Portal user guide: service request vs incident',
  ),
  // 2. link-problem-record
  (r, p, day) => _step(
    r,
    id: 'recurring-freeze',
    kind: 'problem',
    about: 'Recurring fault',
    text:
        'Five different wards call this week with the same bed-board freeze when pressing Save. Each '
        'time a refresh gets them moving temporarily.',
    day: day,
    choices: [
      _do(
        ServiceDeskOp.linkProblem,
        'Link all five incidents and raise a problem record to investigate the root cause',
      ),
      _do(
        ServiceDeskOp.closeAllNoRootCause,
        'Tell each caller to refresh and close all five tickets with no further link',
      ),
      _do(
        ServiceDeskOp.openUnlinkedDuplicates,
        'Leave them unlinked and log a fresh unrelated ticket every time someone calls',
      ),
    ],
    trace: 'NHS login & ITIL problem management: link recurring incidents',
  ),
  // 3. no-patient-data-in-tickets
  (r, p, day) => _step(
    r,
    id: 'ticket-patient-data',
    kind: 'privacy',
    about: 'National ticket',
    text:
        'A clerk reads out ${p.name}\'s name and NHS number while reporting a SUS submission error you '
        'must escalate to the National Service Desk.',
    day: day,
    choices: [
      _do(
        ServiceDeskOp.scrubPatientData,
        'Leave out ${p.name}\'s name and NHS number; record only the SUS-generated record ID and error',
      ),
      _do(
        ServiceDeskOp.pasteNhsNumberInTicket,
        'Paste ${p.name}\'s name and NHS number into the ticket so the supplier finds it faster',
      ),
      _do(
        ServiceDeskOp.attachFullRecordShot,
        'Attach an uncropped screenshot showing the whole patient banner',
      ),
    ],
    trace: 'SUS & NHS login: never put patient identifiable data in tickets',
  ),
  // 4. capture-exact-ticket
  (r, p, day) => _step(
    r,
    id: 'write-clear-ticket',
    kind: 'ticket',
    about: 'Ticket notes',
    text:
        'A finance officer says: "Invoice posting goes red with AP-117 after Saturday\'s update; 6 staff '
        'stuck and payment run is at 16:00." (Cleared cache; same on another PC.) What do you write?',
    day: day,
    choices: [
      _do(
        ServiceDeskOp.captureExactTicket,
        'Record their words, environment/recent update, exact code AP-117, steps tried and 16:00 impact',
      ),
      _do(ServiceDeskOp.logVagueOneLiner, 'Write "Finance system broken, please fix asap" and pass it on'),
      _do(
        ServiceDeskOp.guessErrorText,
        'Skip the code and write "probably a permissions glitch" from memory',
      ),
    ],
    trace: 'KCS 3.2 & 4.1; NHS login required ticket fields',
  ),
  // 5. escalate-safety-line-one
  (r, p, day) => _step(
    r,
    id: 'escalate-lab-results',
    kind: 'escalate',
    about: 'EPR escalation',
    text:
        'Since 08:30, blood results ordered on Ward 7 do not appear in the EPR (they still show in the lab '
        'system). 28 inpatients are due on the 10:00 ward round.',
    day: day,
    choices: [
      _do(
        ServiceDeskOp.escalateSafetyFirst,
        'Put patient safety impact in line 1, note the lab workaround, escalate now and alert clinical safety',
      ),
      _do(
        ServiceDeskOp.burySafetyInBody,
        'Send a routine low-priority email mentioning patient care in the final paragraph',
      ),
      _do(
        ServiceDeskOp.waitTillTomorrowMorning,
        'Wait until tomorrow morning to see if the overnight job clears the queue',
      ),
    ],
    trace: 'DCB0160 & service desk escalation: safety in first line',
  ),
  // 6. report-cyber-incident
  (r, p, day) => _step(
    r,
    id: 'suspicious-cyber-alert',
    kind: 'cyber',
    about: 'Cyber alert',
    text:
        'Staff on two desks see an unexpected pop-up demanding a payment code while files suddenly fail '
        'to open on a shared drive.',
    day: day,
    choices: [
      _do(
        ServiceDeskOp.reportCyberIncident,
        'Report immediately to your local cyber/IT security team (who escalate to CSOC with ODS code and impact)',
      ),
      _do(ServiceDeskOp.closeAlertAsGlitch, 'Tell callers to reboot and close the ticket as a minor glitch'),
      _do(
        ServiceDeskOp.postAlertInChat,
        'Post full alert screenshots and hostnames into the open all-staff chat channel',
      ),
    ],
    trace: 'NHS England Digital: Report a cyber security incident',
  ),
  // 7. check-service-sla-scale
  (r, p, day) => _step(
    r,
    id: 'quote-sla-time',
    kind: 'sla',
    about: 'SLA target',
    text:
        'A clinic manager asks how fast a national service will respond to a Severity 1 issue. You know '
        'NHS England\'s Silver P1 resolution time is 4 hours, while HSCN lists 20 minutes to respond.',
    day: day,
    choices: [
      _do(
        ServiceDeskOp.checkSlaScale,
        'Check that specific service\'s own SLA/severity table and state targets are expected, not guaranteed',
      ),
      _do(
        ServiceDeskOp.assumeSameSlaEverywhere,
        'Assume every NHS service has the exact same response time without checking',
      ),
      _do(
        ServiceDeskOp.promiseGuaranteedFix,
        'Guarantee the manager that the fix will definitely finish in 2 hours',
      ),
    ],
    trace: 'NHS reference guide (expected, not guaranteed) & HSCN handbook',
  ),
  // 8. apply-workaround-keep-open
  (r, p, day) => _step(
    r,
    id: 'printer-workaround',
    kind: 'workaround',
    about: 'Workaround',
    text:
        'Outpatients B\'s label printer fails mid-morning. Staff can print in Outpatients A (10-minute '
        'walk) while engineering replaces the faulty unit later today.',
    day: day,
    choices: [
      _do(
        ServiceDeskOp.applyWorkaroundOpen,
        'Share the Outpatients A workaround clearly and keep the ticket open until the printer is fixed',
      ),
      _do(
        ServiceDeskOp.closeTicketOnWorkaround,
        'Close the ticket permanently as "resolved" because another printer works',
      ),
      _do(
        ServiceDeskOp.offerNoWorkaround,
        'Tell the clinic to stop printing all labels until engineering arrives',
      ),
    ],
    trace: 'Incident workaround vs permanent resolution',
  ),
  // 9. smartcard-self-service
  (r, p, day) => _step(
    r,
    id: 'locked-smartcard-call',
    kind: 'smartcard',
    about: 'Smartcard',
    text:
        'A nurse locks her NHS smartcard after three wrong passcode tries just before clinic and asks if '
        'she can borrow yours to finish checking in patients.',
    day: day,
    choices: [
      _do(
        ServiceDeskOp.smartcardSelfService,
        'Refuse to share your card and guide her to self-service smartcard unlock (or RA if that fails)',
      ),
      _do(
        ServiceDeskOp.lendOwnSmartcard,
        'Let her borrow your smartcard for 10 minutes so the clinic does not run late',
      ),
      _do(
        ServiceDeskOp.sendEveryoneToRaQueue,
        'Tell her self-service does not exist and log an urgent RA replacement card',
      ),
    ],
    trace: 'NHS England Digital smartcards: never share; self-service unlock',
  ),
  // 10. update-knowledge-article (fallback)
  (r, p, day) => _step(
    r,
    id: 'kcs-article-write',
    kind: 'general',
    about: 'Knowledge base',
    text:
        'You just fixed a common issue where EPR letters stopped printing after a printer rename. It took '
        '15 minutes and will likely happen on other clinics next week.',
    day: day,
    choices: [
      _do(
        ServiceDeskOp.updateKnowledgeArticle,
        'Write a short KCS article (title, issue, environment, numbered steps) with zero patient details',
      ),
      _do(
        ServiceDeskOp.saveFixOnlyInChat,
        'Drop the steps in a private chat message to one colleague and move on',
      ),
      _do(
        ServiceDeskOp.pasteRawPatientCaseInKb,
        'Paste today\'s full clinic letter with patient details into the article as an example',
      ),
    ],
    trace: 'KCS Techniques 4.1 & 4.2; no patient data in KB',
  ),
];

const _queueNames = [
  'Morning EPR queue',
  'Outpatients support desk',
  'Monday triage shift',
  'Afternoon digital desk',
  'Clinic systems queue',
];

const _actionsPerQueue = 2;

class ServiceDeskQueueGame extends PracticeGame {
  const ServiceDeskQueueGame();

  @override
  String get id => 'service-desk-queue';

  @override
  String get title => 'Service desk queue';

  @override
  String get about =>
      'Triage made-up IT support queues: prioritise incidents, protect patient data, escalate safety '
      'risks and write clear tickets.';

  @override
  Set<String> get programs => const {
    'it service management and business analysis',
    'nhs and hsc digital roles',
    'epr systems and becoming a digital trainer',
  };

  @override
  PracticeModel get model => const ServiceDeskModel();

  @override
  String get caseWord => 'queue';

  @override
  String get casesWord => 'queues';

  @override
  String get ask => 'What do you do?';

  @override
  String get loseText => 'Service safety, privacy or security was put at risk';

  @override
  int get practiceCases => 4;

  @override
  int get checkCases => 3;

  static const goal =
      'Handle each made-up service desk queue without delaying clinical-safety incidents, leaking '
      'patient data in tickets, missing cyber alerts or breaking smartcard rules. NHS England, ITIL, '
      'DCB0160 and KCS guidance decide every outcome.';

  @override
  PracticeScenario generate(int seed, {required int cases}) => _scenario(seed, cases);

  /// Every pick-first and action step (5 queues x 3 = 15 steps), for the rule check.
  PracticeScenario everyCase(int seed) => _scenario(seed, _actionSteps.length ~/ _actionsPerQueue);

  PracticeScenario _scenario(int seed, int cases) {
    final r = SeededRandom(seed);
    final names = r.shuffled(practiceSurnames);
    final queues = r.shuffled(_queueNames);
    final firsts = r.shuffled(_pickFirstSteps);
    final actions = r.shuffled(_actionSteps);
    var n = 0, aIdx = 0;
    PracticePerson person() => practicePerson(r, names[n++ % names.length]);

    PracticeCase make(int i) {
      var day = _workday(addDays('2026-01-05', r.between(0, 270)));
      final steps = <PracticeStep>[firsts[i % firsts.length](r, person(), day)];
      for (var k = 0; k < _actionsPerQueue; k++) {
        day = _workday(addDays(day, r.between(1, 2)));
        steps.add(actions[aIdx++ % actions.length](r, person(), day));
      }
      return PracticeCase(
        id: 'q${i + 1}',
        title: queues[i % queues.length],
        intro: 'Pick what goes first, then handle the next two tickets safely.',
        steps: steps,
        end: addDays(day, 1),
      );
    }

    return PracticeScenario(
      game: id,
      title: title,
      goal: goal,
      seed: seed,
      rules: serviceDeskRules,
      fallback: serviceDeskFallback,
      cases: [for (var i = 0; i < cases; i++) make(i)],
      conditions: serviceDeskConditions,
      prompts: serviceDeskPrompts,
      notes:
          'All tickets, wards, queues and people are made up. At work, always follow your '
          'organisation\'s own service desk priority matrix, clinical safety and IG policies.',
    );
  }
}
