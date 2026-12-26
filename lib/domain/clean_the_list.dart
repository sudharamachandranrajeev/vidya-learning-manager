/// Clean the list: the fifth planned practice game. Each case is a made-up NHS
/// waiting-list spreadsheet with three issues to fix safely: sorting,
/// NHS number formatting, duplicates, filtering, validation, formulas,
/// lookups, outcome codes, hidden columns, storage, highlighting and headers.
///
/// Every choice in every step uses its own unique op constant so outcome()
/// always displays the exact choice picked after shuffling. Every rule cites
/// a verified source from Vidya's checked December 2026 course modules.
/// See Plans/2026-12-26-clean-the-list-plan.md.
library;

import 'package:brahma_core/brahma_core.dart';

import 'confidential_call.dart' show caldicottUrl, icoPrinciplesUrl;
import 'practice.dart';
import 'practice_people.dart';
import 'rtt_clock.dart' show accessPolicyUrl;

// ---- verified source URLs ----

const excelSortUrl =
    'https://support.microsoft.com/en-us/office/sort-data-in-a-range-or-table-in-excel-62d0b95d-2a90-4610-a6ae-2e545c4a4654';
const excelTablesUrl = 'https://support.microsoft.com/en-us/excel/overview-of-excel-tables';
const excelFilterUrl =
    'https://support.microsoft.com/en-us/office/filter-data-in-a-range-or-table-01832226-31b5-4568-8806-38c37dcc180e';
const excelPivotUrl =
    'https://support.microsoft.com/en-us/excel/get-started/create-a-pivottable-to-analyze-worksheet-data';
const excelValidationUrl =
    'https://support.microsoft.com/en-us/excel/get-started/apply-data-validation-to-cells';
const excelSumUrl =
    'https://support.microsoft.com/en-us/office/sum-function-043e1c7d-7726-4e80-8f32-07b23e057f89';
const excelXlookupUrl = 'https://support.microsoft.com/en-us/excel/functions/xlookup-function';
const excelCondFormatUrl =
    'https://support.microsoft.com/en-us/excel/use-conditional-formatting-to-highlight-information-in-excel';
const excelFreezeUrl =
    'https://support.microsoft.com/en-us/office/freeze-panes-to-lock-rows-and-columns-dab2ffc9-020d-4026-8121-67dd25f2508f';
const nhsWritingAzUrl = 'https://service-manual.nhs.uk/content/a-to-z-of-nhs-health-writing';
const findNhsNumberUrl = 'https://www.nhs.uk/nhs-services/online-services/find-nhs-number/';
const pdsUrl = 'https://digital.nhs.uk/services/personal-demographics-service';
const rttRulesUrl =
    'https://www.gov.uk/government/publications/'
    'right-to-start-consultant-led-treatment-within-18-weeks/'
    'referral-to-treatment-consultant-led-waiting-times-rules-suite-october-2022';
const waitingTimesUrl = 'https://www.nhs.uk/nhs-services/hospitals/guide-to-nhs-waiting-times-in-england/';
const nhsmailSecureUrl = 'https://digital.nhs.uk/services/nhsmail/guidance-for-sending-secure-email';

/// All verified source URLs cited by this game.
const cleanListSourceUrls = <String>{
  excelSortUrl,
  excelTablesUrl,
  excelFilterUrl,
  excelPivotUrl,
  excelValidationUrl,
  excelSumUrl,
  excelXlookupUrl,
  excelCondFormatUrl,
  excelFreezeUrl,
  nhsWritingAzUrl,
  findNhsNumberUrl,
  pdsUrl,
  rttRulesUrl,
  waitingTimesUrl,
  accessPolicyUrl,
  caldicottUrl,
  icoPrinciplesUrl,
  nhsmailSecureUrl,
};

// ---- operations (every choice in every step has its own unique op) ----

abstract final class CleanListOp {
  // Lawful ops (12 distinct ops: 11 rules + 1 fallback).
  static const expandSort = 'expand-sort',
      formatNhsNumber = 'format-nhs-number',
      verifyAndMerge = 'verify-and-merge',
      useFilter = 'use-filter',
      addValidation = 'add-validation',
      fixFormula = 'fix-formula',
      handleMissingLookup = 'handle-missing-lookup',
      codeAsCancel = 'code-as-cancel',
      removeIdentifiable = 'remove-identifiable',
      saveApprovedShared = 'save-approved-shared',
      useConditionalFormat = 'use-conditional-format',
      freezeHeaders = 'freeze-headers';

