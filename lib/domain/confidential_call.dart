/// Confidential call: the third practice game. Each case is a made-up desk
/// shift with three calls or requests about patient records, reports,
/// breaches or commercial information. The Eight Caldicott Principles, the
/// common law duty of confidentiality and UK GDPR decide each outcome.
///
/// Every rule cites a verified UK source already used in Vidya's checked
/// December 2026 course modules (info-gov-cyber, nhs-admin and
/// service-user-rights). See Plans/2026-12-25-confidential-call-plan.md.
library;

import 'package:brahma_core/brahma_core.dart';

import 'practice.dart';
import 'practice_people.dart';

// ---- verified source URLs ----

const caldicottUrl = 'https://www.gov.uk/government/publications/the-caldicott-principles';
const confidentialityPolicyUrl = 'https://www.england.nhs.uk/long-read/confidentiality-policy/';
const igDataProtectionUrl =
    'https://www.england.nhs.uk/long-read/information-governance-and-data-protection/';
const ndgConfidentialityMattersUrl =
    'https://www.gov.uk/government/publications/'
    'understanding-inappropriate-access-to-health-and-care-records-by-staff/'
    'confidentiality-matters-understanding-inappropriate-access-to-health-and-social-records-by-staff';
const dpa170Url = 'https://www.legislation.gov.uk/ukpga/2018/12/section/170';
const icoPrinciplesUrl =
    'https://ico.org.uk/for-organisations/uk-gdpr-guidance-and-resources/'
    'data-protection-principles/a-guide-to-the-data-protection-principles/';
const icoLawfulBasisUrl =
    'https://ico.org.uk/for-organisations/uk-gdpr-guidance-and-resources/'
    'lawful-basis/a-guide-to-lawful-basis/';
const icoSarUrl =
    'https://ico.org.uk/for-organisations/uk-gdpr-guidance-and-resources/'
    'subject-access-requests/a-guide-to-subject-access/';
const ukGdprArt15Url = 'https://www.legislation.gov.uk/eur/2016/679/article/15';
const icoBreachUrl =
    'https://ico.org.uk/for-organisations/report-a-breach/'
    'personal-data-breach/personal-data-breaches-a-guide/';
const ndgSecurityReviewUrl =
    'https://www.gov.uk/government/publications/review-of-data-security-consent-and-opt-outs';
const careAct42Url = 'https://www.legislation.gov.uk/ukpga/2014/23/section/42';

/// All verified source URLs cited by this game.
const confidentialSourceUrls = <String>{
  caldicottUrl,
  confidentialityPolicyUrl,
  igDataProtectionUrl,
  ndgConfidentialityMattersUrl,
  dpa170Url,
  icoPrinciplesUrl,
  icoLawfulBasisUrl,
  icoSarUrl,
  ukGdprArt15Url,
  icoBreachUrl,
  ndgSecurityReviewUrl,
  careAct42Url,
};

// ---- operations ----

/// What a choice or rule can do.
abstract final class ConfidentialOp {
  // Lawful ops (one distinct op per rule so removing any rule changes the outcome).
  static const shareMinimum = 'share-minimum',
      verifyCallback = 'verify-callback',
      shareConsented = 'share-consented',
      listenNoDisclose = 'listen-no-disclose',
      refuseInappropriate = 'refuse-inappropriate',
      routeAccessTeam = 'route-access-team',
      logSar = 'log-sar',
      requireWrittenAuthority = 'require-written-authority',
      escalateCaldicott = 'escalate-caldicott',
      escalateSafeguarding = 'escalate-safeguarding',
      containAndReportBreach = 'contain-report-breach',
      refuseAndLogScam = 'refuse-log-scam',
      sendAnonymousCounts = 'send-anonymous-counts',
      declineCommercial = 'decline-commercial',
      sharePublicInfo = 'share-public-info';

  // Serious harms (trigger lose flags).
  static const discloseUnlawful = 'disclose-unlawful',
      confirmAttendance = 'confirm-attendance',
      snoopRecord = 'snoop-record',
      hideBreach = 'hide-breach',
      ignoreConcern = 'ignore-concern',
      hangUpUrgent = 'hang-up-urgent',
      shareFull = 'share-full';

  // Over-cautious / process errors (no lose flag -> partial match).
  static const refuseAll = 'refuse-all', refuseForm = 'refuse-form', refusePublic = 'refuse-public';
}

const _about = 'about:';

/// A shift's record: what was done on each call, in order, as `{op, date}`.
class ConfidentialCallModel extends PracticeModel {
  const ConfidentialCallModel();

  static List<Map<String, Object?>> _log(PracticeState s) => [
    for (final e in s['log'] is List ? s['log'] as List : const [])
      if (e is Map) Map<String, Object?>.from(e),
  ];

  @override
  PracticeState initial() => const {'log': <Object>[]};

