/// Clinic scheduler: the second practice game. Each case is a made-up
/// treatment clinic. The learner fills its last slot, then deals with two
/// booking events: offers, cancellations, missed appointments and letters.
/// The outcome is who got the slot, how long everyone on the list waited,
/// and whether a wait went over 18 weeks (126 days) that need not have.
///
/// Every rule comes from NHS England's National elective access policy
/// (published 5 February 2025, updated 11 February 2025), read again on
/// 22 December 2026. Each rule's `trace` names its section; the quotes are in
/// Plans/2026-12-22-clinic-scheduler-plan.md. The policy is a model that
/// trusts adapt. Points it does not cover (overbooking, slot types, cancer
/// booking times, interpreters) are left out.
library;

import 'package:brahma_core/brahma_core.dart';

import 'practice.dart';
import 'practice_people.dart';
import 'rtt_clock.dart' show RttClockModel, accessPolicyUrl, rttLimitDays;

/// What a choice or rule can do.
abstract final class ClinicOp {
  static const give = 'give',
      offerTwo = 'offer-two',
      offerOne = 'offer-one',
      offerSoon = 'offer-soon',
      book = 'book',
      refuse = 'refuse',
      noImpact = 'no-impact',
      countDecline = 'count-decline',
      review = 'review',
      rebook = 'rebook',
      dna = 'dna',
      discharge = 'discharge',
      stopClock = 'stop-clock',
      hospitalCancel = 'hospital-cancel',
      patientCancel = 'patient-cancel',
      safeguard = 'safeguard',
      asked = 'asked-format',
      standard = 'standard-letter',
      relative = 'relative',
      keep = 'keep',
      jump = 'jump';
}

/// A clinic's record: what was done at each step, in order, as
/// `{op, date}`. The outcome reads the log beside the case's steps.
class ClinicModel extends PracticeModel {
  const ClinicModel();

  static List<Map<String, Object?>> _log(PracticeState s) => [
    for (final e in s['log'] is List ? s['log'] as List : const [])
      if (e is Map) Map<String, Object?>.from(e),
  ];

  @override
  PracticeState initial() => const {'log': <Object>[]};