  // Serious harms (trigger lose flags).
  static const scrambleSort = 'scramble-sort',
      guessDigits = 'guess-digits',
      blindDeleteRow = 'blind-delete-row',
      deleteMasterRows = 'delete-master-rows',
      relabelAllRoutine = 'relabel-all-routine',
      sendWrongTotal = 'send-wrong-total',
      deleteNaRows = 'delete-na-rows',
      keepDnaDischarge = 'keep-dna-discharge',
      hideColumnsSend = 'hide-columns-send',
      pdfFullList = 'pdf-full-list',
      savePersonalUsb = 'save-personal-usb',
      emailHomeBackup = 'email-home-backup',
      deleteShortWaits = 'delete-short-waits';

  // Process errors (no lose flag -> partial match).
  static const manualSort = 'manual-sort',
      leaveNotation = 'leave-notation',
      leaveDuplicate = 'leave-duplicate',
      copyByHand = 'copy-by-hand',
      ignoreTypos = 'ignore-typos',
      typeNumberByHand = 'type-number-by-hand',
      hideNaAsZero = 'hide-na-as-zero',
      blankOutcome = 'blank-outcome',
      colourByHand = 'colour-by-hand',
      repeatHeadersInRows = 'repeat-headers-in-rows',
      removeHeaders = 'remove-headers';
}

const _about = 'about:';

/// A waiting-list clean-up record: what was done for each issue, as `{op, date}`.
class CleanListModel extends PracticeModel {
  const CleanListModel();

  static List<Map<String, Object?>> _log(PracticeState s) => [
    for (final e in s['log'] is List ? s['log'] as List : const [])
      if (e is Map) Map<String, Object?>.from(e),
  ];

  @override
  PracticeState initial() => const {'log': <Object>[]};

  /// Each spreadsheet issue stands on its own facts.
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
        case CleanListOp.scrambleSort:
          flags.add('list-scrambled');
        case CleanListOp.blindDeleteRow:
        case CleanListOp.deleteMasterRows:
        case CleanListOp.deleteNaRows:
        case CleanListOp.keepDnaDischarge:
        case CleanListOp.deleteShortWaits:
          flags.add('patient-deleted');
        case CleanListOp.guessDigits:
        case CleanListOp.relabelAllRoutine:
        case CleanListOp.sendWrongTotal:
          flags.add('corrupted-record');
        case CleanListOp.hideColumnsSend:
        case CleanListOp.pdfFullList:
        case CleanListOp.savePersonalUsb:
        case CleanListOp.emailHomeBackup:
          flags.add('data-leak');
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
    CleanListOp.expandSort => 'Expanded the selection (or converted to a Table) so rows stayed intact.',
    CleanListOp.formatNhsNumber => 'Formatted NHS numbers as text in 3 3 4 format and checked PDS.',
    CleanListOp.verifyAndMerge => 'Checked PDS and referral details before resolving the possible duplicate.',
    CleanListOp.useFilter => 'Filtered the view (or built a PivotTable) without deleting master rows.',
    CleanListOp.addValidation => 'Corrected typos from source records and added a dropdown list.',
    CleanListOp.fixFormula => 'Updated the formula range (or used a Table) so every row is counted.',
    CleanListOp.handleMissingLookup => 'Investigated each #N/A lookup against PAS/e-RS and fixed the code.',
    CleanListOp.codeAsCancel => 'Re-coded prior notice as a patient cancellation so the wait continues.',
    CleanListOp.removeIdentifiable =>
      'Copied totals as values into a brand-new workbook with no master sheet or pivot cache.',
    CleanListOp.saveApprovedShared => 'Saved the file in the approved, access-controlled trust folder.',
    CleanListOp.useConditionalFormat => 'Used rule-based Conditional Formatting with clear labels.',
    CleanListOp.freezeHeaders => 'Locked the heading row with Freeze Panes.',
    CleanListOp.scrambleSort => 'Sorted one column alone, scrambling patient details across rows.',
    CleanListOp.guessDigits => 'Guessed missing digits in an NHS number instead of checking PDS.',
    CleanListOp.blindDeleteRow => 'Deleted a possible duplicate row without checking PDS first.',
    CleanListOp.deleteMasterRows => 'Deleted other specialties from the master waiting list.',
    CleanListOp.relabelAllRoutine => 'Overwrote mistyped priorities as routine without checking referrals.',
    CleanListOp.sendWrongTotal => 'Sent out a waiting-list total that left out new patient rows.',
    CleanListOp.deleteNaRows => 'Deleted unmatched #N/A rows, dropping real patients from the list.',
    CleanListOp.keepDnaDischarge => 'Left prior notice coded as DNA and discharged the patient.',
    CleanListOp.hideColumnsSend => 'Hid name and NHS number columns and emailed the workbook anyway.',
    CleanListOp.pdfFullList => 'Sent a full named PDF of the waiting list instead of totals.',
    CleanListOp.savePersonalUsb => 'Copied the identifiable waiting list onto a personal USB stick.',
    CleanListOp.emailHomeBackup => 'Emailed the identifiable waiting list to a personal home account.',
    CleanListOp.deleteShortWaits => 'Deleted shorter waits from the master list just to highlight breaches.',
    CleanListOp.manualSort => 'Cut and pasted rows by hand, risking mistakes on a long list.',
    CleanListOp.leaveNotation => 'Left NHS numbers in scientific notation.',
    CleanListOp.leaveDuplicate => 'Ignored a possible duplicate without checking.',
    CleanListOp.copyByHand => 'Retyped matching rows by hand into a blank workbook.',
    CleanListOp.ignoreTypos => 'Left inconsistent priority spellings uncorrected.',
    CleanListOp.typeNumberByHand => 'Typed a hard-coded total instead of fixing the formula.',
    CleanListOp.hideNaAsZero => 'Replaced #N/A with 0, hiding missing referral matches.',
    CleanListOp.blankOutcome => 'Blanked out the outcome code instead of recording a cancellation.',
    CleanListOp.colourByHand => 'Coloured cells manually without a rule, so updates will drift.',
    CleanListOp.repeatHeadersInRows => 'Repeated heading rows inside the data, breaking sorting.',
    CleanListOp.removeHeaders => 'Deleted the heading row so columns lost their labels.',
    _ => 'No action recorded.',
  };
}

