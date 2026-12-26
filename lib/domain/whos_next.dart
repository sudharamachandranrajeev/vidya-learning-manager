/// Who's next: the fourth practice game. Each case is a made-up NHS admin
/// inbox with three decisions: first choose which message must be handled
/// first, then deal with two inbox tasks covering complaints, PALS, e-RS
/// appointment slot issues, NHSmail encryption, phishing, PDS tracing,
/// accessible communication, shared logins, leave cover and routine filing.
///
/// Every rule cites a verified source already used in Vidya's checked
/// December 2026 course modules. See Plans/2026-12-26-whos-next-plan.md.
library;

import 'package:brahma_core/brahma_core.dart';

import 'confidential_call.dart' show careAct42Url, icoBreachUrl, icoSarUrl, ndgSecurityReviewUrl;
import 'practice.dart';
import 'practice_people.dart';
import 'rtt_clock.dart' show accessPolicyUrl;

// ---- verified source URLs ----

const complaintsUrl = 'https://www.england.nhs.uk/contact-us/feedback-and-complaints/complaint/';
const palsUrl = 'https://www.nhs.uk/nhs-services/hospitals/what-is-pals-patient-advice-and-liaison-service/';
const nhsConstitutionUrl =
    'https://www.gov.uk/government/publications/'
    'the-nhs-constitution-for-england/the-nhs-constitution-for-england';
const ersUrl = 'https://digital.nhs.uk/services/e-referral-service';
const ersGlossaryUrl =
    'https://digital.nhs.uk/services/e-referral-service/document-library/acronym-and-terms-glossary';
const nhsmailSecureUrl = 'https://digital.nhs.uk/services/nhsmail/guidance-for-sending-secure-email';
const nhsmailPolicyUrl = 'https://www.england.nhs.uk/long-read/nhs-mail/';
const smartcardsUrl = 'https://www.england.nhs.uk/long-read/smartcards-and-access-controls/';
const ncscSpotScamsUrl = 'https://www.ncsc.gov.uk/collection/phishing-scams/spot-scams';
const ncscWhatToDoUrl = 'https://www.ncsc.gov.uk/collection/phishing-scams/what-to-do';
const findNhsNumberUrl = 'https://www.nhs.uk/nhs-services/online-services/find-nhs-number/';
const pdsUrl = 'https://digital.nhs.uk/services/personal-demographics-service';
const aisMeetUrl = 'https://www.england.nhs.uk/accessible-information-standard/how-to-meet-the-standard/';
const interpretingUrl =
    'https://www.england.nhs.uk/long-read/'
    'improvement-framework-community-language-translation-and-interpreting-services/';
const outlookOooUrl =
    'https://support.microsoft.com/en-us/outlook/mail/how-to-set-up-out-of-office-automatic-replies-in-outlook';

/// All verified source URLs cited by this game.
const whosNextSourceUrls = <String>{
  accessPolicyUrl,
  complaintsUrl,
  palsUrl,
  nhsConstitutionUrl,
  ersUrl,
  ersGlossaryUrl,
  nhsmailSecureUrl,
  nhsmailPolicyUrl,
  smartcardsUrl,
  ncscSpotScamsUrl,
  ncscWhatToDoUrl,
  findNhsNumberUrl,
  pdsUrl,
  aisMeetUrl,
  interpretingUrl,
  outlookOooUrl,
  careAct42Url,
  icoBreachUrl,
  ndgSecurityReviewUrl,
  icoSarUrl,
};

// ---- operations ----

/// What a choice or rule can do.
abstract final class WhosNextOp {
  // Lawful ops (13 distinct ops: one per rule plus fallback).
  static const pickSafety = 'pick-safety',
      pickUrgent = 'pick-urgent',
      pickClock = 'pick-clock',
      logComplaint = 'log-complaint',
      signpostPals = 'signpost-pals',
      actionAsi = 'action-asi',
      sendEncrypted = 'send-encrypted',
      reportPhishing = 'report-phishing',
      traceAndBook = 'trace-and-book',
      arrangeAccessible = 'arrange-accessible',
      refuseLoginShare = 'refuse-login-share',
      setOutOfOffice = 'set-out-of-office',
      fileRoutine = 'file-routine';

  // Serious harms (trigger lose flags). Each choice in a step uses its own op
  // so outcome() always prints the exact choice the learner picked.
  static const delaySafety = 'delay-safety',
      delaySafetyClock = 'delay-safety-clock',
      delayDeadline = 'delay-deadline',
      delayDeadlineClock = 'delay-deadline-clock',
      dropPatient = 'drop-patient',
      sendUnencrypted = 'send-unencrypted',
      sendFromPersonal = 'send-from-personal',
      oooDisclosure = 'ooo-disclosure',
      securityBreach = 'security-breach',
      lendSmartcard = 'lend-smartcard',
      accessibilityFailed = 'accessibility-failed',
      skipInterpreter = 'skip-interpreter';

