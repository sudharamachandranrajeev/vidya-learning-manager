/// RTT clock: the first practice game. Made-up patients come with dated
/// referral events; the learner starts, keeps running, stops, nullifies or
/// starts a new 18-week clock. The outcome is the days and weeks each
/// patient waited and whether the wait went over 18 weeks (126 days).
///
/// Every rule and event comes from the reviewed NHS RTT course, module 1
/// (Plans/content/nhs-rtt: module-1.json, sources-1-3.md, review-1-3.md),
/// whose source of truth is the October 2022 RTT rules suite on GOV.UK.
/// Each rule's `trace` names the ledger row (sources-1-3.md) and review
/// line (review-1-3.md) it was taken from; each step's `trace` names the
/// reviewed worked example it follows. Points the ledger does not cover
/// (paper referral dates, transfers, self-referrals, private care,
/// transplant lists, bilateral and planned lists) are left out.
library;

import 'package:brahma_core/brahma_core.dart';

import 'practice.dart';

// ---- sources ----

const rulesSuiteUrl =
    'https://www.gov.uk/government/publications/right-to-start-consultant-led-treatment-within-18-weeks/referral-to-treatment-consultant-led-waiting-times-rules-suite-october-2022';
const rttGuidanceUrl =
    'https://www.england.nhs.uk/statistics/wp-content/uploads/sites/2/2025/10/Recording-and-reporting-RTT-waiting-times-guidance-v5.2-Feb25.pdf';
const accessPolicyUrl = 'https://www.england.nhs.uk/long-read/national-elective-access-policy/';

const _rulesSuite = PracticeRef(
  'Referral to treatment consultant-led waiting times: rules suite (October 2022)',
  rulesSuiteUrl,
);

const _guidanceTitle =
    'Recording and reporting referral to treatment (RTT) waiting times for consultant-led elective care '
    '(version 5.2)';

const _guidance321 = PracticeRef('$_guidanceTitle, section 3.2.1', rttGuidanceUrl);
const _guidance322 = PracticeRef('$_guidanceTitle, section 3.2.2', rttGuidanceUrl);
const _guidance345 = PracticeRef('$_guidanceTitle, section 3.4.5', rttGuidanceUrl);
const _guidance4323 = PracticeRef('$_guidanceTitle, section 4.3.2.3', rttGuidanceUrl);
const _guidance4413 = PracticeRef('$_guidanceTitle, section 4.4.1.3', rttGuidanceUrl);

const _policy = PracticeRef('National elective access policy', accessPolicyUrl);

// ---- the clock ----

/// The ops a choice or rule can name.
const opStart = 'start',
    opKeep = 'keep',
    opStopTreatment = 'stop-treatment',
    opStopOther = 'stop-other',
    opNullify = 'nullify',
    opResume = 'resume',
    opNone = 'none';

/// 18 weeks: a wait of more than this many days is over 18 weeks.
const rttLimitDays = 126;

/// A case's clocks, oldest first: each `{start, end, how}`, where `how` is
/// `running`, `treatment` (stopped for first definitive treatment),
/// `other` (a non-treatment stop) or `nullified`.
class RttClockModel extends PracticeModel {
  const RttClockModel();

  static List<Map<String, Object?>> _clocks(PracticeState s) => [
    for (final c in s['clocks'] is List ? s['clocks'] as List : const [])
      if (c is Map) Map<String, Object?>.from(c),
  ];

  @override
  PracticeState initial() => const {'clocks': <Object>[]};

  @override
  String status(PracticeState s) => switch (_clocks(s).lastOrNull?['how']) {
    null => 'none',
    'running' => 'running',
    'nullified' => 'nullified',
    _ => 'stopped',
  };

  @override
  PracticeState apply(PracticeState s, String op, String date) {
    final clocks = _clocks(s);
    final last = clocks.lastOrNull;
    final running = last?['how'] == 'running';
    switch (op) {
      case opStart:
        if (running) {
          last!['start'] = date;
        } else {
          clocks.add({'start': date, 'end': null, 'how': 'running'});
        }
      case opStopTreatment || opStopOther || opNullify:
        if (running) {
          last!['end'] = date;
          last['how'] = switch (op) {
            opStopTreatment => 'treatment',
            opStopOther => 'other',
            _ => 'nullified',
          };
        }
      case opResume:
        if (last != null && !running) {
          last['end'] = null;
          last['how'] = 'running';
        }
    }
    return {'clocks': clocks};
  }

  static int days(String start, String end) => daysBetween(end, start);

  static String weeksText(int days) {
    final w = days ~/ 7;
    return '$days ${days == 1 ? 'day' : 'days'} ($w ${w == 1 ? 'week' : 'weeks'})';
  }