// ---- references ----

const _sortRef = PracticeRef('Microsoft Support: Sort data in Excel', excelSortUrl);
const _tablesRef = PracticeRef('Microsoft Support: Overview of Excel tables', excelTablesUrl);
const _filterRef = PracticeRef('Microsoft Support: Filter data in Excel', excelFilterUrl);
const _pivotRef = PracticeRef('Microsoft Support: Create a PivotTable', excelPivotUrl);
const _validationRef = PracticeRef('Microsoft Support: Apply data validation', excelValidationUrl);
const _sumRef = PracticeRef('Microsoft Support: SUM function', excelSumUrl);
const _xlookupRef = PracticeRef('Microsoft Support: XLOOKUP function', excelXlookupUrl);
const _condFormatRef = PracticeRef('Microsoft Support: Conditional formatting', excelCondFormatUrl);
const _freezeRef = PracticeRef('Microsoft Support: Freeze panes', excelFreezeUrl);
const _nhsAzRef = PracticeRef('NHS service manual: NHS numbers (3 3 4)', nhsWritingAzUrl);
const _findNhsRef = PracticeRef('NHS website: Find your NHS number', findNhsNumberUrl);
const _pdsRef = PracticeRef('NHS England Digital: Personal Demographics Service', pdsUrl);
const _rttRulesRef = PracticeRef('RTT rules suite (October 2022)', rttRulesUrl);
const _waitingTimesRef = PracticeRef('NHS website: Guide to waiting times', waitingTimesUrl);
const _accessPolicyRef = PracticeRef('National elective access policy', accessPolicyUrl);
const _caldicottRef = PracticeRef('The Caldicott Principles (GOV.UK)', caldicottUrl);
const _icoPrinciplesRef = PracticeRef('ICO data protection principles guide', icoPrinciplesUrl);
const _nhsmailSecureRef = PracticeRef('NHS England Digital: Sending secure email', nhsmailSecureUrl);

// ---- rules ----