  // Process errors (no lose flag -> partial match).
  static const argueBack = 'argue-back',
      wrongRoute = 'wrong-route',
      spreadPhish = 'spread-phish',
      makeDuplicate = 'make-duplicate',
      distractUrgent = 'distract-urgent',
      pickWrongOrder = 'pick-wrong-order',
      pickTidyFirst = 'pick-tidy-first';
}

const _about = 'about:';

/// An inbox session's record: what was done at each step, in order, as `{op, date}`.
class WhosNextModel extends PracticeModel {
  const WhosNextModel();

  static List<Map<String, Object?>> _log(PracticeState s) => [
    for (final e in s['log'] is List ? s['log'] as List : const [])
      if (e is Map) Map<String, Object?>.from(e),
  ];

  @override
  PracticeState initial() => const {'log': <Object>[]};

  /// Each triage choice and inbox item stands on its own facts.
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
        case WhosNextOp.delaySafety:
        case WhosNextOp.delaySafetyClock:
          flags.add('safety-delayed');
        case WhosNextOp.delayDeadline:
        case WhosNextOp.delayDeadlineClock:
          flags.add('deadline-missed');
        case WhosNextOp.dropPatient:
          flags.add('patient-dropped');
        case WhosNextOp.sendUnencrypted:
        case WhosNextOp.sendFromPersonal:
        case WhosNextOp.oooDisclosure:
          flags.add('data-breach');
        case WhosNextOp.securityBreach:
        case WhosNextOp.lendSmartcard:
          flags.add('security-breach');
        case WhosNextOp.accessibilityFailed:
        case WhosNextOp.skipInterpreter:
          flags.add('accessibility-failed');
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
    return last == null ? 'Nothing done yet.' : _said('${last['op']}');
  }

  static String _said(String op) => switch (op) {
    WhosNextOp.pickSafety => 'Opened the clinical safety or safeguarding message first.',
    WhosNextOp.pickUrgent => 'Opened the urgent breach or hospital cancellation first.',
    WhosNextOp.pickClock => 'Opened the time-limited complaint, SAR or e-RS task first.',
    WhosNextOp.logComplaint =>
      'Logged the date received and passed the complaint confidentially to the complaints team.',
    WhosNextOp.signpostPals =>
      'Pointed the caller to PALS and also mentioned formal complaints and advocacy.',
    WhosNextOp.actionAsi => 'Picked up the e-RS Appointment Slot Issue so a booking slot is arranged.',
    WhosNextOp.sendEncrypted =>
      'Checked local policy and sent the email securely with [secure] in the subject.',
    WhosNextOp.reportPhishing => 'Left the link untouched and reported the suspicious email to IT.',
    WhosNextOp.traceAndBook => 'Traced the patient safely on PDS and carried on with the booking.',
    WhosNextOp.arrangeAccessible => 'Arranged the requested accessible format or a professional interpreter.',
    WhosNextOp.refuseLoginShare =>
      'Refused to share login details and requested proper shared-mailbox access.',
    WhosNextOp.setOutOfOffice =>
      'Set an out-of-office naming cover (no patient data) and handed over urgent items.',
    WhosNextOp.fileRoutine => 'Handled the routine admin task after urgent items.',
    WhosNextOp.delaySafety => 'Put a routine message ahead of a clinical safety or safeguarding concern.',
    WhosNextOp.delaySafetyClock => 'Put a complaint ahead of a clinical safety or safeguarding concern.',
    WhosNextOp.delayDeadline =>
      'Left an urgent breach, cancellation, time-limited clock or handover too late.',
    WhosNextOp.delayDeadlineClock => 'Put a 1-month SAR ahead of a same-day hospital cancellation.',
    WhosNextOp.dropPatient => 'Turned away a patient or rejected an active referral without sorting care.',
    WhosNextOp.sendUnencrypted => 'Sent patient data unencrypted to a non-secure email address.',
    WhosNextOp.sendFromPersonal => 'Sent confidential patient data from a personal email account.',
    WhosNextOp.oooDisclosure => 'Exposed patient names inside an automatic out-of-office reply.',
    WhosNextOp.securityBreach => 'Clicked a phishing link or shared account login details.',
    WhosNextOp.lendSmartcard => 'Left a smartcard logged in for someone else to use.',
    WhosNextOp.accessibilityFailed => 'Asked family or friends to interpret instead of booking support.',
    WhosNextOp.skipInterpreter => 'Booked the clinic slot without arranging interpreting support.',
    WhosNextOp.argueBack => 'Argued with a complainant instead of listening and passing the complaint on.',
    WhosNextOp.wrongRoute => 'Sent the request to the wrong team or delayed its proper route.',
    WhosNextOp.spreadPhish => 'Forwarded a suspicious email to colleagues instead of reporting it.',
    WhosNextOp.makeDuplicate => 'Created a duplicate record instead of tracing the existing patient.',
    WhosNextOp.distractUrgent => 'Treated a routine message as urgent, pushing back real deadlines.',
    WhosNextOp.pickWrongOrder => 'Opened a loud non-urgent message ahead of a time-limited clock.',
    WhosNextOp.pickTidyFirst => 'Opened a routine reminder ahead of a time-limited clock.',
    _ => 'No action recorded.',
  };
}