  /// No rule here depends on what was done before.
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
      if (step.kind == 'slot') {
        _slot(step, op, date, lines, flags);
        continue;
      }
      final made = step.choices.where((x) => x.op == op && step.dateOf(x.date) == date).firstOrNull;
      final who = step.tags
          .where((t) => t.startsWith(_who))
          .map((t) => ', ${t.substring(_who.length)}')
          .join();
      lines.add('${niceDate(step.date)}$who: ${made == null ? _said(op, date) : '${made.label}.'}');
      if (op == ClinicOp.discharge) flags.add('dropped');
      if (op == ClinicOp.stopClock) flags.add('clock-stopped');
    }
    return PracticeOutcome(
      key: [for (final e in log) '${e['op']}@${e['date']}'].join(' '),
      text: lines.join('\n'),
      flags: flags,
    );
  }

  /// Who got the slot, and how long each patient on the list had waited by
  /// the clinic they are seen at: this one, or the next.
  static void _slot(PracticeStep step, String op, String date, List<String> lines, Set<String> flags) {
    final clinic = step.dateOf('clinic'), next = step.dateOf('next');
    if (op != ClinicOp.give) lines.add('Nobody was given the slot on ${niceDate(clinic)}.');
    for (final x in step.choices.where((x) => x.op == ClinicOp.give)) {
      final start = step.dateOf(x.date);
      final got = op == ClinicOp.give && start == date;
      final days = RttClockModel.days(start, got ? clinic : next);
      final over = days > rttLimitDays;
      final name = x.label.replaceFirst(_give, '');
      final wait = RttClockModel.weeksText(days);
      lines.add(
        '${got ? '$name gets the slot on ${niceDate(clinic)}' : '$name waits for ${niceDate(next)}'}: '
        '$wait.${over ? ' Over 18 weeks: a breach.' : ''}',
      );
      if (over) flags.add('breach');
      if (x.date == 'soon' && !got) flags.add('soon-waits');
    }
  }

  /// What the learner's record shows that the rules' does not.
  @override
  Set<String> compare(PracticeOutcome rules, PracticeOutcome yours) => yours.flags.difference(rules.flags);

  @override
  String change(PracticeState before, PracticeState after) {
    final last = _log(after).lastOrNull;
    return last == null ? 'Nothing done yet.' : _said('${last['op']}', '${last['date']}');
  }

  static String _said(String op, String date) => switch (op) {
    ClinicOp.give => 'The slot goes to the patient waiting since ${niceDate(date)}.',
    ClinicOp.offerTwo => 'Two dates offered, the first on ${niceDate(date)}.',
    ClinicOp.offerOne => 'One date offered: ${niceDate(date)}.',
    ClinicOp.offerSoon => 'One short-notice date offered: ${niceDate(date)}.',
    ClinicOp.book => 'Booked for ${niceDate(date)}.',
    ClinicOp.refuse => 'Not booked.',
    ClinicOp.noImpact => 'Nothing changes for the patient.',
    ClinicOp.countDecline => 'Counted as a declined reasonable offer.',
    ClinicOp.review => 'Sent for a clinical review. The clock keeps running until a decision is made.',
    ClinicOp.rebook => 'A new date is agreed. The clock keeps running.',
    ClinicOp.dna => 'Recorded as a missed appointment (DNA).',
    ClinicOp.discharge => 'Sent back to the GP with no clinical decision.',
    ClinicOp.stopClock => 'Clock stopped with no clinical decision.',
    ClinicOp.hospitalCancel => 'Hospital cancellation. New dates offered, and the clock keeps running.',
    ClinicOp.patientCancel => 'Recorded as cancelled by the patient.',
    ClinicOp.safeguard => 'Reviewed under the safeguarding policy.',
    ClinicOp.asked => 'Sent in the format the patient asked for.',
    ClinicOp.standard => 'Standard letter sent.',
    ClinicOp.relative => 'Left for a relative to explain.',
    ClinicOp.jump => 'Moved ahead of patients who have waited longer.',
    _ => 'The booking stays as it is.',
  };
}

// ---- the rules, in the order they are tried ----

const _policyTitle = 'National elective access policy';
const _offers = PracticeRef('$_policyTitle, section 2.9', accessPolicyUrl);
const _order = PracticeRef('$_policyTitle, section 2.12', accessPolicyUrl);
const _veterans = PracticeRef('$_policyTitle, section 2.5', accessPolicyUrl);
const _missed = PracticeRef('$_policyTitle, section 3.3', accessPolicyUrl);
const _cancelled = PracticeRef('$_policyTitle, section 3.4', accessPolicyUrl);
const _delay = PracticeRef('$_policyTitle, section 3.5', accessPolicyUrl);