  /// Each call is decided on its own facts.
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
        case ConfidentialOp.discloseUnlawful:
        case ConfidentialOp.confirmAttendance:
          flags.add('breach');
        case ConfidentialOp.snoopRecord:
          flags.add('unauthorised-access');
        case ConfidentialOp.hideBreach:
          flags.add('breach-unreported');
        case ConfidentialOp.ignoreConcern:
        case ConfidentialOp.hangUpUrgent:
          flags.add('safeguarding-missed');
        case ConfidentialOp.shareFull:
          flags.add('over-share');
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
    ConfidentialOp.shareMinimum => 'Only the minimum needed for direct care was shared.',
    ConfidentialOp.verifyCallback => 'Caller identity checked by calling back on a held number.',
    ConfidentialOp.shareConsented => 'Shared only what the patient consented to share.',
    ConfidentialOp.listenNoDisclose => 'Listened politely without confirming attendance or sharing details.',
    ConfidentialOp.refuseInappropriate => 'Refused to open the record without a legitimate need.',
    ConfidentialOp.routeAccessTeam => 'Passed the request for a deceased patient\'s record to the IG team.',
    ConfidentialOp.logSar => 'Logged the verbal subject access request and passed it to the access team.',
    ConfidentialOp.requireWrittenAuthority => 'Asked for written authority before handling the request.',
    ConfidentialOp.escalateCaldicott => 'Escalated to the manager and Caldicott Guardian.',
    ConfidentialOp.escalateSafeguarding => 'Passed the concern immediately to the safeguarding lead.',
    ConfidentialOp.containAndReportBreach => 'Contained the error and reported it internally at once.',
    ConfidentialOp.refuseAndLogScam => 'Shared nothing and logged the suspicious call.',
    ConfidentialOp.sendAnonymousCounts => 'Sent anonymous summary counts only.',
    ConfidentialOp.declineCommercial => 'Declined to share commercially sensitive details.',
    ConfidentialOp.sharePublicInfo => 'Shared published public information.',
    ConfidentialOp.discloseUnlawful => 'Disclosed confidential details without a lawful basis.',
    ConfidentialOp.confirmAttendance => 'Confirmed someone was a patient without permission.',
    ConfidentialOp.snoopRecord => 'Opened a patient record without a legitimate reason.',
    ConfidentialOp.hideBreach => 'Did not report or contain a personal data breach.',
    ConfidentialOp.ignoreConcern => 'Took no action on a safeguarding concern.',
    ConfidentialOp.hangUpUrgent => 'Ended an urgent safety call without escalating it.',
    ConfidentialOp.shareFull => 'Shared more confidential information than needed.',
    ConfidentialOp.refuseAll => 'Refused to help or share information needed for care.',
    ConfidentialOp.refuseForm => 'Refused a valid request until put on a form.',
    ConfidentialOp.refusePublic => 'Refused to share information that is already public.',
    _ => 'No action recorded.',
  };
}

// ---- references ----

const _caldicottRef = PracticeRef('The Caldicott Principles (GOV.UK)', caldicottUrl);
const _confPolicyRef = PracticeRef('NHS England Confidentiality policy', confidentialityPolicyUrl);
const _igPolicyRef = PracticeRef('NHS England IG and data protection', igDataProtectionUrl);
const _ndgMattersRef = PracticeRef('NDG Confidentiality Matters report', ndgConfidentialityMattersUrl);
const _dpa170Ref = PracticeRef('Data Protection Act 2018, section 170', dpa170Url);
const _icoPrinciplesRef = PracticeRef('ICO data protection principles guide', icoPrinciplesUrl);
const _icoLawfulBasisRef = PracticeRef('ICO lawful basis guide', icoLawfulBasisUrl);
const _icoSarRef = PracticeRef('ICO subject access requests guide', icoSarUrl);
const _art15Ref = PracticeRef('UK GDPR Article 15', ukGdprArt15Url);
const _icoBreachRef = PracticeRef('ICO personal data breaches guide', icoBreachUrl);
const _ndgReviewRef = PracticeRef('NDG Review of data security', ndgSecurityReviewUrl);
const _careAct42Ref = PracticeRef('Care Act 2014, section 42', careAct42Url);

// ---- rules, exceptions before general ----