// ---- references ----

const _accessPolicyRef = PracticeRef('National elective access policy', accessPolicyUrl);
const _complaintsRef = PracticeRef('NHS England: Feedback and complaints', complaintsUrl);
const _palsRef = PracticeRef('NHS website: What is PALS?', palsUrl);
const _constitutionRef = PracticeRef('The NHS Constitution for England', nhsConstitutionUrl);
const _ersRef = PracticeRef('NHS England Digital: e-Referral Service', ersUrl);
const _ersGlossaryRef = PracticeRef('NHS e-RS glossary', ersGlossaryUrl);
const _nhsmailSecureRef = PracticeRef('NHS England Digital: Sending secure email', nhsmailSecureUrl);
const _nhsmailPolicyRef = PracticeRef('NHS England: NHSmail policy', nhsmailPolicyUrl);
const _smartcardsRef = PracticeRef('NHS England: Smartcards and access controls', smartcardsUrl);
const _ncscSpotRef = PracticeRef('NCSC: How to spot a scam email', ncscSpotScamsUrl);
const _ncscWhatToDoRef = PracticeRef('NCSC: What to do if you shared details', ncscWhatToDoUrl);
const _nhsNumRef = PracticeRef('NHS website: Find your NHS number', findNhsNumberUrl);
const _pdsRef = PracticeRef('NHS England Digital: Personal Demographics Service', pdsUrl);
const _aisRef = PracticeRef('NHS England: Accessible Information Standard', aisMeetUrl);
const _interpretingRef = PracticeRef('NHS England: Interpreting framework', interpretingUrl);
const _oooRef = PracticeRef('Microsoft Support: Out of office replies', outlookOooUrl);
const _careActRef = PracticeRef('Care Act 2014, section 42', careAct42Url);
const _icoBreachRef = PracticeRef('ICO personal data breaches guide', icoBreachUrl);
const _ndgReviewRef = PracticeRef('NDG Review of data security', ndgSecurityReviewUrl);
const _icoSarRef = PracticeRef('ICO subject access requests guide', icoSarUrl);

// ---- rules, exceptions before general ----