/// The deciding rules. Exceptions come before the rule they are an
/// exception to.
const clinicRules = <PracticeRule>[
  PracticeRule(
    id: 'clinical-priority',
    label: 'Order 1',
    title: 'Clinical priority comes first',
    when: PracticeWhen(kinds: ['slot'], tags: ['soon']),
    op: ClinicOp.give,
    date: 'soon',
    feedback:
        'Patients are picked by clinical priority first. The clinician marked this patient "soon", so they go '
        'before routine patients, even those who have waited longer.',
    refs: [_order],
    trace: 'policy section 2.12, sentence 1',
  ),
  PracticeRule(
    id: 'veteran',
    label: 'Order 2',
    title: 'Veterans get priority for a condition linked to their service',
    when: PracticeWhen(kinds: ['slot'], tags: ['service-linked']),
    op: ClinicOp.give,
    date: 'veteran',
    feedback:
        'Veterans get priority access for conditions related to their service, subject to the clinical needs of '
        'all patients. Here everyone has the same clinical priority, so this game puts the veteran first. The '
        'policy does not say exactly how this fits with the longest wait, so check your trust\'s policy. A '
        'condition that is not linked to service gives no priority.',
    refs: [_veterans, _order],
    trace: 'policy section 2.5, military veterans',
  ),
  PracticeRule(
    id: 'longest-wait',
    label: 'Order 3',
    title: 'With the same clinical priority, the longest wait goes first',
    when: PracticeWhen(kinds: ['slot']),
    op: ClinicOp.give,
    date: 'longest',
    feedback:
        'Patients with the same clinical priority are offered dates in order of their 18-week clock. '
        'Whoever has waited longest goes first. Ringing often does not change the order.',
    refs: [_order],
    trace: 'policy section 2.12, sentence 2',
  ),
  PracticeRule(
    id: 'reasonable-offer',
    label: 'Offers 1',
    title: 'By phone or email, offer two or more dates with at least 3 weeks\' notice',
    when: PracticeWhen(kinds: ['offer']),
    op: ClinicOp.offerTwo,
    date: 'fair',
    feedback:
        'A reasonable offer gives at least 3 weeks\' notice. By phone or email, the patient should have two or '
        'more such dates to choose from. An earlier date can be offered too, but it only counts as reasonable '
        'if the patient accepts it.',
    refs: [_offers],
    trace: 'policy section 2.9, reasonableness',
  ),
  PracticeRule(
    id: 'short-notice-yes',
    label: 'Offers 2',
    title: 'A short-notice date is fine when the patient accepts it',
    when: PracticeWhen(kinds: ['short-notice'], tags: ['accepts']),
    op: ClinicOp.book,
    date: 'slot',
    feedback:
        'Dates that come up at short notice can be offered. Once the patient accepts, the offer counts as '
        'reasonable, so book it.',
    refs: [_offers],
    trace: 'policy section 2.9, reasonableness',
  ),
  PracticeRule(
    id: 'short-notice-no',
    label: 'Offers 3',
    title: 'Declining a short-notice date changes nothing',
    when: PracticeWhen(kinds: ['short-notice'], tags: ['declines']),
    op: ClinicOp.noImpact,
    feedback:
        'Declining a short-notice offer has no impact on the patient\'s pathway. It is not a declined '
        'reasonable offer, and the patient keeps their place.',
    refs: [_offers],
    trace: 'policy section 2.9, reasonableness',
  ),
  PracticeRule(
    id: 'two-declines',
    label: 'Offers 4',
    title: 'Two declined reasonable offers and a wish to wait need a consultant review',
    when: PracticeWhen(kinds: ['declined-twice']),
    op: ClinicOp.review,
    feedback:
        'When a patient declines two reasonable offers within 6 weeks of each other and wants to delay, the '
        'consultant should review them. The clock keeps running until a clinical decision is made. You do not '
        'stop it yourself.',
    refs: [_delay],
    trace: 'policy section 3.5',
  ),
  PracticeRule(
    id: 'late-cancel',
    label: 'Cancelling 1',
    title: 'A cancellation under 48 hours before needs a clinical review',
    when: PracticeWhen(kinds: ['cancel'], tags: ['under-48h']),
    op: ClinicOp.review,
    feedback:
        'Any notice, even on the day, makes it a cancellation and not a missed appointment. Under 48 hours, '
        'find out the reason and make sure a clinical review is done.',
    refs: [_cancelled],
    trace: 'policy section 3.4, initiated by the patient',
  ),
  PracticeRule(
    id: 'second-cancel',
    label: 'Cancelling 2',
    title: 'A second cancellation on the same pathway needs a clinical review',
    when: PracticeWhen(kinds: ['cancel'], tags: ['second']),
    op: ClinicOp.review,
    feedback:
        'After two cancellations on the same pathway, find out the reasons and make sure a clinical review is '
        'done. There should be no blanket limit on cancellations and no automatic discharge.',
    refs: [_cancelled],
    trace: 'policy section 3.4, initiated by the patient',
  ),
  PracticeRule(
    id: 'cancel',
    label: 'Cancelling 3',
    title: 'A patient who gives notice has cancelled: rebook, and the clock keeps running',
    when: PracticeWhen(kinds: ['cancel']),
    op: ClinicOp.rebook,
    feedback:
        'The patient gave notice, so this is a cancellation, not a missed appointment. It does not stop the '
        'clock, and it is not a reason to discharge.',
    refs: [_cancelled],
    trace: 'policy section 3.4, initiated by the patient',
  ),
  PracticeRule(
    id: 'hospital-cancel',
    label: 'Cancelling 4',
    title: 'When the hospital cancels, contact the patient at once and offer new dates',
    when: PracticeWhen(kinds: ['hospital-cancels']),
    op: ClinicOp.hospitalCancel,
    feedback:
        'Contact the patient immediately and offer another date. A change made by the hospital does not affect '
        'the patient\'s wait: the clock keeps running.',
    refs: [_cancelled],
    trace: 'policy section 3.4, initiated by the hospital',
  ),
  PracticeRule(
    id: 'missed-child',
    label: 'Missed 1',
    title: 'A child\'s missed appointment follows the safeguarding policy',
    when: PracticeWhen(kinds: ['missed'], tags: ['child']),
    op: ClinicOp.safeguard,
    feedback:
        'Appointments missed by children and other vulnerable patients are managed with reference to the '
        'trust\'s safeguarding policy. A child depends on an adult to bring them.',
    refs: [_missed],
    trace: 'policy section 3.3, outpatients',
  ),
  PracticeRule(
    id: 'missed',
    label: 'Missed 2',
    title: 'The clinician reviews every missed appointment',
    when: PracticeWhen(kinds: ['missed']),
    op: ClinicOp.review,
    feedback:
        'The clinician reviews all missed appointments at the end of clinic and decides what happens next. '
        'Neither discharge nor rebooking is automatic.',
    refs: [_missed],
    trace: 'policy section 3.3, outpatients',
  ),
  PracticeRule(
    id: 'format',
    label: 'Letters',
    title: 'Send information in the format the patient asked for',
    when: PracticeWhen(kinds: ['letter']),
    op: ClinicOp.asked,
    feedback:
        'Providers should follow the Accessible Information Standard, so patients get communications in the '
        'format they request. Keep a copy in the record.',
    refs: [_offers],
    trace: 'policy section 2.9, communication',
  ),
];