const cleanListRules = <PracticeRule>[
  PracticeRule(
    id: 'sort-expand-selection',
    label: 'Sorting 1',
    title: 'Always expand the selection when sorting a list',
    when: PracticeWhen(kinds: ['sort']),
    op: CleanListOp.expandSort,
    feedback:
        'Sorting one column alone detaches names from their NHS numbers, dates and clinical priorities—a '
        'serious patient-safety error. Always choose "Expand the selection" or convert the range to an '
        'Excel Table with clear column headings so every row moves together.',
    refs: [_sortRef, _tablesRef],
    trace: 'Microsoft Sort data guidance & Excel tables overview',
  ),
  PracticeRule(
    id: 'nhs-number-format',
    label: 'IDs 1',
    title: 'Store 10-digit NHS numbers as text in 3 3 4 format',
    when: PracticeWhen(kinds: ['nhs-number']),
    op: CleanListOp.formatNhsNumber,
    feedback:
        'Spreadsheet apps can turn long numbers into scientific notation (like 4.86E+09) or permanently '
        'drop trailing digits when saved as CSV. Always import CSV exports as Text (Data > From Text/CSV) '
        'and do not overwrite a CSV before checking it in plain text. Write NHS numbers in the NHS service '
        'manual 3 3 4 format (for example 485 777 3456), and check any unreadable number on the Personal '
        'Demographics Service (PDS)—never guess digits.',
    refs: [_nhsAzRef, _findNhsRef, _pdsRef],
    trace: 'NHS service manual (3 3 4); 10-digit NHS number; PDS',
  ),
  PracticeRule(
    id: 'duplicate-patient-rows',
    label: 'IDs 2',
    title: 'Check source records before merging or removing duplicates',
    when: PracticeWhen(kinds: ['duplicate']),
    op: CleanListOp.verifyAndMerge,
    feedback:
        'Two rows with the same surname and date of birth can be different patients—or two separate '
        'referrals for the same patient on different specialties. Check PDS and referral details before '
        'merging or removing anything so you never delete an active waiting-list entry.',
    refs: [_pdsRef, _accessPolicyRef],
    trace: 'PDS accuracy & preventing blind deletion of active referrals',
  ),
  PracticeRule(
    id: 'filter-vs-delete',
    label: 'Views 1',
    title: 'Filter or summarise—never delete rows from the master list',
    when: PracticeWhen(kinds: ['filter']),
    op: CleanListOp.useFilter,
    feedback:
        'A filter hides rows that do not match without removing them, and a PivotTable summarises counts '
        'safely from the full list. Deleting other specialties from the master waiting list loses real '
        'patients.',
    refs: [_filterRef, _pivotRef],
    trace: 'Microsoft Filter data (hides non-matching rows) & PivotTable guidance',
  ),
  PracticeRule(
    id: 'validate-dropdowns',
    label: 'Entry 1',
    title: 'Fix priority typos from source and add Data Validation dropdowns',
    when: PracticeWhen(kinds: ['validation']),
    op: CleanListOp.addValidation,
    feedback:
        'Typos like "Urgnt" or "Rouitne" break filters, counts and sorting. Check the real priority in the '
        'referral record first—never overwrite unknowns as routine—then lock the column with a Data '
        'Validation dropdown list so future entries stay consistent.',
    refs: [_validationRef, _accessPolicyRef],
    trace: 'Microsoft Data validation; access policy (clinical priority accuracy)',
  ),
  PracticeRule(
    id: 'audit-formula-totals',
    label: 'Totals 1',
    title: 'Keep formula ranges up to date (or use an Excel Table)',
    when: PracticeWhen(kinds: ['formula']),
    op: CleanListOp.fixFormula,
    feedback:
        'Every Excel formula starts with =, and a fixed range like =SUM(C2:C40) quietly misses row 41. '
        'Extend the range—or convert the list into an Excel Table (and remember to Refresh any PivotTable '
        'built on it, as PivotTables do not update automatically)—so newly added rows are always included.',
    refs: [_sumRef, _tablesRef, _pivotRef],
    trace: 'Microsoft SUM function, Excel tables auto-expansion & PivotTable refresh',
  ),
  PracticeRule(
    id: 'xlookup-no-match',
    label: 'Lookups 1',
    title: 'Investigate #N/A lookup misses against PAS or e-RS',
    when: PracticeWhen(kinds: ['lookup']),
    op: CleanListOp.handleMissingLookup,
    feedback:
        'When XLOOKUP returns #N/A, a code may be mistyped, carry extra spaces, or be missing from the '
        'lookup table. Never delete the row or silence it as 0—check PAS/e-RS and fix the underlying '
        'mismatch. Use XLOOKUP\'s if_not_found argument for a clear label like "Not in list" (note: '
        'XLOOKUP is unavailable in Excel 2016/2019).',
    refs: [_xlookupRef],
    trace: 'Microsoft XLOOKUP function (if_not_found handling & error investigation)',
  ),
  PracticeRule(
    id: 'dna-vs-cancel-code',
    label: 'Waiting list 1',
    title: 'Re-code prior notice from DNA to patient cancellation',
    when: PracticeWhen(kinds: ['outcome-code']),
    op: CleanListOp.codeAsCancel,
    feedback:
        'A DNA (did not attend) means the patient missed the appointment without prior notice. Any notice '
        'given in advance—even on the day—must be recorded as a cancellation, not a DNA. Cancellations '
        'alone do not stop the 18-week RTT clock or trigger discharge (for short-notice cancellations under '
        '48 hours, ensure a clinical review is undertaken). Always update PAS—the official record—as well.',
    refs: [_rttRulesRef, _accessPolicyRef, _waitingTimesRef],
    trace: 'RTT rules suite (Oct 2022) & National elective access policy s.3.3/3.4',
  ),
  PracticeRule(
    id: 'strip-hidden-columns',
    label: 'Sharing 1',
    title: 'Remove identifiable columns completely—hiding them is not enough',
    when: PracticeWhen(kinds: ['minimise']),
    op: CleanListOp.removeIdentifiable,
    feedback:
        'Hiding a column only hides it on screen: the names and NHS numbers are still inside the file '
        'and easy to unhide. Likewise, a PivotTable placed in the same workbook embeds its source-data '
        'cache so anyone can drill down to raw patient rows. Copy the counts, Paste Values into a '
        'brand-new workbook with no master sheet, links or pivot cache, and group or suppress very small '
        'counts so nobody can be identified.',
    refs: [_caldicottRef, _icoPrinciplesRef, _pivotRef],
    trace: 'Caldicott Principles 2 & 3; UK GDPR data minimisation; PivotTable summary',
  ),
  PracticeRule(
    id: 'protect-master-file',
    label: 'Storage 1',
    title: 'Keep identifiable waiting lists in approved access-controlled folders',
    when: PracticeWhen(kinds: ['storage']),
    op: CleanListOp.saveApprovedShared,
    feedback:
        'A patient waiting list is special category health data. Keep it only in approved, '
        'access-controlled trust storage under local policy and secure-storage rules (Caldicott Principle '
        '4 and UK GDPR security)—never on a personal USB stick or emailed to a personal home account.',
    refs: [_caldicottRef, _icoPrinciplesRef, _nhsmailSecureRef],
    trace: 'Caldicott Principle 4; UK GDPR Art. 5(1)(f) security; NHSmail secure guidance',
  ),
  PracticeRule(
    id: 'highlight-long-waits',
    label: 'Tracking 1',
    title: 'Use Conditional Formatting rules—never delete shorter waits',
    when: PracticeWhen(kinds: ['highlight']),
    op: CleanListOp.useConditionalFormat,
    feedback:
        'Conditional Formatting highlights rows automatically when wait weeks pass a threshold, so the '
        'list stays accurate as new dates arrive. Pair colour with a clear label (such as a breach flag '
        'column) so it stays readable for everyone, and never delete shorter waits from the master list.',
    refs: [_condFormatRef, _waitingTimesRef],
    trace: 'Microsoft Conditional formatting; RTT 18-week monitoring',
  ),
];