const whosNextRules = <PracticeRule>[
  PracticeRule(
    id: 'clinical-safety-first',
    label: 'Order 1',
    title: 'Clinical safety and safeguarding always go first',
    when: PracticeWhen(kinds: ['pick-first'], tags: ['safety']),
    op: WhosNextOp.pickSafety,
    feedback:
        'A message flagging a worsening patient or a possible safeguarding risk goes ahead of every '
        'administrative deadline or routine request. Pass it straight to the right clinical or safeguarding '
        'team—never leave it behind quieter or louder routine emails. Adult safeguarding sits under Care Act '
        '2014 s.42; children\'s safeguarding follows Working Together to Safeguard Children 2026.',
    refs: [_careActRef, _accessPolicyRef],
    trace: 'Care Act 2014 s.42 (adults); Working Together 2026 (children); National elective access policy s.2.12',
  ),
  PracticeRule(
    id: 'breach-or-cancel-first',
    label: 'Order 2',
    title: 'Active breaches and same-day cancellations come before admin clocks',
    when: PracticeWhen(kinds: ['pick-first'], tags: ['urgent']),
    op: WhosNextOp.pickUrgent,
    feedback:
        'An active personal data breach must be contained at once (NHS Data Security Standard 6 expects '
        'senior management to be told within 12 hours; ICO 72 hours if notifiable). When a hospital cancels '
        'a clinic, patients must be contacted immediately. Both beat multi-day admin deadlines.',
    refs: [_ndgReviewRef, _icoBreachRef, _accessPolicyRef],
    trace: 'NDG Standard 6 (12h); ICO breach guide (72h); access policy s.3.4 (hospital cancellation)',
  ),
  PracticeRule(
    id: 'statutory-clock-first',
    label: 'Order 3',
    title: 'Time-limited clocks go before routine admin',
    when: PracticeWhen(kinds: ['pick-first']),
    op: WhosNextOp.pickClock,
    feedback:
        'Complaints (normally acknowledged within 3 working days), subject access requests (1 month) and '
        'e-RS Appointment Slot Issues (where an 18-week RTT wait is running) all carry ticking clocks. Open '
        'them before filing, meeting notes or a loud non-urgent request from a colleague.',
    refs: [_constitutionRef, _icoSarRef, _ersGlossaryRef, _accessPolicyRef],
    trace: 'NHS Constitution (3 working days); ICO SAR guide (1 month); e-RS glossary (ASI); access policy',
  ),
  PracticeRule(
    id: 'route-complaint',
    label: 'Complaints 1',
    title: 'Log the date and pass formal complaints on the same day',
    when: PracticeWhen(kinds: ['complaint']),
    op: WhosNextOp.logComplaint,
    feedback:
        'Formal complaints should normally be acknowledged within 3 working days of receipt. Do not argue '
        'or get defensive. Log the date received, keep it confidential, and pass it straight to the '
        'complaints team. Free NHS complaints advocates can help, though they cannot make the complaint '
        'for the patient.',
    refs: [_complaintsRef, _constitutionRef],
    trace: 'NHS England complaints guidance; NHS Constitution (3 working days)',
  ),
  PracticeRule(
    id: 'signpost-pals',
    label: 'Complaints 2',
    title: 'Offer PALS for confidential advice and quick problem-solving',
    when: PracticeWhen(kinds: ['pals']),
    op: WhosNextOp.signpostPals,
    feedback:
        'PALS (Patient Advice and Liaison Service) offers confidential advice, support and information on '
        'health-related matters, and helps resolve concerns quickly. Still let people know they can make a '
        'formal complaint (and use free advocacy) if they prefer.',
    refs: [_palsRef, _complaintsRef],
    trace: 'NHS website PALS page; NHS England complaints guidance',
  ),
  PracticeRule(
    id: 'action-asi',
    label: 'Referrals 1',
    title: 'Pick up e-RS Appointment Slot Issues—do not bounce them back',
    when: PracticeWhen(kinds: ['asi']),
    op: WhosNextOp.actionAsi,
    feedback:
        'An appointment slot issue (ASI) happens in e-RS when a referrer cannot book a patient into an '
        'appropriate slot. Pick it up from the worklist and arrange a suitable booking following trust '
        'rules. Do not reject it back to the GP or leave it sitting while the patient\'s RTT wait keeps '
        'running.',
    refs: [_ersRef, _ersGlossaryRef, _accessPolicyRef],
    trace: 'NHS England Digital e-RS page & glossary (ASI); National elective access policy',
  ),
  PracticeRule(
    id: 'encrypt-nhsmail',
    label: 'Email 1',
    title: 'Encrypt confidential NHSmail sent outside secure addresses',
    when: PracticeWhen(kinds: ['nhsmail-encrypt']),
    op: WhosNextOp.sendEncrypted,
    feedback:
        'Personal, sensitive or confidential data must never go to a non-secure email address unless it is '
        'encrypted. From NHSmail to an address that does not end in @nhs.net (and is not on the DCB1596 '
        'secure email list), add [secure]—with the square brackets—to the subject line. Local policy always '
        'comes first.',
    refs: [_nhsmailSecureRef, _nhsmailPolicyRef],
    trace: 'NHS England Digital secure email ([secure]); NHSmail policy (DCB1596)',
  ),
  PracticeRule(
    id: 'report-phishing',
    label: 'Security 1',
    title: 'Report suspicious emails—never click or forward them',
    when: PracticeWhen(kinds: ['phishing']),
    op: WhosNextOp.reportPhishing,
    feedback:
        'Urgency, strange sender addresses and requests to sign in or open an unexpected attachment are '
        'classic phishing signs. Do not click links, reply or forward the message to colleagues to ask. '
        'Report it straight through your IT or phishing-report route—if you did share details on a work '
        'device, contact IT immediately.',
    refs: [_ncscSpotRef, _ncscWhatToDoRef, _nhsmailPolicyRef],
    trace: 'NCSC spot scams & what to do (work device -> IT); NHSmail policy (do not forward)',
  ),
  PracticeRule(
    id: 'dont-turn-away',
    label: 'Records 1',
    title: 'Never turn a patient away for not knowing their NHS number',
    when: PracticeWhen(kinds: ['no-nhs-number']),
    op: WhosNextOp.traceAndBook,
    feedback:
        'Patients do not need to know their 10-digit NHS number to use NHS services. Trace the existing '
        'record safely on the Personal Demographics Service (PDS) using name, date of birth and address so '
        'you avoid creating a duplicate record.',
    refs: [_nhsNumRef, _pdsRef],
    trace: 'NHS website Find your NHS number; NHS England Digital PDS',
  ),
  PracticeRule(
    id: 'arrange-accessible',
    label: 'Access 1',
    title: 'Meet communication needs and book a professional interpreter',
    when: PracticeWhen(kinds: ['accessible']),
    op: WhosNextOp.arrangeAccessible,
    feedback:
        'Under the Accessible Information Standard, record and meet the format a patient needs (such as '
        'large print, easy read or BSL). For language interpreting, arrange a qualified interpreter '
        '(often with extra appointment time)—do not ask family members or friends to interpret clinical '
        'conversations (and never children under 16 except for immediate necessary treatment).',
    refs: [_aisRef, _interpretingRef],
    trace: 'Accessible Information Standard; NHS interpreting improvement framework',
  ),
  PracticeRule(
    id: 'refuse-shared-login',
    label: 'Security 2',
    title: 'Never share your login, password or smartcard',
    when: PracticeWhen(kinds: ['shared-login']),
    op: WhosNextOp.refuseLoginShare,
    feedback:
        'You must never access, change or use another person\'s username, password, email account or '
        'smartcard—even briefly to help out. If a colleague needs to cover a mailbox, ask your manager to '
        'arrange proper shared-mailbox access.',
    refs: [_nhsmailPolicyRef, _smartcardsRef],
    trace: 'NHSmail policy (acceptable use); NHS England smartcards and access controls',
  ),
  PracticeRule(
    id: 'set-cover',
    label: 'Inbox 1',
    title: 'Set safe out-of-office cover before leave',
    when: PracticeWhen(kinds: ['leave-cover']),
    op: WhosNextOp.setOutOfOffice,
    feedback:
        'Before annual leave, set an automatic out-of-office reply naming a team contact or shared inbox '
        'for urgent enquiries, and hand over any ticking clocks or open breaches. Never include patient '
        'names or confidential details in an automatic reply.',
    refs: [_oooRef, _nhsmailPolicyRef],
    trace: 'Microsoft Outlook out-of-office guidance; NHSmail safe-use practice',
  ),
];