  @override
  PracticeOutcome outcome(PracticeState s, PracticeCase c) {
    final clocks = _clocks(s);
    if (clocks.isEmpty) return const PracticeOutcome(key: 'none', text: 'No RTT clock.');
    var breach = false;
    final lines = <String>[];
    for (final (i, k) in clocks.indexed) {
      final start = '${k['start']}', how = '${k['how']}';
      final end = k['end'] is String ? k['end'] as String : c.end;
      final name = clocks.length == 1 ? 'Clock' : 'Clock ${i + 1}';
      if (how == 'nullified') {
        lines.add('$name: started ${niceDate(start)}, nullified ${niceDate(end)}. Not reported.');
        continue;
      }
      final d = days(start, end);
      final over = d > rttLimitDays;
      breach = breach || over;
      final verdict = over ? 'Over 18 weeks: a breach.' : 'Within 18 weeks.';
      lines.add(switch (how) {
        'running' =>
          '$name: started ${niceDate(start)}, still running on ${niceDate(end)}: ${weeksText(d)} so far. $verdict',
        'treatment' =>
          '$name: ${niceDate(start)} to ${niceDate(end)}, treatment started: ${weeksText(d)}. $verdict',
        _ =>
          '$name: ${niceDate(start)} to ${niceDate(end)}, stopped without treatment: ${weeksText(d)}. $verdict',
      });
    }
    return PracticeOutcome(
      key: [for (final k in clocks) '${k['start']}>${k['end'] ?? 'open'}:${k['how']}'].join(' '),
      text: lines.join('\n'),
      flags: {if (breach) 'breach'},
    );
  }

  @override
  Set<String> compare(PracticeOutcome rules, PracticeOutcome yours) => {
    if (rules.flags.contains('breach') && !yours.flags.contains('breach')) 'hidden-breach',
    if (yours.flags.contains('breach') && !rules.flags.contains('breach')) 'false-breach',
  };

  @override
  String change(PracticeState before, PracticeState after) {
    final a = _clocks(before), b = _clocks(after);
    final last = b.lastOrNull;
    if (b.length > a.length) return 'Clock started on ${niceDate('${last!['start']}')}.';
    if (last != null) {
      final was = a.last;
      if (was['start'] != last['start']) return 'Clock start moved to ${niceDate('${last['start']}')}.';
      if (was['how'] != last['how']) {
        return switch (last['how']) {
          'running' => 'Old clock reopened: it counts from ${niceDate('${last['start']}')}.',
          'treatment' => 'Clock stopped on ${niceDate('${last['end']}')}: treatment started.',
          'other' => 'Clock stopped on ${niceDate('${last['end']}')}: no treatment.',
          _ => 'Clock nullified on ${niceDate('${last['end']}')}: not reported.',
        };
      }
    }
    return switch (status(after)) {
      'none' => 'No clock.',
      'running' => 'Clock keeps running.',
      'nullified' => 'Clock stays nullified.',
      _ => 'Clock stays stopped.',
    };
  }
}

// ---- the rules, in the order they are tried ----