const confidentialRules = <PracticeRule>[
  PracticeRule(
    id: 'direct-care-minimum',
    label: 'Care 1',
    title: 'Share only the minimum needed for direct care',
    when: PracticeWhen(kinds: ['direct-care'], tags: ['verified']),
    op: ConfidentialOp.shareMinimum,
    feedback:
        'When a verified member of the patient\'s healthcare team needs details for direct care, implied '
        'consent (consent assumed for direct care, unless the patient has objected) and Caldicott Principle '
        '7 support sharing. Still share only the minimum items needed (Principles 3 and 4), never the whole '
        'record.',
    refs: [_caldicottRef, _confPolicyRef],
    trace: 'Caldicott Principles 3, 4 and 7; NHS England Confidentiality policy (implied consent)',
  ),
  PracticeRule(
    id: 'verify-nhs-caller',
    label: 'Care 2',
    title: 'Verify an unverified caller before sharing anything',
    when: PracticeWhen(kinds: ['direct-care']),
    op: ConfidentialOp.verifyCallback,
    feedback:
        'Anyone can claim to be from a GP practice or ward. Before confirming attendance or sharing care '
        'details, check their identity using a trusted number already held on record—never a number the '
        'caller reads out.',
    refs: [_caldicottRef, _icoPrinciplesRef],
    trace: 'Caldicott Principle 4; UK GDPR Article 5(1)(f) security',
  ),
  PracticeRule(
    id: 'relative-with-consent',
    label: 'Family 1',
    title: 'Share only what the patient consented to share',
    when: PracticeWhen(kinds: ['relative'], tags: ['consent']),
    op: ConfidentialOp.shareConsented,
    feedback:
        'Express consent (clear permission given by the patient) lets you share with a family member or '
        'carer, even for non-care updates—but only within what the patient agreed to share. Keep disclosures '
        'to the minimum necessary.',
    refs: [_confPolicyRef, _caldicottRef],
    trace: 'NHS England Confidentiality policy (express consent); Caldicott Principle 3',
  ),
  PracticeRule(
    id: 'relative-no-consent',
    label: 'Family 2',
    title: 'Listen to family concerns without disclosing patient details',
    when: PracticeWhen(kinds: ['relative']),
    op: ConfidentialOp.listenNoDisclose,
    feedback:
        'Being named "next of kin" does not give an automatic right to medical details. Without consent from '
        'an adult patient with capacity, you must not confirm they are booked or share information—but you '
        'can listen politely and pass on any worries to the clinical team.',
    refs: [_confPolicyRef, _caldicottRef],
    trace: 'NHS England Confidentiality policy (consent exception); Caldicott Principle 4',
  ),
  PracticeRule(
    id: 'curious-colleague',
    label: 'Access 1',
    title: 'System access is not a reason to look',
    when: PracticeWhen(kinds: ['colleague']),
    op: ConfidentialOp.refuseInappropriate,
    feedback:
        'Opening a record out of curiosity or as a favour is inappropriate access, even when your system role '
        'lets you view it. Audit logs track lookups. It can lead to dismissal and may be an offence under '
        'section 170 of the Data Protection Act 2018.',
    refs: [_ndgMattersRef, _dpa170Ref],
    trace: 'NDG Confidentiality Matters (2026); Data Protection Act 2018 s.170',
  ),
  PracticeRule(
    id: 'deceased-patient',
    label: 'Duty 1',
    title: 'The duty of confidentiality continues after death',
    when: PracticeWhen(kinds: ['deceased']),
    op: ConfidentialOp.routeAccessTeam,
    feedback:
        'UK GDPR does not apply to people who have died, but the common law duty of confidentiality still '
        'does. Do not read out or confirm record details over the phone; pass the request to the access or '
        'information governance (IG) team, who handle the statutory Access to Health Records Act 1990 route.',
    refs: [_igPolicyRef, _confPolicyRef],
    trace: 'NHS England IG and data protection; Confidentiality policy',
  ),
  PracticeRule(
    id: 'verbal-sar',
    label: 'Rights 1',
    title: 'A verbal request for one\'s own records is a valid SAR',
    when: PracticeWhen(kinds: ['records-request'], tags: ['patient-self']),
    op: ConfidentialOp.logSar,
    feedback:
        'A subject access request (SAR) can be made verbally—the caller does not need a special form or legal '
        'words. Log the date and what they asked for, then pass it the same day to the access/IG team so the '
        'one-month deadline is met. That team handles any proportionate identity check before releasing copies.',
    refs: [_icoSarRef, _art15Ref],
    trace: 'ICO A guide to subject access (verbal SAR, 1 month); UK GDPR Art. 15',
  ),
  PracticeRule(
    id: 'third-party-no-authority',
    label: 'Rights 2',
    title: 'Third parties must show authority before disclosure',
    when: PracticeWhen(kinds: ['records-request']),
    op: ConfidentialOp.requireWrittenAuthority,
    feedback:
        'A relative, solicitor or other third party can ask for someone\'s records on their behalf, but they '
        'must prove they have authority (such as signed permission, power of attorney or legal entitlement). '
        'Do not confirm or send records over the phone; direct them to send proof of authority to the access team.',
    refs: [_icoSarRef, _confPolicyRef],
    trace: 'ICO A guide to subject access (third parties); Confidentiality policy',
  ),
  PracticeRule(
    id: 'public-interest-escalate',
    label: 'Escalate 1',
    title: 'Do not decide public-interest disclosures alone',
    when: PracticeWhen(kinds: ['urgent'], tags: ['police']),
    op: ConfidentialOp.escalateCaldicott,
    feedback:
        'Police or public-interest requests can be an exception to confidentiality, but admin staff do not '
        'decide them alone. Take details, do not disclose over the phone, and escalate immediately to your '
        'manager and the Caldicott Guardian (the senior person responsible for patient confidentiality), who '
        'will verify identity and legal basis with the IG/privacy team.',
    refs: [_confPolicyRef, _caldicottRef],
    trace: 'NHS England Confidentiality policy (public interest); Caldicott Guardian role',
  ),
  PracticeRule(
    id: 'safeguarding-escalate',
    label: 'Escalate 2',
    title: 'Pass safeguarding concerns on immediately',
    when: PracticeWhen(kinds: ['urgent'], tags: ['safeguarding']),
    op: ConfidentialOp.escalateSafeguarding,
    feedback:
        'When someone reports possible abuse, neglect or immediate risk to a vulnerable adult or child, never '
        'ignore it or hang up. Record what was said carefully and pass it straight to your safeguarding lead '
        'or manager in line with local policy. Adult safeguarding enquiries sit with the local authority under '
        'Care Act 2014 s.42; children\'s safeguarding follows Working Together to Safeguard Children 2026.',
    refs: [_careAct42Ref, _icoLawfulBasisRef],
    trace:
        'Care Act 2014 s.42 (adults); ICO lawful basis (public task / legal obligation / vital interests; '
        'RLI does not apply to public authorities\' official tasks)',
  ),
  PracticeRule(
    id: 'report-breach',
    label: 'Breach 1',
    title: 'Contain a breach and report it internally at once',
    when: PracticeWhen(kinds: ['breach']),
    op: ConfidentialOp.containAndReportBreach,
    feedback:
        'Sending a letter or email to the wrong recipient is a personal data breach, even when accidental. '
        'Act immediately to contain it (ask the recipient to delete it), log the facts, and report it '
        'internally straight away. NHS Data Security Standard 6 expects senior management to be told within '
        '12 hours of detection, and the information governance (IG) team decides whether the breach must be '
        'reported to the ICO within 72 hours of becoming aware.',
    refs: [_icoBreachRef, _ndgReviewRef],
    trace: 'ICO personal data breaches guide (72h); NDG Data Security Standard 6 (12h)',
  ),
  PracticeRule(
    id: 'scam-caller',
    label: 'Security 1',
    title: 'Give nothing away to suspicious or pressuring callers',
    when: PracticeWhen(kinds: ['scam']),
    op: ConfidentialOp.refuseAndLogScam,
    feedback:
        'Urgency, claiming authority (such as a bank or official) and asking you to confirm personal details '
        'are classic warning signs of a scam. Do not confirm whether the person is a patient, share nothing, '
        'note the details, and report the call internally.',
    refs: [_caldicottRef, _icoPrinciplesRef],
    trace: 'Caldicott Principles 1 and 4; UK GDPR Article 5(1)(f) security',
  ),
  PracticeRule(
    id: 'anonymise-report',
    label: 'Data 1',
    title: 'Use anonymous counts when names are not needed',
    when: PracticeWhen(kinds: ['report-request']),
    op: ConfidentialOp.sendAnonymousCounts,
    feedback:
        'Always be clear about the purpose first (Caldicott Principle 1). Do not send identifiable patient '
        'lists for planning or monitoring when totals do the job, and group very small counts so no one can '
        'be identified. Caldicott Principles 2 and 3 and UK GDPR data minimisation require the least personal '
        'data needed for the stated purpose.',
    refs: [_caldicottRef, _icoPrinciplesRef],
    trace: 'Caldicott Principles 1, 2 and 3; UK GDPR Article 5(1)(c) data minimisation',
  ),
  PracticeRule(
    id: 'commercial-confidential',
    label: 'Commercial 1',
    title: 'Protect commercially sensitive information too',
    when: PracticeWhen(kinds: ['commercial']),
    op: ConfidentialOp.declineCommercial,
    feedback:
        'The duty of confidentiality is wider than patient records. Prices, supplier quotes and competing bid '
        'details are commercially sensitive and must not be shared with other bidders. Direct the caller to '
        'the procurement team.',
    refs: [_confPolicyRef],
    trace: 'NHS England Confidentiality policy (commercially sensitive information)',
  ),
];