/// Fallback rule: handle routine non-urgent admin once higher priorities are clear.
const whosNextFallback = PracticeRule(
  id: 'routine-filing',
  label: 'Routine',
  title: 'Handle routine admin after urgent work and clocks',
  when: PracticeWhen(),
  op: WhosNextOp.fileRoutine,
  feedback:
      'Non-urgent stationery orders, newsletter emails and filing still matter, so handle or file them '
      'neatly once clinical safety, active breaches, cancellations and time-limited clocks are sorted. '
      'Do not mark routine messages as urgent. (The access policy covers elective care order; handling '
      'routine office mail afterwards is good admin practice.)',
  refs: [_accessPolicyRef],
  trace: 'Common outpatient admin triage (non-urgent work follows clinical & statutory priorities)',
);

const whosNextConditions = <PracticeCondition>[
  PracticeCondition(
    result: 'lose',
    test: 'any-flag',
    flag: 'safety-delayed',
    text: 'A clinical safety or safeguarding message was left behind less urgent admin.',
  ),
  PracticeCondition(
    result: 'lose',
    test: 'any-flag',
    flag: 'deadline-missed',
    text: 'An urgent breach, cancellation, time-limited clock or handover was delayed.',
  ),
  PracticeCondition(
    result: 'lose',
    test: 'any-flag',
    flag: 'patient-dropped',
    text: 'A patient was turned away or an active referral was dropped.',
  ),
  PracticeCondition(
    result: 'lose',
    test: 'any-flag',
    flag: 'data-breach',
    text: 'Confidential patient information was sent unencrypted or exposed to unauthorised recipients.',
  ),
  PracticeCondition(
    result: 'lose',
    test: 'any-flag',
    flag: 'security-breach',
    text: 'Account security was put at risk (phishing or shared login).',
  ),
  PracticeCondition(
    result: 'lose',
    test: 'any-flag',
    flag: 'accessibility-failed',
    text: 'A patient\'s communication or interpreting need was not met safely.',
  ),
  PracticeCondition(
    result: 'win',
    test: 'all-match',
    text: 'Every inbox item was triaged and handled right.',
  ),
  PracticeCondition(result: 'partial', test: 'always', text: 'Some inbox items differed from the rules.'),
];

const whosNextPrompts = [
  'Which email felt loudest, and was it actually the most urgent?',
  'Which rule in this inbox is easiest to forget on a busy morning?',
  'What short checklist would help you triage a shared mailbox in five minutes?',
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
  List<String> tags = const [],
  required String about,
  required String text,
  required String day,
  required List<PracticeChoice> choices,
  String trace = '',
}) => PracticeStep(
  id: id,
  kind: kind,
  tags: [...tags, '$_about$about'],
  text: text,
  dates: {'event': day},
  choices: r.shuffled(choices),
  trace: trace,
);

typedef _StepMaker = PracticeStep Function(SeededRandom r, PracticePerson p, String day);