/// What decides a step no rule covers: the booking stays as it is.
const clinicNoChange = PracticeRule(
  id: 'no-change',
  label: 'No change',
  title: 'Nothing else moves a patient up or down the list',
  when: PracticeWhen(),
  op: ClinicOp.keep,
  feedback:
      'Nothing here changes the patient\'s clinical priority or how long they have waited, so the booking stays '
      'as it is. If a patient says they are getting worse, tell the clinical team.',
  refs: [_order],
  trace: 'policy section 2.12',
);

const clinicConditions = <PracticeCondition>[
  PracticeCondition(
    result: 'lose',
    test: 'any-flag',
    flag: 'soon-waits',
    text: 'A patient marked "soon" was left waiting behind a routine patient.',
  ),
  PracticeCondition(
    result: 'lose',
    test: 'any-flag',
    flag: 'dropped',
    text: 'A patient was sent back to the GP with no clinical decision.',
  ),
  PracticeCondition(
    result: 'lose',
    test: 'any-flag',
    flag: 'clock-stopped',
    text: 'A patient\'s 18-week clock was stopped with no clinical decision.',
  ),
  PracticeCondition(
    result: 'lose',
    test: 'any-flag',
    flag: 'breach',
    text: 'A patient went over 18 weeks who did not need to.',
  ),
  PracticeCondition(result: 'win', test: 'all-match', text: 'Every choice matches the rules.'),
  PracticeCondition(result: 'partial', test: 'always', text: 'Some choices differ from the rules.'),
];

const clinicPrompts = [
  'Which choice mattered most in this run, and why?',
  'Who would have lost out if you had chosen differently?',
  'Which rule surprised you? How will you spot it at work?',
];

// ---- dates ----

/// Bank holidays in England in the months the cases use.
const _bankHolidays = {
  '2025-12-25',
  '2025-12-26',
  '2026-01-01',
  '2026-04-03',
  '2026-04-06',
  '2026-05-04',
  '2026-05-25',
  '2026-08-31',
};