/// Fallback rule: keep heading rows locked with Freeze Panes for safe reading.
const cleanListFallback = PracticeRule(
  id: 'freeze-headers',
  label: 'Layout',
  title: 'Keep headings visible with Freeze Panes',
  when: PracticeWhen(),
  op: CleanListOp.freezeHeaders,
  feedback:
      'Use View > Freeze Panes > Freeze Top Row (or select cell A2 and choose Freeze Panes) so column '
      'labels stay visible while scrolling a long patient list. Avoid repeating header rows inside the '
      'data (which breaks sorting and filtering) or removing headings altogether.',
  refs: [_freezeRef, _tablesRef],
  trace: 'Microsoft Freeze panes & Excel tables (clear single heading row)',
);

const cleanListConditions = <PracticeCondition>[
  PracticeCondition(
    result: 'lose',
    test: 'any-flag',
    flag: 'list-scrambled',
    text: 'Sorting one column alone scrambled patient rows across the list.',
  ),
  PracticeCondition(
    result: 'lose',
    test: 'any-flag',
    flag: 'patient-deleted',
    text: 'A patient or active referral was deleted from the waiting list.',
  ),
  PracticeCondition(
    result: 'lose',
    test: 'any-flag',
    flag: 'corrupted-record',
    text: 'Patient identifiers, priorities or waiting-list totals were corrupted.',
  ),
  PracticeCondition(
    result: 'lose',
    test: 'any-flag',
    flag: 'data-leak',
    text: 'Confidential patient data was leaked in hidden columns, an unapproved device or personal email.',
  ),
  PracticeCondition(
    result: 'win',
    test: 'all-match',
    text: 'Every waiting-list issue was cleaned safely and accurately.',
  ),
  PracticeCondition(
    result: 'partial',
    test: 'always',
    text: 'Some waiting-list fixes differed from the rules.',
  ),
];