/// The deciding rules. Exceptions come before the rule they are an
/// exception to.
const rttRules = <PracticeRule>[
  PracticeRule(
    id: 'direct-access',
    label: 'Rule 1',
    title: 'A direct access test does not start a clock',
    when: PracticeWhen(kinds: ['referral'], tags: ['direct-access'], states: ['none']),
    op: opNone,
    feedback:
        'A direct access test is not a referral to a consultant-led service, so no clock starts. '
        'Only a "straight-to-test" arrangement would start one.',
    refs: [_rulesSuite],
    trace: 'sources-1-3.md line 17; review-1-3.md lines 42 and 92 (Leah: direct access echo, no clock)',
  ),
  PracticeRule(
    id: 'interface',
    label: 'Rule 1b',
    title: 'Through an interface service, the clock starts when it got the GP referral',
    when: PracticeWhen(kinds: ['referral'], tags: ['interface'], states: ['none']),
    op: opStart,
    date: 'interface',
    feedback:
        'The clock starts on the day the interface service received the GP referral, '
        'not the day the hospital received the onward referral.',
    refs: [_rulesSuite, _guidance322],
    trace: 'sources-1-3.md line 23; review-1-3.md lines 45 and 88 (Mrs Bello)',
  ),
  PracticeRule(
    id: 'rule-1',
    label: 'Rule 1a',
    title: 'A referral to a consultant-led service starts the clock',
    when: PracticeWhen(kinds: ['referral'], states: ['none']),
    op: opStart,
    date: 'event',
    feedback:
        'A referral to a consultant-led service starts the clock. For an e-RS referral, '
        'it starts on the day the patient converts their UBRN.',
    refs: [_rulesSuite, _guidance321],
    trace: 'sources-1-3.md lines 13 and 21; review-1-3.md line 87 (Mr Wilk)',
  ),
  PracticeRule(
    id: 'notice-not-dna',
    label: 'Rules 5e and 5f',
    title: 'Any notice means it is not a DNA',
    when: PracticeWhen(kinds: ['missed'], tags: ['notice']),
    op: opKeep,
    feedback:
        'A patient who gives notice, however short, has cancelled. It is not a DNA, '
        'so the clock is not stopped or nullified. It keeps running.',
    refs: [_rulesSuite],
    trace: 'sources-1-3.md line 50; review-1-3.md lines 62 and 107 (voicemail = cancellation)',
  ),
  PracticeRule(
    id: 'rule-5e',
    label: 'Rule 5e',
    title: 'A DNA at the first appointment nullifies the clock',
    when: PracticeWhen(kinds: ['missed'], tags: ['first'], states: ['running']),
    op: opNullify,
    date: 'event',
    feedback:
        'The patient did not attend their first appointment and gave no notice. The clock is stopped '
        'and nullified: this wait is removed from the RTT figures.',
    refs: [_rulesSuite],
    trace: 'sources-1-3.md lines 50 and 51; review-1-3.md lines 63, 106 and 107',
  ),
  PracticeRule(
    id: 'rule-5f',
    label: 'Rule 5f',
    title: 'A later DNA stops the clock only on discharge',
    when: PracticeWhen(kinds: ['missed'], tags: ['later', 'discharged'], states: ['running']),
    op: opStopOther,
    date: 'event',
    feedback:
        'A later DNA stops the clock only when the patient is discharged to their GP under a published '
        'local DNA policy that meets the four conditions. The clock is stopped and reported, not nullified. '
        'A "two strikes and out" policy without those conditions is not acceptable.',
    refs: [_rulesSuite, _guidance4413],
    trace: 'sources-1-3.md line 54; review-1-3.md lines 52, 64, 65 and 107 (follow-up discharged = stop)',
  ),
  PracticeRule(
    id: 'rule-3e',
    label: 'Rule 3e',
    title: 'After a nullified first-appointment DNA, a new clock starts when the patient rebooks',
    when: PracticeWhen(kinds: ['rebook'], states: ['nullified']),
    op: opStart,
    date: 'event',
    feedback:
        'A new clock starts. The rules suite dates it from when the new appointment date is agreed with '
        'the patient; the guidance says the day the patient contacts the trust to rebook. Here both are '
        'the same day. It is never the date of the new appointment itself. Follow your local access policy.',
    refs: [_rulesSuite, _guidance345],
    trace: 'sources-1-3.md lines 52 and 53; review-1-3.md lines 66 to 71',
  ),
  PracticeRule(
    id: 'diagnostic-admission',
    label: 'Rule 4',
    title: 'An admission for a test only does not stop the clock',
    when: PracticeWhen(kinds: ['admission'], tags: ['diagnostic-only']),
    op: opKeep,
    feedback:
        'An admission for a diagnostic test or procedure only is not treatment. The clock keeps running.',
    refs: [_rulesSuite, _guidance4323],
    trace: 'sources-1-3.md line 32; review-1-3.md line 95 (Ms Ali)',
  ),
  PracticeRule(
    id: 'cancelled-admission',
    label: 'Rule 4',
    title: 'An operation cancelled after admission does not stop the clock',
    when: PracticeWhen(kinds: ['admission'], tags: ['not-carried-out']),
    op: opKeep,
    feedback:
        'The intended operation was not carried out, so the clock keeps running. It stops on the day '
        'the patient is admitted again and treated.',
    refs: [_rulesSuite, _guidance4323],
    trace: 'sources-1-3.md line 33; review-1-3.md line 93 (Mrs Nwosu)',
  ),
  PracticeRule(
    id: 'admission-date',
    label: 'Rule 4a',
    title: 'For an admission, the clock stops on the admission date',
    when: PracticeWhen(kinds: ['admission'], states: ['running']),
    op: opStopTreatment,
    date: 'event',
    feedback:
        'First definitive treatment stops the clock. For an inpatient or day case, the stop is recorded '
        'as the admission date, even when the operation is the next day.',
    refs: [_rulesSuite, _guidance4323],
    trace: 'sources-1-3.md lines 28 and 31; review-1-3.md line 94 (Mr Grant)',
  ),
  PracticeRule(
    id: 'interim-treatment',
    label: 'Rule 4a',
    title: 'Interim treatment does not stop the clock',
    when: PracticeWhen(kinds: ['treatment'], tags: ['interim']),
    op: opKeep,
    feedback:
        'Treatment given while the patient waits for the treatment they will definitely need is interim, '
        'not first definitive treatment. The clock keeps running.',
    refs: [_rulesSuite, _policy],
    trace: 'sources-1-3.md line 34; review-1-3.md line 98 (Mr Osei)',
  ),
  PracticeRule(
    id: 'rule-4a',
    label: 'Rule 4a',
    title: 'First definitive treatment stops the clock',
    when: PracticeWhen(kinds: ['treatment', 'admission'], states: ['running']),
    op: opStopTreatment,
    date: 'treatment',
    feedback:
        'The clock stops when first definitive treatment starts. For therapy at the hospital, that is '
        'the day the therapy starts, not the day it was decided.',
    refs: [_rulesSuite, _policy],
    trace: 'sources-1-3.md lines 28 and 34; review-1-3.md lines 49 and 96 (Mr Evans)',
  ),
  PracticeRule(
    id: 'monitoring-test-due',
    label: 'Rule 5b',
    title: 'No active monitoring when a test is due in a couple of days',
    when: PracticeWhen(kinds: ['clinic-decision'], tags: ['active-monitoring', 'test-due']),
    op: opKeep,
    feedback:
        'Stopping a clock for active monitoring when a test is needed in a couple of days would not make '
        'sense to the patient. The clock keeps running.',
    refs: [_rulesSuite],
    trace: 'sources-1-3.md line 47; review-1-3.md line 59',
  ),
  PracticeRule(
    id: 'rule-5b',
    label: 'Rule 5b',
    title: 'Active monitoring stops the clock',
    when: PracticeWhen(kinds: ['clinic-decision'], tags: ['active-monitoring'], states: ['running']),
    op: opStopOther,
    date: 'event',
    feedback:
        'A clinical decision to start active monitoring, told to the patient, stops the clock. '
        'It is a non-treatment stop.',
    refs: [_rulesSuite],
    trace: 'review-1-3.md lines 52, 54 and 100 (Mr Lewis: active monitoring stop); sources-1-3.md line 68',
  ),
  PracticeRule(
    id: 'rule-3d',
    label: 'Rule 3d',
    title: 'A decision to treat after active monitoring starts a new clock',
    when: PracticeWhen(kinds: ['review'], tags: ['treat'], states: ['stopped']),
    op: opStart,
    date: 'event',
    feedback:
        'A decision to treat after active monitoring starts a new clock on the day it is made and told '
        'to the patient. The old clock is not reopened: there is no pause. The patient is booked '
        '"as if the patient is on the waiting list at the point that they previously left".',
    refs: [_rulesSuite],
    trace: 'sources-1-3.md line 40; review-1-3.md lines 47, 58 and 102',
  ),
  PracticeRule(
    id: 'delay-not-decline',
    label: 'Rule 5c',
    title: 'Wanting to delay is not declining',
    when: PracticeWhen(kinds: ['patient-choice'], tags: ['delay']),
    op: opKeep,
    feedback:
        'Rule 5c covers a patient who declines treatment. It "does not include situations where a patient '
        'wants to delay the treatment". With no clinical decision about active monitoring, the clock keeps running.',
    refs: [_rulesSuite],
    trace: 'sources-1-3.md line 37; review-1-3.md line 52',
  ),
  PracticeRule(
    id: 'rule-5c',
    label: 'Rule 5c',
    title: 'Declining treatment stops the clock',
    when: PracticeWhen(kinds: ['patient-choice'], states: ['running']),
    op: opStopOther,
    date: 'event',
    feedback: 'The patient declined treatment after it was offered. The clock stops that day: a non-treatment stop.',
    refs: [_rulesSuite],
    trace: 'sources-1-3.md line 37; review-1-3.md line 52',
  ),
  PracticeRule(
    id: 'rule-5d',
    label: 'Rule 5d',
    title: 'A decision not to treat stops the clock',
    when: PracticeWhen(kinds: ['clinic-decision'], tags: ['not-treat'], states: ['running']),
    op: opStopOther,
    date: 'event',
    feedback:
        'A clinical decision not to treat stops the clock. When the decision is made in the office, '
        'the clock stops on the day it is sent to the patient in writing.',
    refs: [_rulesSuite, _policy],
    trace: 'sources-1-3.md line 38; review-1-3.md lines 52 and 60',
  ),
];