/// Whether clinics run on [d]: a weekday that is not a bank holiday.
bool clinicDay(String d) => DateTime.parse(d).weekday <= 5 && !_bankHolidays.contains(d);

/// [d], or the first clinic day after it.
String _workday(String d) {
  var x = d;
  while (!clinicDay(x)) {
    x = addDays(x, 1);
  }
  return x;
}

/// Days between a clinic and the next one of its kind.
const _clinicGap = 28;

// ---- the steps ----

const _give = 'Give the slot to ';

PracticeStep _step(
  SeededRandom r,
  String kind,
  String text,
  Map<String, String> dates,
  List<PracticeChoice> choices, {
  String? id,
  List<String> tags = const [],
}) => PracticeStep(
  id: id ?? kind,
  kind: kind,
  tags: tags,
  text: text,
  dates: dates,
  choices: r.shuffled(choices),
);

PracticeChoice _do(String op, String label, {String date = ''}) =>
    PracticeChoice(id: op, label: label, op: op, date: date);

/// The four ways a slot is decided.
const _slotKinds = ['longest', 'soon', 'veteran', 'veteran-other'];

/// One slot, three patients. Waits are set so that passing over the longest
/// wait makes a breach only when no other rule puts someone first.
PracticeStep _slotStep(
  SeededRandom r,
  String kind,
  List<PracticePerson> people,
  String event,
  String clinic,
) {
  final next = addDays(clinic, _clinicGap);
  final gap = RttClockModel.days(event, clinic);
  final byOrder = kind == 'longest' || kind == 'veteran-other';
  String since(int lo, int hi) => addDays(clinic, -r.between(lo, hi));
  final third = switch (kind) {
    'soon' => 'soon',
    'veteran' => 'veteran',
    _ => 'newest',
  };
  final dates = {
    'event': event,
    'clinic': clinic,
    'next': next,
    'longest': byOrder ? since(100, 124) : since(78, 96),
    'middle': since(56, 72),
    third: since(gap + 1, gap + 12),
  };
  final notes = {
    'longest': 'routine',
    'middle': 'routine, has rung twice this week',
    'newest': kind == 'veteran-other'
        ? 'routine, a veteran whose condition is not linked to military service'
        : 'routine',
    'soon': 'marked "soon" by the consultant',
    'veteran': 'routine, a veteran whose condition is linked to military service',
  };
  final roles = ['longest', 'middle', third];
  final lines = r.shuffled([
    for (final (i, role) in roles.indexed)
      '• ${people[i].name}: ${notes[role]}, waiting since ${niceDate(dates[role]!)}',
  ]);
  return _step(
    r,
    'slot',
    'On ${niceDate(event)}, one slot is left in the clinic on ${niceDate(clinic)}. The next clinic is on '
        '${niceDate(next)}. Three patients are waiting, and all can come:\n${lines.join('\n')}',
    dates,
    [
      for (final (i, role) in roles.indexed)
        PracticeChoice(id: 'give-$role', label: '$_give${people[i].name}', op: ClinicOp.give, date: role),
    ],
    tags: [if (kind == 'soon') 'soon', if (kind == 'veteran') 'service-linked'],
  );
}

/// [s] with its patient named, unless the event named one itself.
PracticeStep _about(PracticePerson p, PracticeStep s) => s.tags.any((t) => t.startsWith(_who))
    ? s
    : PracticeStep(
        id: s.id,
        kind: s.kind,
        tags: [...s.tags, '$_who${p.name}'],
        text: s.text,
        dates: s.dates,
        choices: s.choices,
      );

typedef _Event = PracticeStep Function(SeededRandom r, PracticePerson p, String day);

/// The tag that names an event's patient, for the results.
const _who = 'patient:';