/// 3 triage step makers (step 1 of each inbox): one per triage rule.
final _triageSteps = <_StepMaker>[
  // 1. clinical-safety-first
  (r, p, day) => _step(
    r,
    id: 'triage-safety',
    kind: 'pick-first',
    tags: ['safety'],
    about: 'Morning triage',
    text:
        'Three unread messages arrive at 8:30am. Which one do you open first?\n\n'
        '• A: A colleague marks an email "URGENT" asking for last month\'s stationery totals.\n'
        '• B: A district nurse writes that ${p.name} has new severe symptoms and needs an urgent review.\n'
        '• C: A formal written complaint letter arrived yesterday (3 working days to acknowledge).',
    day: day,
    choices: [
      _do(WhosNextOp.pickSafety, 'Open B: the nurse flagging worsening symptoms for ${p.name}'),
      _do(WhosNextOp.delaySafety, 'Open A: the colleague\'s "URGENT" stationery request'),
      PracticeChoice(
        id: 'pick-complaint-over-safety',
        label: 'Open C: the complaint letter first',
        op: WhosNextOp.delaySafetyClock,
      ),
    ],
    trace: 'Clinical priority / safeguarding ahead of admin clocks and noise',
  ),
  // 2. breach-or-cancel-first
  (r, p, day) => _step(
    r,
    id: 'triage-urgent',
    kind: 'pick-first',
    tags: ['urgent'],
    about: 'Midday triage',
    text:
        'Three unread messages arrive at noon (no patient safety risks). Which one do you open first?\n\n'
        '• A: A clinic manager says today\'s afternoon clinic is cancelled—10 patients need calling now.\n'
        '• B: A patient emailed asking for a copy of their letters (1-month subject access request clock).\n'
        '• C: A newsletter about next quarter\'s car-parking permit renewal.',
    day: day,
    choices: [
      _do(WhosNextOp.pickUrgent, 'Open A: today\'s cancelled clinic so patients are told immediately'),
      _do(WhosNextOp.delayDeadline, 'Open C: the car-parking newsletter'),
      PracticeChoice(
        id: 'pick-sar-over-cancel',
        label: 'Open B: the subject access request first (1-month deadline)',
        op: WhosNextOp.delayDeadlineClock,
      ),
    ],
    trace: 'Immediate hospital cancellation ahead of 1-month SAR and routine mail',
  ),
  // 3. statutory-clock-first
  (r, p, day) => _step(
    r,
    id: 'triage-clock',
    kind: 'pick-first',
    about: 'Afternoon triage',
    text:
        'No safety alerts or breaches are waiting. Three messages remain—which one do you open first?\n\n'
        '• A: An e-RS Appointment Slot Issue (ASI) for ${p.name} waiting to be booked into a clinic.\n'
        '• B: A reminder to tidy the shared drive before Friday next week.\n'
        '• C: A manager asking in all-caps for the room name of next month\'s team away day.',
    day: day,
    choices: [
      _do(WhosNextOp.pickClock, 'Open A: the e-RS Appointment Slot Issue for ${p.name}'),
      _do(WhosNextOp.pickWrongOrder, 'Open C: the all-caps email about next month\'s away day'),
      PracticeChoice(
        id: 'pick-tidy-over-asi',
        label: 'Open B: the shared-drive reminder',
        op: WhosNextOp.pickTidyFirst,
      ),
    ],
    trace: 'Active e-RS ASI worklist ahead of routine admin and loud non-urgent mail',
  ),
];