/// What decides a step no rule covers: the clock stays as it is.
const rttNoPause = PracticeRule(
  id: 'no-pause',
  label: 'No pause',
  title: 'There is no pause',
  when: PracticeWhen(),
  op: opKeep,
  feedback:
      'Nothing at this step starts, stops or nullifies a clock. Since 1 October 2015 there is no way to '
      'pause or suspend an RTT clock, so it stays as it was.',
  refs: [_rulesSuite],
  trace: 'sources-1-3.md lines 58 and 113; review-1-3.md line 53',
);

const rttConditions = <PracticeCondition>[
  PracticeCondition(
    result: 'lose',
    test: 'any-flag',
    flag: 'hidden-breach',
    text: 'A breach is hidden. Your record shows 18 weeks or less for a patient who waited longer.',
  ),
  PracticeCondition(result: 'win', test: 'all-match', text: 'Every record matches the rules.'),
  PracticeCondition(result: 'partial', test: 'always', text: 'Some records differ from the rules.'),
];

const rttPrompts = [
  'Which choice mattered most in this run, and why?',
  'Which rule surprised you? How will you spot it at work?',
  'Where did your record and the rules differ? What would that do to the patient\'s reported wait?',
];

// ---- the cases ----

/// A made-up patient: name and pronouns.
class _Person {
  const _Person(this.name, this.he, this.him, this.his);
  final String name, he, him, his;
  String get heCap => '${he[0].toUpperCase()}${he.substring(1)}';
  String get hisCap => '${his[0].toUpperCase()}${his.substring(1)}';
}

const _surnames = [
  'Abbott',
  'Brennan',
  'Cole',
  'Dhillon',
  'Edwards',
  'Fraser',
  'Gordon',
  'Hussain',
  'Ibrahim',
  'Jenkins',
  'Kowalski',
  'Lynch',
  'Mahmood',
  'Nolan',
  'Okafor',
  'Pearce',
  'Quinn',
  'Rossi',
  'Sandhu',
  'Turner',
  'Usman',
  'Vance',
  'Walsh',
  'Yates',
];

_Person _person(SeededRandom r, String surname) {
  final woman = r.nextBool();
  final title = woman ? ['Mrs', 'Ms', 'Miss'][r.nextInt(3)] : 'Mr';
  return woman
      ? _Person('$title $surname', 'she', 'her', 'her')
      : _Person('$title $surname', 'he', 'him', 'his');
}

String _d(String iso) => niceDate(iso);