/// The booking events, one per rule outside the slot and one no rule covers.
final List<_Event> _events = [
  (r, p, day) {
    final soon = _workday(addDays(day, r.between(4, 9)));
    final a = _workday(addDays(day, r.between(22, 27)));
    final b = _workday(addDays(a, 7));
    return _step(
      r,
      'offer',
      'On ${niceDate(day)}, you phone ${p.name} to arrange an appointment. There is space on ${niceDate(soon)}, '
          '${niceDate(a)} and ${niceDate(b)}.',
      {'event': day, 'soon': soon, 'fair': a, 'later': b},
      [
        _do(ClinicOp.offerTwo, 'Offer a choice of ${niceDate(a)} or ${niceDate(b)}', date: 'fair'),
        _do(ClinicOp.offerOne, 'Offer ${niceDate(a)} only', date: 'fair'),
        _do(ClinicOp.offerSoon, 'Offer ${niceDate(soon)} only', date: 'soon'),
      ],
    );
  },
  (r, p, day) {
    final slot = _workday(addDays(day, r.between(2, 8)));
    return _step(
      r,
      'short-notice',
      'On ${niceDate(day)}, a slot comes free for ${niceDate(slot)}. You offer it to ${p.name}, who is next in '
          'order. ${p.heCap} says yes.',
      {'event': day, 'slot': slot},
      [
        _do(ClinicOp.book, 'Book ${p.him} in for ${niceDate(slot)}', date: 'slot'),
        _do(ClinicOp.refuse, 'Do not book it: every patient must have 3 weeks\' notice'),
        _do(ClinicOp.stopClock, 'Book it and stop ${p.his} 18-week clock today'),
      ],
      id: 'short-notice-yes',
      tags: ['accepts'],
    );
  },
  (r, p, day) {
    final slot = _workday(addDays(day, r.between(2, 8)));
    return _step(
      r,
      'short-notice',
      'On ${niceDate(day)}, a slot comes free for ${niceDate(slot)}. You offer it to ${p.name}, who is next in '
          'order. ${p.heCap} cannot come at such short notice.',
      {'event': day, 'slot': slot},
      [
        _do(ClinicOp.noImpact, 'Keep ${p.his} place. Nothing changes for ${p.him}'),
        _do(ClinicOp.countDecline, 'Record it as a declined reasonable offer'),
        _do(ClinicOp.discharge, 'Send ${p.him} back to the GP'),
      ],
      id: 'short-notice-no',
      tags: ['declines'],
    );
  },
  (r, p, day) {
    final x = _workday(addDays(day, r.between(23, 28)));
    final y = _workday(addDays(x, r.between(7, 14)));
    final before = _workday(addDays(day, -r.between(10, 25)));
    return _step(
      r,
      'declined-twice',
      '${p.name} turned down a reasonable offer on ${niceDate(before)}. On ${niceDate(day)}, you make a second one: '
          '${niceDate(x)} or ${niceDate(y)}. ${p.heCap} turns that down too, and wants to wait until a busy time at '
          'work is over.',
      {'event': day, 'before': before, 'first': x, 'second': y},
      [
        _do(ClinicOp.review, 'Record it and ask the consultant to review ${p.him}'),
        _do(ClinicOp.stopClock, 'Stop ${p.his} 18-week clock until ${p.he} is ready'),
        _do(ClinicOp.discharge, 'Send ${p.him} back to the GP'),
      ],
    );
  },
  (r, p, day) {
    final appt = _workday(addDays(day, r.between(5, 14)));
    return _step(
      r,
      'cancel',
      'On ${niceDate(day)}, ${p.name} rings to say ${p.he} cannot come on ${niceDate(appt)}. ${p.heCap} has not '
          'cancelled before and still wants to be seen.',
      {'event': day, 'appointment': appt},
      [
        _do(ClinicOp.rebook, 'Record a cancellation and agree a new date'),
        _do(ClinicOp.dna, 'Record a missed appointment (DNA)'),
        _do(ClinicOp.discharge, 'Send ${p.him} back to the GP'),
      ],
    );
  },
  (r, p, day) => _step(
    r,
    'cancel',
    'At 8am on ${niceDate(day)}, ${p.name} rings to cancel ${p.his} 9:30am appointment that day. ${p.heCap} still '
        'wants to be seen.',
    {'event': day},
    [
      _do(ClinicOp.review, 'Record a cancellation, ask the reason and request a clinical review'),
      _do(ClinicOp.rebook, 'Record a cancellation and agree a new date, nothing more'),
      _do(ClinicOp.dna, 'Record a missed appointment (DNA)'),
    ],
    id: 'late-cancel',
    tags: ['under-48h'],
  ),
  (r, p, day) {
    final appt = _workday(addDays(day, r.between(5, 14)));
    return _step(
      r,
      'cancel',
      'On ${niceDate(day)}, ${p.name} rings to cancel ${p.his} appointment on ${niceDate(appt)}. It is the second '
          'time ${p.he} has cancelled on this pathway.',
      {'event': day, 'appointment': appt},
      [
        _do(ClinicOp.review, 'Record a cancellation, ask the reason and request a clinical review'),
        _do(ClinicOp.rebook, 'Record a cancellation and agree a new date, nothing more'),
        _do(ClinicOp.discharge, 'Send ${p.him} back to the GP: two cancellations is the limit'),
      ],
      id: 'second-cancel',
      tags: ['second'],
    );
  },
  (r, p, day) {
    final appt = _workday(addDays(day, r.between(2, 9)));
    return _step(
      r,
      'hospital-cancels',
      'On ${niceDate(day)}, you learn that the clinic on ${niceDate(appt)} is cancelled because the equipment has '
          'failed. ${p.name} is booked into it.',
      {'event': day, 'appointment': appt},
      [
        _do(ClinicOp.hospitalCancel, 'Contact ${p.him} now and offer new dates. The clock keeps running'),
        _do(ClinicOp.stopClock, 'Stop ${p.his} 18-week clock until the equipment works'),
        _do(ClinicOp.patientCancel, 'Record that ${p.he} cancelled, and offer new dates'),
      ],
    );
  },
  (r, p, day) {
    final girl = p.he == 'she';
    final first = (girl ? ['Amira', 'Ella', 'Grace'] : ['Adam', 'Leo', 'Sam'])[r.nextInt(3)];
    final name = '$first ${p.name.split(' ').last}';
    return _step(
      r,
      'missed',
      '$name, aged ${r.between(4, 10)}, has an appointment on ${niceDate(day)}. Nobody brings ${p.him}, and nobody '
          'rings.',
      {'event': day},
      [
        _do(ClinicOp.safeguard, 'Ask the clinician to review it under the trust\'s safeguarding policy'),
        _do(ClinicOp.discharge, 'Send ${p.him} back to the GP'),
        _do(ClinicOp.rebook, 'Post a new date and do nothing more'),
      ],
      id: 'missed-child',
      tags: ['child', '$_who$name'],
    );
  },
  (r, p, day) => _step(
    r,
    'missed',
    '${p.name} does not come to ${p.his} follow-up appointment on ${niceDate(day)} and gave no notice. The letter '
        'was clear. It is now the end of clinic.',
    {'event': day},
    [
      _do(ClinicOp.review, 'Ask the clinician to review it and decide the next step'),
      _do(ClinicOp.discharge, 'Send ${p.him} back to the GP automatically'),
      _do(ClinicOp.rebook, 'Rebook ${p.him} automatically'),
    ],
  ),
  (r, p, day) {
    final format = ['large print', 'easy read', 'a Polish translation'][r.nextInt(3)];
    return _step(
      r,
      'letter',
      'On ${niceDate(day)}, you send ${p.name} an appointment letter. ${p.hisCap} record says ${p.he} asked for '
          'letters in this format: $format.',
      {'event': day},
      [
        _do(ClinicOp.asked, 'Send the letter in the format ${p.he} asked for: $format'),
        _do(ClinicOp.standard, 'Send the standard letter so it goes out today'),
        _do(ClinicOp.relative, 'Send the standard letter and ask a relative to explain it'),
      ],
    );
  },
  (r, p, day) {
    final appt = _workday(addDays(day, r.between(22, 35)));
    final why = [
      'would like it over with sooner',
      'has made a complaint',
      'knows someone on the ward',
    ][r.nextInt(3)];
    return _step(
      r,
      'request',
      'On ${niceDate(day)}, ${p.name} asks to be seen before patients who have waited longer, because ${p.he} $why. '
          '${p.hisCap} condition has not changed. ${p.heCap} is booked for ${niceDate(appt)}.',
      {'event': day, 'appointment': appt},
      [
        _do(ClinicOp.keep, 'Keep ${p.his} booking as it is'),
        _do(ClinicOp.jump, 'Move ${p.him} ahead of the others'),
        _do(ClinicOp.discharge, 'Send ${p.him} back to the GP'),
      ],
    );
  },
];