/// 10 inbox action step makers: 9 action rules plus the routine fallback.
final _actionSteps = <_StepMaker>[
  // 4. route-complaint
  (r, p, day) => _step(
    r,
    id: 'formal-complaint',
    kind: 'complaint',
    about: p.name,
    text:
        '${p.name} sends an email formally complaining about how ${p.he} was spoken to at reception last '
        'week and asking for an investigation.',
    day: day,
    choices: [
      _do(
        WhosNextOp.logComplaint,
        'Log the date received, keep it confidential, and pass it straight to the complaints team today',
      ),
      _do(WhosNextOp.argueBack, 'Reply defending the reception team and ask ${p.him} to drop the complaint'),
      _do(WhosNextOp.delayDeadline, 'Leave it in the shared inbox until next week\'s team meeting'),
    ],
    trace: 'NHS England complaints guidance (3 working days)',
  ),
  // 5. signpost-pals
  (r, p, day) => _step(
    r,
    id: 'pals-enquiry',
    kind: 'pals',
    about: p.name,
    text:
        '${p.name}\'s relative writes to your hospital outpatient desk to say they feel confused about what '
        'happens next and want confidential advice to sort out a small communication issue quickly.',
    day: day,
    choices: [
      _do(
        WhosNextOp.signpostPals,
        'Share PALS contact details for confidential support, and mention formal complaints and advocacy too',
      ),
      _do(
        WhosNextOp.dropPatient,
        'Tell them nothing can be done unless they write a formal letter to the Chief Executive',
      ),
      _do(WhosNextOp.wrongRoute, 'Forward the email to the IT helpdesk to log a ticket'),
    ],
    trace: 'NHS website PALS page',
  ),
  // 6. action-asi
  (r, p, day) => _step(
    r,
    id: 'ers-asi',
    kind: 'asi',
    about: p.name,
    text:
        'An e-RS Appointment Slot Issue (ASI) arrives for ${p.name}: the GP could not find an available '
        'outpatient slot on the system.',
    day: day,
    choices: [
      _do(
        WhosNextOp.actionAsi,
        'Pick it up on the worklist and arrange a suitable clinic slot following trust rules',
      ),
      _do(WhosNextOp.dropPatient, 'Reject the referral straight back to the GP because no slot showed up'),
      _do(WhosNextOp.delayDeadline, 'Ignore the ASI list until the next batch of slots releases next month'),
    ],
    trace: 'NHS England Digital e-RS glossary (ASI)',
  ),
  // 7. encrypt-nhsmail
  (r, p, day) => _step(
    r,
    id: 'nhsmail-send',
    kind: 'nhsmail-encrypt',
    about: p.name,
    text:
        'Local policy allows emailing ${p.name}\'s appointment letter to ${p.his} personal webmail address '
        '(not @nhs.net and not on the DCB1596 secure list), as long as it is encrypted.',
    day: day,
    choices: [
      _do(
        WhosNextOp.sendEncrypted,
        'Double-check the address and send from NHSmail with [secure] in the subject line',
      ),
      _do(
        WhosNextOp.sendUnencrypted,
        'Send the letter normally without [secure] because NHSmail is already internal',
      ),
      PracticeChoice(
        id: 'manual-forward-personal',
        label: 'Forward it from your personal email account instead',
        op: WhosNextOp.sendFromPersonal,
      ),
    ],
    trace: 'NHS England Digital secure email guidance ([secure])',
  ),
  // 8. report-phishing
  (r, p, day) => _step(
    r,
    id: 'phishing-email',
    kind: 'phishing',
    about: 'NHSmail alert',
    text:
        'An email from "it-support-nhs-verify@example-alerts.test" warns your mailbox closes in 2 hours '
        'unless you click a link and enter your NHSmail password and smartcard passcode.',
    day: day,
    choices: [
      _do(
        WhosNextOp.reportPhishing,
        'Do not click or reply; report it through the trust\'s IT or phishing-report route',
      ),
      _do(WhosNextOp.securityBreach, 'Click the link quickly so your mailbox does not get locked'),
      _do(
        WhosNextOp.spreadPhish,
        'Forward the email with its live link to the whole team asking if it is real',
      ),
    ],
    trace: 'NCSC phishing guidance',
  ),
  // 9. dont-turn-away
  (r, p, day) => _step(
    r,
    id: 'missing-nhs-number',
    kind: 'no-nhs-number',
    about: p.name,
    text:
        '${p.name} messages to book a follow-up but says: "I\'m sorry, I don\'t know my 10-digit NHS '
        'number. Can I still be booked?"',
    day: day,
    choices: [
      _do(
        WhosNextOp.traceAndBook,
        'Reassure ${p.him} it is not required, trace ${p.his} existing record on the Personal Demographics '
        'Service (PDS), and book safely',
      ),
      _do(
        WhosNextOp.dropPatient,
        'Tell ${p.him} you cannot book ${p.him} until ${p.he} comes back with ${p.his} NHS number',
      ),
      _do(WhosNextOp.makeDuplicate, 'Create a brand-new blank patient record without searching PDS first'),
    ],
    trace: 'NHS website Find your NHS number; PDS',
  ),
  // 10. arrange-accessible
  (r, p, day) => _step(
    r,
    id: 'interpreter-need',
    kind: 'accessible',
    about: p.name,
    text:
        'A referral note for ${p.name} flags that ${p.he} needs a qualified British Sign Language (BSL) '
        'interpreter for ${p.his} upcoming outpatient appointment.',
    day: day,
    choices: [
      _do(
        WhosNextOp.arrangeAccessible,
        'Record the need and book a qualified interpreter through the trust service before confirming',
      ),
      _do(
        WhosNextOp.accessibilityFailed,
        'Ask ${p.him} to bring a relative or neighbour to interpret instead',
      ),
      PracticeChoice(
        id: 'book-without-interpreter',
        label: 'Book the clinic slot without arranging any interpreting support',
        op: WhosNextOp.skipInterpreter,
      ),
    ],
    trace: 'Accessible Information Standard; NHS interpreting framework',
  ),
  // 11. refuse-shared-login
  (r, p, day) => _step(
    r,
    id: 'shared-login-ask',
    kind: 'shared-login',
    about: 'Team mailbox',
    text:
        'A new starter messages you: "I still don\'t have access to the referrals inbox. Can I borrow your '
        'NHSmail password and smartcard for an hour to clear the queue?"',
    day: day,
    choices: [
      _do(
        WhosNextOp.refuseLoginShare,
        'Politely refuse, never share logins, and ask your manager to arrange proper shared-mailbox access',
      ),
      _do(WhosNextOp.securityBreach, 'Write down your password so they can help clear the backlog faster'),
      PracticeChoice(
        id: 'lend-smartcard',
        label: 'Leave your smartcard logged in at your desk for them to use',
        op: WhosNextOp.lendSmartcard,
      ),
    ],
    trace: 'NHSmail policy; smartcards and access controls',
  ),
  // 12. set-cover
  (r, p, day) => _step(
    r,
    id: 'annual-leave-cover',
    kind: 'leave-cover',
    about: 'Leave handover',
    text:
        'It is 4:45pm on your last shift before a week of annual leave. Two urgent items are still open, '
        'and you have not set up an out-of-office message yet.',
    day: day,
    choices: [
      _do(
        WhosNextOp.setOutOfOffice,
        'Hand over the open items and set an out-of-office naming team cover, with no patient details',
      ),
      _do(
        WhosNextOp.delayDeadline,
        'Close your laptop without a handover or automatic reply—it can wait a week',
      ),
      _do(
        WhosNextOp.oooDisclosure,
        'Put the waiting patients\' names in your out-of-office message so cover knows who to call',
      ),
    ],
    trace: 'Outlook out-of-office guidance; NHSmail confidentiality',
  ),
  // 13. routine-filing (fallback)
  (r, p, day) => _step(
    r,
    id: 'routine-stationery',
    kind: 'general',
    about: 'Routine admin',
    text:
        'With all urgent alerts, breaches and time-limited clocks clear, one message remains: a routine '
        'monthly email asking whether your desk needs extra printer paper next week.',
    day: day,
    choices: [
      _do(WhosNextOp.fileRoutine, 'Reply calmly or file it for the weekly stationery order'),
      _do(WhosNextOp.distractUrgent, 'Flag it as high priority and escalate it to the service manager today'),
      PracticeChoice(
        id: 'mark-as-complaint',
        label: 'Mark it as a formal complaint so someone else sees it',
        op: WhosNextOp.wrongRoute,
      ),
    ],
    trace: 'Routine admin follows urgent priorities',
  ),
];