PracticeChoice _keep() => const PracticeChoice(id: 'keep', label: 'Keep the clock running', op: opKeep);

PracticeChoice _stopT(String date, {String key = 'event', String id = 'stop-treatment', String? note}) =>
    PracticeChoice(
      id: id,
      label: 'Stop the clock: treatment started (${_d(date)}${note == null ? '' : ', $note'})',
      op: opStopTreatment,
      date: key,
    );

PracticeChoice _stopO(String date, {String why = 'no treatment'}) => PracticeChoice(
  id: 'stop-other',
  label: 'Stop the clock: $why (${_d(date)})',
  op: opStopOther,
  date: 'event',
);

PracticeChoice _nullify(String date) =>
    PracticeChoice(id: 'nullify', label: 'Nullify the clock (${_d(date)})', op: opNullify, date: 'event');

PracticeChoice _start(
  String date, {
  String key = 'event',
  String id = 'start',
  bool fresh = false,
  String? note,
}) => PracticeChoice(
  id: id,
  label: '${fresh ? 'Start a new clock' : 'Start the clock'} on ${_d(date)}${note == null ? '' : ' ($note)'}',
  op: opStart,
  date: key,
);

const _noClock = PracticeChoice(id: 'none', label: 'No RTT clock', op: opNone);

PracticeStep _step(
  SeededRandom r,
  String id,
  String kind,
  String text,
  Map<String, String> dates,
  List<PracticeChoice> choices, {
  List<String> tags = const [],
  String trace = '',
}) => PracticeStep(
  id: id,
  kind: kind,
  tags: tags,
  text: text,
  dates: dates,
  choices: r.shuffled(choices),
  trace: trace,
);

/// The e-RS referral that opens most cases.
PracticeStep _eRs(SeededRandom r, _Person p, String d0, String service) => _step(
  r,
  'referral',
  'referral',
  '${p.name}\'s GP refers ${p.him} to $service through the NHS e-Referral Service (e-RS). '
      '${p.heCap} converts ${p.his} UBRN on ${_d(d0)}.',
  {'event': d0},
  [_start(d0), _noClock],
  trace: 'review-1-3.md line 87 (Mr Wilk); sources-1-3.md line 21',
);

/// An admission for treatment, with the operation [gap] days later.
PracticeStep _admitted(
  SeededRandom r,
  _Person p,
  String d,
  String what, {
  int gap = 1,
  String id = 'admitted',
}) {
  final op = addDays(d, gap);
  return _step(
    r,
    id,
    'admission',
    gap == 0
        ? '${p.name} is admitted on ${_d(d)} and has the $what that day.'
        : '${p.name} is admitted on ${_d(d)}. The $what takes place on ${_d(op)}.',
    {'event': d, 'treatment': op},
    [
      _stopT(d, note: gap == 0 ? null : 'admission'),
      if (gap > 0) _stopT(op, key: 'treatment', id: 'stop-treatment-later', note: 'operation'),
      _keep(),
    ],
    trace: 'review-1-3.md line 94 (Mr Grant)',
  );
}

/// A first appointment where nothing changes the clock.
PracticeStep _seen(SeededRandom r, _Person p, String d, String what) => _step(
  r,
  'seen',
  'attended',
  '${p.name} comes to ${p.his} first appointment on ${_d(d)}. $what',
  {'event': d},
  [_keep(), _stopT(d), _stopO(d)],
  trace: 'sources-1-3.md line 58 (no pause)',
);

typedef _Template = PracticeCase Function(SeededRandom r, _Person p, String base, int branch, String id);