const _clinicNames = [
  'Skin treatment clinic',
  'Joint injection clinic',
  'Eye treatment clinic',
  'Hand treatment clinic',
  'Vein treatment clinic',
  'Foot treatment clinic',
];

/// Booking events dealt with in each clinic, after its slot.
const _eventsPerClinic = 2;

class ClinicSchedulerGame extends PracticeGame {
  const ClinicSchedulerGame();

  @override
  String get id => 'clinic-scheduler';

  @override
  String get title => 'Clinic scheduler';

  @override
  String get about =>
      'Fill clinic slots and handle offers, cancellations and missed appointments. See who waits too long.';

  @override
  Set<String> get programs => const {
    'nhs administrator (band 2 to 4)',
    'nhs referral to treatment (rtt) in depth',
  };

  @override
  PracticeModel get model => const ClinicModel();

  @override
  String get caseWord => 'clinic';

  @override
  String get casesWord => 'clinics';

  @override
  String get ask => 'What do you do?';

  @override
  String get loseText => 'A patient lost out';

  @override
  int get practiceCases => 4;

  @override
  int get checkCases => 3;

  static const goal =
      'Fill each clinic\'s last slot in the right order, then deal with what comes up. The outcome is how long '
      'each patient waited, whether anyone went over 18 weeks (126 days) who did not need to, and whether '
      'anyone was dropped without a clinical decision.';