const cleanListPrompts = [
  'Which spreadsheet mistake would be hardest to spot once the file was saved?',
  'Which Excel tool (Table, Filter, Validation, PivotTable or XLOOKUP) helps most on your team\'s lists?',
  'How would you double-check a waiting list before emailing a summary to a manager?',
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

typedef _IssueMaker = PracticeStep Function(SeededRandom r, PracticePerson p, String day);

const _specialties = ['Orthopaedics', 'Dermatology', 'Ophthalmology', 'Cardiology', 'ENT'];

/// All 12 spreadsheet clean-up issues: 11 rules plus the Freeze Panes fallback.
final _issues = <_IssueMaker>[
  // 1. sort-expand-selection
  (r, p, day) => _step(
    r,
    id: 'sort-one-column',
    kind: 'sort',
    about: 'Referral-date sort',
    text:
        'You select only column D (Referral date) in a 180-row patient list and click Sort Oldest to '
        'Newest. Excel warns: "Microsoft Excel found data next to your selection." What do you choose?',
    day: day,
    choices: [
      _do(
        CleanListOp.expandSort,
        'Choose "Expand the selection" (or convert the list to an Excel Table) so every row moves together',
      ),
      _do(CleanListOp.scrambleSort, 'Choose "Continue with the current selection" so only the dates move'),
      _do(CleanListOp.manualSort, 'Cancel and cut-and-paste rows into date order by hand'),
    ],
    trace: 'Microsoft Sort data warning: Expand the selection',
  ),
  // 2. nhs-number-format
  (r, p, day) => _step(
    r,
    id: 'nhs-number-sci',
    kind: 'nhs-number',
    about: p.name,
    text:
        'A CSV export was opened and saved again by a colleague, so ${p.name}\'s 10-digit NHS number now '
        'shows as "4.86E+09" with the last digits replaced by zeros. How do you fix it?',
    day: day,
    choices: [
      _do(
        CleanListOp.formatNhsNumber,
        'Re-import the original file as Text, check ${p.name}\'s number on PDS, and display it in 3 3 4 format',
      ),
      _do(CleanListOp.guessDigits, 'Expand the number and replace the trailing zeros with your best guess'),
      _do(CleanListOp.leaveNotation, 'Leave it as 4.86E+09 because the patient name is right next to it'),
    ],
    trace: 'NHS service manual 3 3 4 format; PDS verification',
  ),
  // 3. duplicate-patient-rows
  (r, p, day) => _step(
    r,
    id: 'duplicate-row',
    kind: 'duplicate',
    about: p.name,
    text:
        'Two rows both list "${p.name}" with the same date of birth, one dated 4 weeks earlier than the '
        'other. You cannot yet see whether they are two specialties or one accidental duplicate.',
    day: day,
    choices: [
      _do(
        CleanListOp.verifyAndMerge,
        'Check PDS, NHS number and referral IDs before merging or removing anything',
      ),
      _do(CleanListOp.blindDeleteRow, 'Delete the newer row straight away with Remove Duplicates'),
      _do(CleanListOp.leaveDuplicate, 'Ignore both rows and leave the list unchecked'),
    ],
    trace: 'Verify source records before removing possible duplicates',
  ),
  // 4. filter-vs-delete
  (r, p, day) => _step(
    r,
    id: 'filter-specialty',
    kind: 'filter',
    about: 'Specialty view',
    text:
        'A manager asks to see only the ${_specialties[r.nextInt(_specialties.length)]} patients on the '
        'shared master waiting list.',
    day: day,
    choices: [
      _do(
        CleanListOp.useFilter,
        'Turn on a Filter (or build a PivotTable on a new sheet) without deleting any rows from the master list',
      ),
      _do(CleanListOp.deleteMasterRows, 'Delete all other specialties from the master file and press Save'),
      _do(CleanListOp.copyByHand, 'Retype each matching patient name into a blank workbook by hand'),
    ],
    trace: 'Filter hides rows without deleting master data',
  ),
  // 5. validate-dropdowns
  (r, p, day) => _step(
    r,
    id: 'priority-typos',
    kind: 'validation',
    about: 'Priority column',
    text:
        'The Priority column contains "Urgnt", "soon?", "Rouitne" and "R", which breaks your weekly '
        'counts and sorting.',
    day: day,
    choices: [
      _do(
        CleanListOp.addValidation,
        'Check each unclear row against the referral, fix the spelling, and add a Data Validation dropdown',
      ),
      _do(
        CleanListOp.relabelAllRoutine,
        'Find-and-replace every odd spelling with "Routine" so the list looks tidy',
      ),
      _do(CleanListOp.ignoreTypos, 'Leave the spellings as they are and remember to filter all variants'),
    ],
    trace: 'Data validation dropdowns prevent future entry errors',
  ),
  // 6. audit-formula-totals
  (r, p, day) => _step(
    r,
    id: 'stale-sum-range',
    kind: 'formula',
    about: 'Weekly totals',
    text:
        'Ten new clinic-slot counts were added in column C (rows 41–50) this morning, but the total cell '
        'still says =SUM(C2:C40). The manager wants the total in 5 minutes.',
    day: day,
    choices: [
      _do(
        CleanListOp.fixFormula,
        'Update the range to C2:C50 (or convert the data into an Excel Table) so every row is counted',
      ),
      _do(CleanListOp.sendWrongTotal, 'Send the number shown by =SUM(C2:C40) without checking'),
      _do(CleanListOp.typeNumberByHand, 'Count on a calculator and type a plain number over the formula'),
    ],
    trace: 'Excel SUM range & Table auto-expansion',
  ),
  // 7. xlookup-no-match
  (r, p, day) => _step(
    r,
    id: 'xlookup-na',
    kind: 'lookup',
    about: 'Clinic code lookup',
    text:
        'Your XLOOKUP pulling clinic names by code returns "#N/A" for 4 patient rows in the waiting list. '
        'What do you do?',
    day: day,
    choices: [
      _do(
        CleanListOp.handleMissingLookup,
        'Check those 4 codes against PAS/e-RS and the lookup table, then fix the missing or mistyped code',
      ),
      _do(CleanListOp.deleteNaRows, 'Delete the 4 "#N/A" rows so the spreadsheet shows no errors'),
      _do(CleanListOp.hideNaAsZero, 'Wrap the formula to return "0" so the "#N/A" text disappears'),
    ],
    trace: 'Investigate XLOOKUP #N/A mismatches rather than deleting or masking',
  ),
  // 8. dna-vs-cancel-code
  (r, p, day) => _step(
    r,
    id: 'dna-prior-notice',
    kind: 'outcome-code',
    about: p.name,
    text:
        'The spreadsheet shows ${p.name} coded as "DNA" on ${niceDate(day)}, but the phone log confirms '
        '${p.he} rang at 8:10am that morning to cancel before the afternoon clinic.',
    day: day,
    choices: [
      _do(
        CleanListOp.codeAsCancel,
        'Re-code the entry on PAS and the sheet as a patient cancellation (flagging <48h for clinical '
        'review) so the RTT clock keeps running',
      ),
      _do(
        CleanListOp.keepDnaDischarge,
        'Leave it coded as DNA and mark ${p.him} discharged from the waiting list',
      ),
      _do(CleanListOp.blankOutcome, 'Delete the outcome code and leave the cell blank'),
    ],
    trace: 'RTT rules suite & access policy s.3.3/3.4 (prior notice = cancellation)',
  ),
  // 9. strip-hidden-columns
  (r, p, day) => _step(
    r,
    id: 'hidden-columns-export',
    kind: 'minimise',
    about: 'Weekly counts',
    text:
        'A planning analyst asks for weekly counts by specialty and wait band only—no patient names or '
        'NHS numbers needed. Your master sheet has names in columns A–B.',
    day: day,
    choices: [
      _do(
        CleanListOp.removeIdentifiable,
        'Build totals, Paste Values into a brand-new workbook with no master sheet or pivot cache, and '
        'suppress very small counts',
      ),
      _do(CleanListOp.hideColumnsSend, 'Right-click columns A–B, choose Hide, and email the whole workbook'),
      _do(CleanListOp.pdfFullList, 'Export the entire named waiting list as a PDF and send that instead'),
    ],
    trace: 'Caldicott Principles 2 & 3; UK GDPR data minimisation',
  ),
  // 10. protect-master-file
  (r, p, day) => _step(
    r,
    id: 'unsafe-backup',
    kind: 'storage',
    about: 'Master list storage',
    text:
        'You want to finish cleaning the identifiable waiting list safely tomorrow without risking a '
        'lost file or breach.',
    day: day,
    choices: [
      _do(
        CleanListOp.saveApprovedShared,
        'Save it only in the approved, access-controlled trust shared folder and lock your screen',
      ),
      _do(CleanListOp.savePersonalUsb, 'Copy the spreadsheet onto your personal USB stick as a backup'),
      _do(CleanListOp.emailHomeBackup, 'Email the spreadsheet to your personal home email to work on later'),
    ],
    trace: 'Caldicott Principle 4; UK GDPR security',
  ),
  // 11. highlight-long-waits
  (r, p, day) => _step(
    r,
    id: 'highlight-breaches',
    kind: 'highlight',
    about: '18-week tracking',
    text:
        'Your team lead wants patients approaching or over 18 weeks (126 days) to stand out automatically '
        'as the waiting list updates each day.',
    day: day,
    choices: [
      _do(
        CleanListOp.useConditionalFormat,
        'Add a Conditional Formatting rule (paired with a text flag column) driven by weeks waited',
      ),
      _do(
        CleanListOp.deleteShortWaits,
        'Delete everyone under 16 weeks from the master list so only long waits show',
      ),
      _do(
        CleanListOp.colourByHand,
        'Highlight today\'s long waits in yellow by hand instead of adding a Conditional Formatting rule',
      ),
    ],
    trace: 'Microsoft Conditional formatting & accessible text labels',
  ),
  // 12. freeze-headers (fallback)
  (r, p, day) => _step(
    r,
    id: 'scrolling-headers',
    kind: 'general',
    about: 'Header row',
    text:
        'On a 200-row patient list, clerks keep mixing up "Referral date" and "Clinic date" once they '
        'scroll past row 30.',
    day: day,
    choices: [
      _do(
        CleanListOp.freezeHeaders,
        'Choose View > Freeze Panes > Freeze Top Row (or select A2 and choose Freeze Panes) so headings stay visible',
      ),
      _do(CleanListOp.repeatHeadersInRows, 'Paste a copy of the heading row every 25 rows inside the data'),
      _do(CleanListOp.removeHeaders, 'Delete row 1 so there is more space for patient names'),
    ],
    trace: 'Microsoft Freeze panes (single locked heading row)',
  ),
];

const _listNames = [
  'Orthopaedics waiting list',
  'Outpatient tracker',
  'Day-case booking list',
  'Follow-up backlog sheet',
];

const _issuesPerList = 3;

class CleanTheListGame extends PracticeGame {
  const CleanTheListGame();

  @override
  String get id => 'clean-the-list';

  @override
  String get title => 'Clean the list';

  @override
  String get about =>
      'Fix messy patient-list spreadsheets safely: sort, filter, validate, check formulas and protect '
      'confidential columns.';

  @override
  Set<String> get programs => const {
    'nhs administrator (band 2 to 4)',
    'data skills at work: excel, power bi and sql',
    'nhs referral to treatment (rtt) in depth',
  };

  @override
  PracticeModel get model => const CleanListModel();

  @override
  String get caseWord => 'list';

  @override
  String get casesWord => 'lists';

  @override
  String get ask => 'What do you do?';

  @override
  String get loseText => 'The waiting list or patient privacy was put at risk';

  @override
  int get practiceCases => 4;

  @override
  int get checkCases => 3;

  static const goal =
      'Clean each made-up waiting-list spreadsheet without scrambling rows, losing patients, corrupting '
      'totals or leaking confidential data. Excel best practice, RTT rules and UK GDPR decide every outcome.';

  @override
  PracticeScenario generate(int seed, {required int cases}) => _scenario(seed, cases);

  /// Every issue type (4 lists x 3 = 12 issues), for the rule check.
  PracticeScenario everyCase(int seed) => _scenario(seed, _issues.length ~/ _issuesPerList);

  PracticeScenario _scenario(int seed, int cases) {
    final r = SeededRandom(seed);
    final names = r.shuffled(practiceSurnames);
    final lists = r.shuffled(_listNames);
    final issues = r.shuffled(_issues);
    var n = 0, iIdx = 0;
    PracticePerson person() => practicePerson(r, names[n++ % names.length]);

    PracticeCase make(int i) {
      var day = _workday(addDays('2026-01-05', r.between(0, 270)));
      final steps = <PracticeStep>[];
      for (var k = 0; k < _issuesPerList; k++) {
        steps.add(issues[iIdx++ % issues.length](r, person(), day));
        day = _workday(addDays(day, r.between(1, 2)));
      }
      return PracticeCase(
        id: 'l${i + 1}',
        title: lists[i % lists.length],
        intro: 'Spot and fix each spreadsheet or coding issue safely.',
        steps: steps,
        end: addDays(day, 1),
      );
    }

    return PracticeScenario(
      game: id,
      title: title,
      goal: goal,
      seed: seed,
      rules: cleanListRules,
      fallback: cleanListFallback,
      cases: [for (var i = 0; i < cases; i++) make(i)],
      conditions: cleanListConditions,
      prompts: cleanListPrompts,
      notes:
          'All patients, trackers and lists are made up. At work, always use your trust\'s approved '
          'systems and local waiting-list validation guidance.',
    );
  }
}