/// Each case template with how many branches it has.
final List<(String, int, _Template)> _templates = [
  (
    'admitted',
    1,
    (r, p, d0, _, id) {
      final seen = addDays(d0, r.between(14, 42));
      final adm = addDays(seen, r.between(40, 120));
      return PracticeCase(
        id: id,
        title: p.name,
        intro: '${p.name} has a painful knee.',
        steps: [
          _eRs(r, p, d0, 'orthopaedics'),
          _seen(r, p, seen, 'The consultant adds ${p.him} to the waiting list for a knee operation.'),
          _admitted(r, p, adm, 'knee operation'),
        ],
        end: addDays(adm, 14),
      );
    },
  ),
  (
    'test-only',
    1,
    (r, p, d0, _, id) {
      final test = addDays(d0, r.between(21, 60));
      final adm = addDays(test, r.between(30, 100));
      return PracticeCase(
        id: id,
        title: p.name,
        intro: '${p.name} has stomach pain.',
        steps: [
          _eRs(r, p, d0, 'gastroenterology'),
          _step(
            r,
            'test',
            'admission',
            '${p.name} is admitted on ${_d(test)} for a colonoscopy (a test) only.',
            {'event': test},
            [_stopT(test), _keep()],
            tags: ['diagnostic-only'],
            trace: 'review-1-3.md line 95 (Ms Ali)',
          ),
          _admitted(r, p, adm, 'operation', gap: r.between(0, 1)),
        ],
        end: addDays(adm, 14),
      );
    },
  ),
  (
    'cancelled',
    1,
    (r, p, d0, _, id) {
      final adm = addDays(d0, r.between(50, 120));
      final again = addDays(adm, r.between(7, 35));
      return PracticeCase(
        id: id,
        title: p.name,
        intro: '${p.name} needs a hernia repair.',
        steps: [
          _eRs(r, p, d0, 'general surgery'),
          _step(
            r,
            'cancelled',
            'admission',
            '${p.name} is admitted on ${_d(adm)} for a hernia repair. The operation is cancelled because of an '
                'emergency case, and ${p.he} goes home.',
            {'event': adm},
            [_stopT(adm), _stopO(adm), _keep()],
            tags: ['not-carried-out'],
            trace: 'review-1-3.md line 93 (Mrs Nwosu)',
          ),
          _admitted(r, p, again, 'hernia repair', gap: 0, id: 'admitted-again'),
        ],
        end: addDays(again, 14),
      );
    },
  ),
  (
    'interface',
    1,
    (r, p, dI, _, id) {
      final d0 = addDays(dI, r.between(8, 25));
      final seen = addDays(d0, r.between(20, 50));
      final physio = addDays(seen, r.between(14, 70));
      return PracticeCase(
        id: id,
        title: p.name,
        intro: '${p.name} has back pain.',
        steps: [
          _step(
            r,
            'referral',
            'referral',
            '${p.name}\'s GP refers ${p.him} to the community musculoskeletal (MSK) interface service, which '
                'receives the referral on ${_d(dI)}. The service refers ${p.him} on to orthopaedics, which '
                'receives the referral on ${_d(d0)}.',
            {'event': d0, 'interface': dI},
            [
              _start(dI, key: 'interface', id: 'start-interface', note: 'interface service'),
              _start(d0, note: 'hospital'),
              _noClock,
            ],
            tags: ['interface'],
            trace: 'review-1-3.md line 88 (Mrs Bello); sources-1-3.md line 23',
          ),
          _seen(
            r,
            p,
            seen,
            'The consultant decides physiotherapy at the hospital is ${p.his} first definitive treatment.',
          ),
          _step(
            r,
            'physio',
            'treatment',
            '${p.hisCap} physiotherapy at the hospital starts on ${_d(physio)}.',
            {'event': physio, 'decided': seen},
            [
              _stopT(physio),
              _stopT(seen, key: 'decided', id: 'stop-treatment-decided', note: 'the day it was decided'),
              _keep(),
            ],
            trace: 'review-1-3.md line 96 (Mr Evans)',
          ),
        ],
        end: addDays(physio, 14),
      );
    },
  ),
  (
    'interim',
    1,
    (r, p, d0, _, id) {
      final seen = addDays(d0, r.between(14, 42));
      final physio = addDays(seen, r.between(10, 30));
      final adm = addDays(physio, r.between(30, 110));
      return PracticeCase(
        id: id,
        title: p.name,
        intro: '${p.name} has a painful hip.',
        steps: [
          _eRs(r, p, d0, 'orthopaedics'),
          _seen(
            r,
            p,
            seen,
            'The consultant adds ${p.him} to the list for a hip operation, which ${p.he} will definitely need.',
          ),
          _step(
            r,
            'physio',
            'treatment',
            'While ${p.he} waits for the operation, physiotherapy at the hospital starts on ${_d(physio)} to help '
                'in the meantime.',
            {'event': physio},
            [_stopT(physio), _keep()],
            tags: ['interim'],
            trace: 'review-1-3.md line 98 (Mr Osei)',
          ),
          _admitted(r, p, adm, 'hip operation'),
        ],
        end: addDays(adm, 14),
      );
    },
  ),
  (
    'direct-access',
    1,
    (r, p, dX, _, id) {
      final d0 = addDays(dX, r.between(20, 45));
      final decided = addDays(d0, r.between(30, 110));
      return PracticeCase(
        id: id,
        title: p.name,
        intro: '${p.name} gets short of breath.',
        steps: [
          _step(
            r,
            'scan',
            'referral',
            '${p.name}\'s GP asks the hospital for an echocardiogram (a heart scan) only. Care stays with the GP. '
                'The hospital receives the request on ${_d(dX)}.',
            {'event': dX},
            [_start(dX), _noClock],
            tags: ['direct-access'],
            trace: 'review-1-3.md line 92 (Leah: direct access echo)',
          ),
          _step(
            r,
            'referral',
            'referral',
            'After the result, the GP refers ${p.name} to a cardiology consultant through e-RS. '
                '${p.heCap} converts ${p.his} UBRN on ${_d(d0)}.',
            {'event': d0, 'scan': dX},
            [_start(d0), _start(dX, key: 'scan', id: 'start-scan', note: 'the scan request'), _noClock],
            trace: 'review-1-3.md line 87 (Mr Wilk); sources-1-3.md line 21',
          ),
          _step(
            r,
            'decision',
            'clinic-decision',
            'On ${_d(decided)}, the consultant reviews ${p.his} results in the office, decides no treatment is '
                'needed, and writes to ${p.him} that day.',
            {'event': decided},
            [
              _stopO(decided),
              _stopT(decided),
              const PracticeChoice(
                id: 'keep',
                label: 'Keep the clock running until the patient is seen',
                op: opKeep,
              ),
            ],
            tags: ['not-treat'],
            trace: 'sources-1-3.md line 38',
          ),
        ],
        end: addDays(decided, 14),
      );
    },
  ),
  (
    'first-dna',
    2,
    (r, p, d0, branch, id) {
      final missed = addDays(d0, r.between(14, 40));
      if (branch == 1) {
        final adm = addDays(missed, r.between(40, 120));
        return PracticeCase(
          id: id,
          title: p.name,
          intro: '${p.name} has hearing loss.',
          steps: [
            _eRs(r, p, d0, 'ENT'),
            _step(
              r,
              'missed',
              'missed',
              'At 8am on ${_d(missed)}, ${p.name} rings to say ${p.he} cannot come to ${p.his} first ENT appointment '
                  'at 9am. A new date is booked.',
              {'event': missed},
              [_nullify(missed), _stopO(missed), _keep()],
              tags: ['first', 'notice'],
              trace: 'review-1-3.md line 106 (Ms Webb); sources-1-3.md line 50',
            ),
            _admitted(r, p, adm, 'ear operation'),
          ],
          end: addDays(adm, 14),
        );
      }
      final rebook = addDays(missed, r.between(5, 30));
      final appt = addDays(rebook, r.between(14, 40));
      final adm = addDays(appt, r.between(30, 110));
      return PracticeCase(
        id: id,
        title: p.name,
        intro: '${p.name} has hearing loss.',
        steps: [
          _eRs(r, p, d0, 'ENT'),
          _step(
            r,
            'missed',
            'missed',
            '${p.name} does not come to ${p.his} first ENT appointment on ${_d(missed)} and gave no notice. '
                'The appointment letter was clear.',
            {'event': missed},
            [_nullify(missed), _stopO(missed), _keep()],
            tags: ['first'],
            trace: 'review-1-3.md line 106 (Mr Brooks); sources-1-3.md lines 50 and 51',
          ),
          _step(
            r,
            'rebook',
            'rebook',
            'On ${_d(rebook)}, ${p.name} phones to rebook. A new appointment on ${_d(appt)} is agreed on the call.',
            {'event': rebook, 'appointment': appt},
            [
              _start(rebook, fresh: true),
              _start(
                appt,
                key: 'appointment',
                id: 'start-appointment',
                fresh: true,
                note: 'the new appointment',
              ),
              const PracticeChoice(id: 'resume', label: 'Reopen the old clock', op: opResume),
              const PracticeChoice(id: 'keep', label: 'Leave it: no clock', op: opKeep),
            ],
            trace: 'sources-1-3.md lines 52 and 53; review-1-3.md lines 66 to 71',
          ),
          _admitted(r, p, adm, 'ear operation'),
        ],
        end: addDays(adm, 14),
      );
    },
  ),
  (
    'later-dna',
    2,
    (r, p, d0, branch, id) {
      final seen = addDays(d0, r.between(14, 40));
      final missed = addDays(seen, r.between(28, 70));
      final discharged = branch == 0;
      final adm = addDays(missed, r.between(30, 100));
      return PracticeCase(
        id: id,
        title: p.name,
        intro: '${p.name} has a lump that needs checking.',
        steps: [
          _eRs(r, p, d0, 'general surgery'),
          _seen(r, p, seen, 'The consultant asks to see ${p.him} again after some tests.'),
          _step(
            r,
            'missed',
            'missed',
            discharged
                ? '${p.name} misses ${p.his} follow-up appointment on ${_d(missed)} without notice. The letter was '
                      'clear. At the end of clinic, the consultant reviews ${p.his} notes and discharges ${p.him} to '
                      '${p.his} GP under the trust\'s published DNA policy. ${p.heCap} is an adult, and discharge is '
                      'not against ${p.his} clinical interests. The letters go out that day.'
                : '${p.name} misses ${p.his} follow-up appointment on ${_d(missed)} without notice. The consultant '
                      'reviews ${p.his} notes and asks for a new appointment to be booked.',
            {'event': missed},
            [_stopO(missed), _nullify(missed), _keep()],
            tags: discharged ? ['later', 'discharged'] : ['later'],
            trace: 'review-1-3.md lines 64, 106 (Mr Ford) and 107 (Tom)',
          ),
          if (!discharged) _admitted(r, p, adm, 'operation'),
        ],
        end: addDays(discharged ? missed : adm, 14),
      );
    },
  ),
  (
    'monitoring',
    2,
    (r, p, d0, branch, id) {
      final clinic = addDays(d0, r.between(20, 50));
      if (branch == 1) {
        final adm = addDays(clinic, r.between(30, 110));
        return PracticeCase(
          id: id,
          title: p.name,
          intro: '${p.name} has a swelling in an artery.',
          steps: [
            _eRs(r, p, d0, 'vascular surgery'),
            _step(
              r,
              'clinic',
              'clinic-decision',
              'At clinic on ${_d(clinic)}, the doctor suggests recording active monitoring. But a scan ${p.he} '
                  'needs is already booked for two days\' time.',
              {'event': clinic},
              [_stopO(clinic, why: 'active monitoring'), _keep()],
              tags: ['active-monitoring', 'test-due'],
              trace: 'sources-1-3.md line 47',
            ),
            _admitted(r, p, adm, 'operation'),
          ],
          end: addDays(adm, 14),
        );
      }
      final review = addDays(clinic, r.between(90, 200));
      final adm = addDays(review, r.between(30, 110));
      return PracticeCase(
        id: id,
        title: p.name,
        intro: '${p.name} has a small aneurysm (a swelling in an artery).',
        steps: [
          _eRs(r, p, d0, 'vascular surgery'),
          _step(
            r,
            'clinic',
            'clinic-decision',
            'At clinic on ${_d(clinic)}, the consultant decides to monitor the aneurysm with regular scans and no '
                'treatment for now. ${p.heCap} agrees.',
            {'event': clinic},
            [_stopO(clinic, why: 'active monitoring'), _stopT(clinic), _keep()],
            tags: ['active-monitoring'],
            trace: 'review-1-3.md line 100 (Mr Lewis)',
          ),
          _step(
            r,
            'review',
            'review',
            'At a review on ${_d(review)}, the scan shows the aneurysm has grown. The consultant decides to operate '
                'and tells ${p.him} that day.',
            {'event': review},
            [
              _start(review, fresh: true),
              PracticeChoice(id: 'resume', label: 'Reopen the old clock (from ${_d(d0)})', op: opResume),
              const PracticeChoice(id: 'keep', label: 'Leave the clock stopped', op: opKeep),
            ],
            tags: ['treat'],
            trace: 'review-1-3.md lines 47, 58 and 102 (new clock on going ahead; keeps place)',
          ),
          _admitted(r, p, adm, 'aneurysm repair'),
        ],
        end: addDays(adm, 14),
      );
    },
  ),
  (
    'patient-choice',
    2,
    (r, p, d0, branch, id) {
      final clinic = addDays(d0, r.between(20, 60));
      final delay = branch == 0;
      final adm = addDays(clinic, r.between(60, 120));
      return PracticeCase(
        id: id,
        title: p.name,
        intro: '${p.name} needs a hernia repair.',
        steps: [
          _eRs(r, p, d0, 'general surgery'),
          _step(
            r,
            'choice',
            'patient-choice',
            delay
                ? 'At clinic on ${_d(clinic)}, ${p.name} is offered a hernia repair. ${p.heCap} wants to wait until after '
                      'a family wedding in two months. No decision about active monitoring is made.'
                : 'At clinic on ${_d(clinic)}, ${p.name} is offered a hernia repair. After talking it through, '
                      '${p.he} declines treatment.',
            {'event': clinic},
            [_stopO(clinic, why: 'patient declines'), _stopT(clinic), _keep()],
            tags: delay ? ['delay'] : ['declines'],
            trace: 'sources-1-3.md line 37',
          ),
          if (delay) _admitted(r, p, adm, 'hernia repair'),
        ],
        end: addDays(delay ? adm : clinic, 14),
      );
    },
  ),
];