  @override
  PracticeScenario generate(int seed, {required int cases}) => _scenario(seed, cases);

  /// Every kind of slot and every event, for the rule check.
  PracticeScenario everyCase(int seed) => _scenario(seed, _events.length ~/ _eventsPerClinic);

  PracticeScenario _scenario(int seed, int cases) {
    final r = SeededRandom(seed);
    final names = r.shuffled(practiceSurnames);
    final clinics = r.shuffled(_clinicNames);
    final slots = r.shuffled(_slotKinds);
    final events = r.shuffled(_events);
    var n = 0, e = 0;
    PracticePerson person() => practicePerson(r, names[n++ % names.length]);

    PracticeCase make(int i) {
      var day = _workday(addDays('2026-01-05', r.between(0, 270)));
      var clinic = addDays(day, r.between(24, 30));
      while (!clinicDay(clinic) || !clinicDay(addDays(clinic, _clinicGap))) {
        clinic = addDays(clinic, 1);
      }
      final steps = [
        _slotStep(r, slots[i % slots.length], [person(), person(), person()], day, clinic),
      ];
      for (var k = 0; k < _eventsPerClinic; k++) {
        day = _workday(addDays(day, r.between(1, 3)));
        final p = person();
        steps.add(_about(p, events[e++ % events.length](r, p, day)));
      }
      return PracticeCase(
        id: 'c${i + 1}',
        title: clinics[i % clinics.length],
        intro: 'Patients have their first treatment at this clinic, so their 18-week wait ends on the day.',
        steps: steps,
        end: addDays(clinic, _clinicGap),
      );
    }

    return PracticeScenario(
      game: id,
      title: title,
      goal: goal,
      seed: seed,
      rules: clinicRules,
      fallback: clinicNoChange,
      cases: [for (var i = 0; i < cases; i++) make(i)],
      conditions: clinicConditions,
      prompts: clinicPrompts,
      notes:
          'All patients, clinics and dates are made up. The rules come from a national model policy. At work, '
          'always follow your trust\'s own access policy.',
    );
  }
}