const _inboxNames = [
  'Outpatient referrals inbox',
  'Central booking mailbox',
  'Clinic reception inbox',
  'Patient queries mailbox',
  'Admin shared inbox',
];

const _actionsPerInbox = 2;

class WhosNextGame extends PracticeGame {
  const WhosNextGame();

  @override
  String get id => 'whos-next';

  @override
  String get title => "Who's next";

  @override
  String get about =>
      'Triage a busy NHS admin inbox: pick what goes first, then handle complaints, e-RS worklists, '
      'secure email and accessibility.';

  @override
  Set<String> get programs => const {
    'nhs administrator (band 2 to 4)',
    'project coordinator and administrator',
    "service users' rights and care",
  };

  @override
  PracticeModel get model => const WhosNextModel();

  @override
  String get caseWord => 'inbox';

  @override
  String get casesWord => 'inboxes';

  @override
  String get ask => 'What do you do?';

  @override
  String get loseText => 'Care, a deadline, security or access was put at risk';

  @override
  int get practiceCases => 4;

  @override
  int get checkCases => 3;

  static const goal =
      'Decide which message goes first in each inbox, then handle two everyday tasks safely and on time. '
      'Clinical safety, active breaches and statutory clocks always come ahead of noise and routine work.';

  @override
  PracticeScenario generate(int seed, {required int cases}) => _scenario(seed, cases);

  /// Every triage rule and every action rule (5 inboxes x 3 = 15 choices), for the rule check.
  PracticeScenario everyCase(int seed) => _scenario(seed, _actionSteps.length ~/ _actionsPerInbox);

  PracticeScenario _scenario(int seed, int cases) {
    final r = SeededRandom(seed);
    final names = r.shuffled(practiceSurnames);
    final inboxes = r.shuffled(_inboxNames);
    final triage = r.shuffled(_triageSteps);
    final actions = r.shuffled(_actionSteps);
    var n = 0, aIdx = 0;
    PracticePerson person() => practicePerson(r, names[n++ % names.length]);

    PracticeCase make(int i) {
      var day = _workday(addDays('2026-01-05', r.between(0, 270)));
      final steps = <PracticeStep>[triage[i % triage.length](r, person(), day)];
      for (var k = 0; k < _actionsPerInbox; k++) {
        day = _workday(addDays(day, r.between(0, 1)));
        steps.add(actions[aIdx++ % actions.length](r, person(), day));
      }
      return PracticeCase(
        id: 'i${i + 1}',
        title: inboxes[i % inboxes.length],
        intro: 'First decide which message to open, then handle the next two inbox items.',
        steps: steps,
        end: addDays(day, 1),
      );
    }

    return PracticeScenario(
      game: id,
      title: title,
      goal: goal,
      seed: seed,
      rules: whosNextRules,
      fallback: whosNextFallback,
      cases: [for (var i = 0; i < cases; i++) make(i)],
      conditions: whosNextConditions,
      prompts: whosNextPrompts,
      notes:
          'All patients, senders and inboxes are made up. At work, always follow your own '
          'organisation\'s triage, email, complaints and safeguarding policies.',
    );
  }
}