/// How many case templates there are, and the branches of each.
List<int> get rttTemplateBranches => [for (final t in _templates) t.$2];

class RttClockGame extends PracticeGame {
  const RttClockGame();

  @override
  String get id => 'rtt-clock';

  @override
  String get title => 'RTT clock';

  @override
  String get about =>
      'Start, stop and nullify 18-week clocks for made-up patients. See the weeks each one waited.';

  @override
  Set<String> get programs => const {
    'nhs referral to treatment (rtt) in depth',
    'nhs administrator (band 2 to 4)',
  };

  @override
  PracticeModel get model => const RttClockModel();

  @override
  int get practiceCases => 4;

  @override
  int get checkCases => 3;

  static const goal =
      'Keep each patient\'s 18-week clock as the national rules say. The outcome is how long each patient '
      'waited, and whether the wait went over 18 weeks (126 days). A record that stops a clock too early '
      'can hide a breach.';

  PracticeScenario _scenario(int seed, List<PracticeCase> cases) => PracticeScenario(
    game: id,
    title: title,
    goal: goal,
    seed: seed,
    rules: rttRules,
    fallback: rttNoPause,
    cases: cases,
    conditions: rttConditions,
    prompts: rttPrompts,
    notes: 'All patients and dates are made up. At work, always follow your trust\'s local access policy.',
  );

  @override
  PracticeScenario generate(int seed, {required int cases}) {
    final r = SeededRandom(seed);
    final names = r.shuffled(_surnames);
    final picks = r.shuffled([for (var i = 0; i < _templates.length; i++) i]).take(cases).toList();
    return _scenario(seed, [
      for (final (k, i) in picks.indexed)
        _make(r, i, r.nextInt(_templates[i].$2), names[k % names.length], 'c${k + 1}'),
    ]);
  }

  /// Every template in every branch, for the rule check.
  PracticeScenario everyCase(int seed) {
    final r = SeededRandom(seed);
    final names = r.shuffled(_surnames);
    var k = 0;
    return _scenario(seed, [
      for (var i = 0; i < _templates.length; i++)
        for (var b = 0; b < _templates[i].$2; b++) _make(r, i, b, names[k % names.length], 'c${++k}'),
    ]);
  }

  PracticeCase _make(SeededRandom r, int template, int branch, String surname, String id) {
    final base = addDays('2026-01-05', r.between(0, 300));
    return _templates[template].$3(r, _person(r, surname), base, branch, id);
  }
}