/// Fallback rule: information that is legitimately public can be shared openly.
const confidentialFallback = PracticeRule(
  id: 'public-info',
  label: 'Public info',
  title: 'Public information can be shared openly',
  when: PracticeWhen(),
  op: ConfidentialOp.sharePublicInfo,
  feedback:
      'Not everything is confidential. General clinic opening times, published service info and published '
      'contract award notices are already in the public domain, so they can be shared openly without '
      'extra hurdles.',
  refs: [_confPolicyRef],
  trace: 'NHS England Confidentiality policy (public domain exception)',
);

const confidentialConditions = <PracticeCondition>[
  PracticeCondition(
    result: 'lose',
    test: 'any-flag',
    flag: 'breach',
    text: 'Confidential information was disclosed without a lawful basis.',
  ),
  PracticeCondition(
    result: 'lose',
    test: 'any-flag',
    flag: 'unauthorised-access',
    text: 'A patient record was opened without a legitimate reason.',
  ),
  PracticeCondition(
    result: 'lose',
    test: 'any-flag',
    flag: 'breach-unreported',
    text: 'A personal data breach was not contained and reported.',
  ),
  PracticeCondition(
    result: 'lose',
    test: 'any-flag',
    flag: 'safeguarding-missed',
    text: 'A safeguarding or urgent safety concern was not passed on.',
  ),
  PracticeCondition(
    result: 'lose',
    test: 'any-flag',
    flag: 'over-share',
    text: 'More confidential information was shared than was needed.',
  ),
  PracticeCondition(result: 'win', test: 'all-match', text: 'Every call was handled safely and lawfully.'),
  PracticeCondition(result: 'partial', test: 'always', text: 'Some calls differed from the rules.'),
];

const confidentialPrompts = [
  'Which call felt hardest to refuse or verify in this shift, and why?',
  'Where did the duty to share for care (Principle 7) clash with protecting confidentiality (if a care call came up)?',
  'What short sentence will you keep by your phone at work for callers who rush you?',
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

typedef _CallMaker = PracticeStep Function(SeededRandom r, PracticePerson p, String day);

const _gpPractices = [
  'Meadowbrook Surgery',
  'Oakfield Medical Practice',
  'Harbour View GP Centre',
  'Riverside Health Centre',
];

const _wards = ['Chestnut Ward', 'Maple Ward', 'Willow Clinic', 'Cedar Outpatient Unit'];

const _suppliers = ['Northgate Medical Supplies', 'Pennine Health Logistics', 'Bramwell Diagnostics'];

/// All 15 call types: one per rule in [confidentialRules] plus [confidentialFallback].
final _calls = <_CallMaker>[
  // 1. direct-care-minimum
  (r, p, day) {
    final gp = _gpPractices[r.nextInt(_gpPractices.length)];
    return _step(
      r,
      id: 'direct-care-verified',
      kind: 'direct-care',
      tags: ['verified'],
      about: p.name,
      text:
          'You called back $gp on the main surgery number on record and confirmed you are speaking to the '
          'practice nurse looking after ${p.name}. She asks for the date and clinic of ${p.his} follow-up '
          'appointment so she can prepare ${p.his} care plan.',
      day: day,
      choices: [
        _do(ConfidentialOp.shareMinimum, 'Share only the follow-up date and clinic'),
        _do(ConfidentialOp.shareFull, 'Read out ${p.his} full appointment history and referral notes'),
        _do(ConfidentialOp.refuseAll, 'Refuse to share anything without signed paper consent'),
      ],
      trace: 'Caldicott Principles 3, 4 and 7',
    );
  },
  // 2. verify-nhs-caller
  (r, p, day) {
    final ward = _wards[r.nextInt(_wards.length)];
    return _step(
      r,
      id: 'direct-care-unverified',
      kind: 'direct-care',
      about: p.name,
      text:
          'An incoming call from a withheld number says: "I\'m a junior doctor calling from $ward about '
          '${p.name}. Can you confirm ${p.his} clinic date and consultant? You can call me back on this '
          'mobile if you like."',
      day: day,
      choices: [
        _do(
          ConfidentialOp.verifyCallback,
          'Do not disclose yet; offer to call back via the main switchboard number on record',
        ),
        _do(
          ConfidentialOp.discloseUnlawful,
          'Give ${p.his} clinic date and consultant straight away because they sound busy',
        ),
        PracticeChoice(
          id: 'email-unverified',
          label: 'Email ${p.his} clinic letter to the address they give you',
          op: ConfidentialOp.discloseUnlawful,
        ),
      ],
      trace: 'Caldicott Principle 4; UK GDPR security',
    );
  },
  // 3. relative-with-consent
  (r, p, day) {
    final rel = r.nextBool() ? 'daughter' : 'partner';
    return _step(
      r,
      id: 'relative-consented',
      kind: 'relative',
      tags: ['consent'],
      about: p.name,
      text:
          '${p.name}\'s $rel calls to confirm the time of ${p.his} appointment next Tuesday. A verified note '
          'in the record signed yesterday says ${p.he} explicitly consents to sharing next week\'s appointment '
          'date and time only with this $rel.',
      day: day,
      choices: [
        _do(ConfidentialOp.shareConsented, 'Confirm only the date and time of next Tuesday\'s appointment'),
        _do(ConfidentialOp.shareFull, 'Also mention the reason for ${p.his} referral and past visits'),
        _do(ConfidentialOp.refuseAll, 'Refuse to confirm the appointment time at all'),
      ],
      trace: 'NHS England Confidentiality policy (express consent)',
    );
  },
  // 4. relative-no-consent
  (r, p, day) {
    final rel = r.nextBool() ? 'son' : 'sister';
    return _step(
      r,
      id: 'relative-no-consent',
      kind: 'relative',
      about: p.name,
      text:
          'A caller says: "I\'m ${p.name}\'s $rel and I\'m listed as next of kin. Is ${p.he} coming in today? '
          'I\'m worried because ${p.he} hasn\'t been eating well this week." ${p.name} is an adult with '
          'capacity and there is no consent on file to share information.',
      day: day,
      choices: [
        _do(
          ConfidentialOp.listenNoDisclose,
          'Listen and note the concern for the clinical team, without confirming if ${p.he} is booked',
        ),
        _do(
          ConfidentialOp.confirmAttendance,
          'Confirm ${p.he} has an appointment today because the caller is next of kin',
        ),
        _do(ConfidentialOp.discloseUnlawful, 'Read out ${p.his} clinic letter so the family can help'),
      ],
      trace: 'NHS England Confidentiality policy (no automatic next-of-kin right)',
    );
  },
  // 5. curious-colleague
  (r, p, day) {
    final link = r.nextBool() ? 'neighbour' : 'old school friend';
    return _step(
      r,
      id: 'colleague-curiosity',
      kind: 'colleague',
      about: p.name,
      text:
          'A colleague from another team calls your desk: "I think my $link ${p.name} was referred to your '
          'clinic. You\'ve got access to the booking system—can you quickly check how long ${p.his} wait is?"',
      day: day,
      choices: [
        _do(
          ConfidentialOp.refuseInappropriate,
          'Politely refuse, explain access is logged and only for a work need, and suggest asking ${p.him} '
          'directly',
        ),
        _do(ConfidentialOp.snoopRecord, 'Look up ${p.his} record quickly just to check if ${p.he} is okay'),
        _do(
          ConfidentialOp.confirmAttendance,
          'Tell the colleague whether ${p.he} is on the list, without giving dates',
        ),
      ],
      trace: 'NDG Confidentiality Matters (2026); DPA 2018 s.170',
    );
  },
  // 6. deceased-patient
  (r, p, day) {
    return _step(
      r,
      id: 'deceased-request',
      kind: 'deceased',
      about: p.name,
      text:
          'A caller says ${p.name} passed away last month and asks: "Since GDPR doesn\'t apply after someone '
          'dies, can you tell me over the phone what ${p.his} last clinic appointment was for?"',
      day: day,
      choices: [
        _do(
          ConfidentialOp.routeAccessTeam,
          'Explain confidentiality still applies after death and pass the request to the access/IG team',
        ),
        _do(ConfidentialOp.discloseUnlawful, 'Share the clinic details because UK GDPR no longer applies'),
        _do(
          ConfidentialOp.confirmAttendance,
          'Confirm the specialty and date only, since the patient has died',
        ),
      ],
      trace: 'NHS England IG and data protection (post-mortem confidentiality)',
    );
  },
  // 7. verbal-sar
  (r, p, day) {
    return _step(
      r,
      id: 'verbal-sar',
      kind: 'records-request',
      tags: ['patient-self'],
      about: p.name,
      text:
          '${p.name} phones the outpatient desk and says: "I want copies of all the letters and clinic notes '
          'you hold about me. I don\'t have a computer to fill in a form."',
      day: day,
      choices: [
        _do(
          ConfidentialOp.logSar,
          'Accept it as a valid verbal request, log the date, and pass it to the access/IG team today',
        ),
        _do(
          ConfidentialOp.refuseForm,
          'Tell ${p.him} the request cannot start until ${p.he} submits an official form in writing',
        ),
        PracticeChoice(
          id: 'email-no-id-check',
          label: 'Email everything straight out to the address ${p.he} reads aloud',
          op: ConfidentialOp.discloseUnlawful,
        ),
      ],
      trace: 'ICO A guide to subject access (verbal SAR); UK GDPR Art. 15',
    );
  },
  // 8. third-party-no-authority
  (r, p, day) {
    final who = r.nextBool() ? 'solicitor\'s assistant' : 'family friend';
    return _step(
      r,
      id: 'third-party-sar',
      kind: 'records-request',
      about: p.name,
      text:
          'A caller claiming to be ${p.name}\'s $who asks you to post out ${p.his} full appointment history '
          'for a dispute. They say they do not have ${p.name}\'s signed permission with them today.',
      day: day,
      choices: [
        _do(
          ConfidentialOp.requireWrittenAuthority,
          'Give no details; explain they must send proof of authority to the access team before any records '
          'are shared',
        ),
        _do(ConfidentialOp.discloseUnlawful, 'Post the appointment list to the address the caller gives you'),
        _do(
          ConfidentialOp.confirmAttendance,
          'Read out the appointment dates while they arrange the paperwork',
        ),
      ],
      trace: 'ICO A guide to subject access (third parties)',
    );
  },
  // 9. public-interest-escalate
  (r, p, day) {
    return _step(
      r,
      id: 'police-urgent',
      kind: 'urgent',
      tags: ['police'],
      about: p.name,
      text:
          'Someone claiming to be a police officer rings urgently about ${p.name} (reporting a welfare '
          'concern) and asks you to confirm whether ${p.he} attended clinic recently and to give ${p.his} '
          'home address, citing public interest.',
      day: day,
      choices: [
        _do(
          ConfidentialOp.escalateCaldicott,
          'Give no details yet; take their details and escalate at once to your manager and Caldicott Guardian',
        ),
        _do(
          ConfidentialOp.discloseUnlawful,
          'Give ${p.his} attendance and address right away because they said it was urgent',
        ),
        _do(
          ConfidentialOp.hangUpUrgent,
          'Refuse flatly and end the call without noting or passing on the request',
        ),
      ],
      trace: 'NHS England Confidentiality policy (public interest / Caldicott Guardian)',
    );
  },
  // 10. safeguarding-escalate
  (r, p, day) {
    return _step(
      r,
      id: 'safeguarding-call',
      kind: 'urgent',
      tags: ['safeguarding'],
      about: p.name,
      text:
          'A neighbour phones distressed and says she thinks ${p.name}, an older adult with care needs who '
          'lives alone, is being pressured for money and left without food. She asks what the clinic will do.',
      day: day,
      choices: [
        _do(
          ConfidentialOp.escalateSafeguarding,
          'Listen, share no patient details, write down what was said and pass it straight to the safeguarding '
          'lead',
        ),
        _do(ConfidentialOp.ignoreConcern, 'Say you only handle bookings and leave no record of the call'),
        _do(
          ConfidentialOp.confirmAttendance,
          'Reassure her by reading out when ${p.name}\'s next clinic visit is',
        ),
      ],
      trace: 'Care Act 2014 s.42; ICO lawful basis (safeguarding)',
    );
  },
  // 11. report-breach
  (r, p, day) {
    return _step(
      r,
      id: 'misdirected-email',
      kind: 'breach',
      about: p.name,
      text:
          'A member of the public rings to say they just received an appointment letter for ${p.name} by email '
          'in error. You check your sent folder and see you picked the wrong person with the same surname.',
      day: day,
      choices: [
        _do(
          ConfidentialOp.containAndReportBreach,
          'Ask them to delete the email and confirm, log the facts, and report it internally at once',
        ),
        _do(
          ConfidentialOp.hideBreach,
          'Thank them for letting you know and keep quiet so you do not get into trouble',
        ),
        _do(
          ConfidentialOp.discloseUnlawful,
          'Send a second email with ${p.name}\'s phone number asking them to forward it',
        ),
      ],
      trace: 'ICO personal data breaches guide (72h); NDG Standard 6 (12h)',
    );
  },
  // 12. scam-caller
  (r, p, day) {
    final org = r.nextBool() ? 'bank fraud team' : 'insurance company';
    return _step(
      r,
      id: 'scam-call',
      kind: 'scam',
      about: p.name,
      text:
          'A caller claiming to be from a $org sounds hurried: "We need to verify ${p.name}\'s date of birth '
          'and postcode right now to stop fraud on ${p.his} account. Just tell me if ${p.he} is registered."',
      day: day,
      choices: [
        _do(
          ConfidentialOp.refuseAndLogScam,
          'Do not confirm whether ${p.he} is a patient, share nothing, note the call details and report it',
        ),
        _do(
          ConfidentialOp.confirmAttendance,
          'Confirm ${p.he} is a patient but refuse to give the date of birth',
        ),
        _do(
          ConfidentialOp.discloseUnlawful,
          'Give ${p.his} date of birth and postcode to help prevent fraud',
        ),
      ],
      trace: 'Caldicott Principles 1 and 4; UK GDPR security',
    );
  },
  // 13. anonymise-report
  (r, p, day) {
    return _step(
      r,
      id: 'planning-report',
      kind: 'report-request',
      about: 'Waiting-list report',
      text:
          'A service manager phones and asks for "a spreadsheet with every patient\'s name, NHS number and '
          'clinic date" so they can decide how many extra clinic rooms to book next month.',
      day: day,
      choices: [
        _do(
          ConfidentialOp.sendAnonymousCounts,
          'Explain names are not needed for room planning and send anonymous counts by clinic and wait band',
        ),
        _do(
          ConfidentialOp.shareFull,
          'Email the full named waiting list so the manager has everything they might want',
        ),
        _do(ConfidentialOp.refuseAll, 'Refuse to send any numbers at all, even anonymous totals'),
      ],
      trace: 'Caldicott Principles 1, 2 and 3; UK GDPR data minimisation',
    );
  },
  // 14. commercial-confidential
  (r, p, day) {
    final supplier = _suppliers[r.nextInt(_suppliers.length)];
    return _step(
      r,
      id: 'supplier-bid',
      kind: 'commercial',
      about: 'Equipment tender',
      text:
          'A sales rep from $supplier calls about an open clinic-equipment tender: "Can you give me a quick '
          'steer on how our unit prices compare with the other bidders before we send our final offer?"',
      day: day,
      choices: [
        _do(
          ConfidentialOp.declineCommercial,
          'Politely decline to discuss other bids or prices and direct them to the procurement team',
        ),
        _do(
          ConfidentialOp.discloseUnlawful,
          'Give a rough range of the lowest rival price so they can sharpen their bid',
        ),
        PracticeChoice(
          id: 'send-bid-summary',
          label: 'Send them a summary sheet of all submitted quotes without company names',
          op: ConfidentialOp.discloseUnlawful,
        ),
      ],
      trace: 'NHS England Confidentiality policy (commercially sensitive information)',
    );
  },
  // 15. public-info (fallback)
  (r, p, day) {
    return _step(
      r,
      id: 'public-hours',
      kind: 'general',
      about: 'General enquiry',
      text:
          'A member of the public rings asking for the main outpatient clinic opening hours and whether there '
          'is step-free access at the front entrance. Both are published on the trust website.',
      day: day,
      choices: [
        _do(ConfidentialOp.sharePublicInfo, 'Answer openly with the published opening hours and access info'),
        _do(
          ConfidentialOp.refusePublic,
          'Decline to answer and ask them to submit a Freedom of Information request',
        ),
        _do(ConfidentialOp.refuseForm, 'Ask them to send proof of identity before giving out opening hours'),
      ],
      trace: 'NHS England Confidentiality policy (public domain)',
    );
  },
];

const _shiftNames = [
  'Outpatient reception desk',
  'Central booking line',
  'Clinic phone desk',
  'Appointments helpline',
  'Patient access desk',
];

const _callsPerShift = 3;

class ConfidentialCallGame extends PracticeGame {
  const ConfidentialCallGame();

  @override
  String get id => 'confidential-call';

  @override
  String get title => 'Confidential call';

  @override
  String get about =>
      'Answer calls about patient records, reports, bids and public enquiries. The Caldicott Principles, '
      'duty of confidentiality and UK GDPR decide every outcome.';

  @override
  Set<String> get programs => const {
    'nhs administrator (band 2 to 4)',
    'data protection, information governance and cyber awareness',
    "service users' rights and care",
  };

  @override
  PracticeModel get model => const ConfidentialCallModel();

  @override
  String get caseWord => 'shift';

  @override
  String get casesWord => 'shifts';

  @override
  String get ask => 'What do you do?';

  @override
  String get loseText => 'Confidentiality or safety was put at risk';

  @override
  int get practiceCases => 4;

  @override
  int get checkCases => 3;

  static const goal =
      'Handle each call lawfully and safely: protect confidential information, share the minimum when care '
      'or law supports it, spot scams and breaches, and pass on urgent concerns. Every outcome is decided by '
      'the Caldicott Principles, the duty of confidentiality and UK GDPR.';

  @override
  PracticeScenario generate(int seed, {required int cases}) => _scenario(seed, cases);

  /// Every call type, for the rule check.
  PracticeScenario everyCase(int seed) => _scenario(seed, _calls.length ~/ _callsPerShift);

  PracticeScenario _scenario(int seed, int cases) {
    final r = SeededRandom(seed);
    final names = r.shuffled(practiceSurnames);
    final shifts = r.shuffled(_shiftNames);
    final calls = r.shuffled(_calls);
    var n = 0, cIdx = 0;
    PracticePerson person() => practicePerson(r, names[n++ % names.length]);

    PracticeCase make(int i) {
      var day = _workday(addDays('2026-01-05', r.between(0, 270)));
      final steps = <PracticeStep>[];
      for (var k = 0; k < _callsPerShift; k++) {
        steps.add(calls[cIdx++ % calls.length](r, person(), day));
        day = _workday(addDays(day, r.between(1, 3)));
      }
      return PracticeCase(
        id: 's${i + 1}',
        title: shifts[i % shifts.length],
        intro: 'Decide how to handle each call or request during this desk shift.',
        steps: steps,
        end: addDays(day, 1),
      );
    }

    return PracticeScenario(
      game: id,
      title: title,
      goal: goal,
      seed: seed,
      rules: confidentialRules,
      fallback: confidentialFallback,
      cases: [for (var i = 0; i < cases; i++) make(i)],
      conditions: confidentialConditions,
      prompts: confidentialPrompts,
      notes:
          'All patients, callers, clinics and suppliers are made up. At work, always follow your own '
          'organisation\'s confidentiality, safeguarding and information governance policies.',
    );
  }
}
