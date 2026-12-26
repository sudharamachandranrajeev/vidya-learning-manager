/// Data quality detective: the seventh practice game. Each case is a made-up
/// dataset or record extract with three data-quality decisions covering the
/// six core data quality dimensions (UK Government Data Quality Framework /
/// DAMA UK), safe Excel cleaning habits, Power Query repeatable workflows,
/// and expanding acronyms in patient-accessible records (NHS England's
/// High quality patient records guidance — CARAT).
///
/// Every choice across every step uses its own unique op constant so
/// outcome() always displays the exact choice picked after shuffling. Every
/// rule cites a verified source from Vidya's checked December 2026 course
/// modules. See Plans/2026-12-26-data-quality-detective-plan.md.
library;

import 'package:brahma_core/brahma_core.dart';

import 'clean_the_list.dart' show excelPivotUrl, excelValidationUrl;
import 'practice.dart';
import 'practice_people.dart';

// ---- verified source URLs ----

const dqFrameworkUrl =
    'https://www.gov.uk/government/publications/'
    'the-government-data-quality-framework/the-government-data-quality-framework';
const nhsDqmiUrl =
    'https://digital.nhs.uk/data-and-information/data-tools-and-services/data-services/data-quality';
const highQualityRecordsUrl = 'https://www.england.nhs.uk/long-read/high-quality-patient-records/';
const excelCleanTopTenUrl = 'https://support.microsoft.com/en-us/excel/top-ten-ways-to-clean-your-data';
const excelUniqueDuplicatesUrl =
    'https://support.microsoft.com/en-us/excel/get-started/'
    'filter-for-unique-values-or-remove-duplicate-values';
const excelTextToNumberUrl =
    'https://support.microsoft.com/en-us/excel/convert-numbers-stored-as-text-to-numbers-in-excel';
const excelPowerQueryUrl = 'https://support.microsoft.com/en-us/excel/about-power-query-in-excel';
const powerQueryLearnUrl = 'https://learn.microsoft.com/en-us/power-query/power-query-what-is-power-query';

/// All verified source URLs cited by this game.
const dataQualitySourceUrls = <String>{
  dqFrameworkUrl,
  nhsDqmiUrl,
  highQualityRecordsUrl,
  excelCleanTopTenUrl,
  excelUniqueDuplicatesUrl,
  excelTextToNumberUrl,
  excelPowerQueryUrl,
  powerQueryLearnUrl,
  excelValidationUrl,
  excelPivotUrl,
};

// ---- operations (every choice has its own unique op) ----

abstract final class DataQualityOp {
  // Lawful ops (12 distinct ops: 11 rules + 1 fallback).
  static const scoreCompleteness = 'score-completeness',
      checkAgainstSource = 'check-against-source',
      previewAndDedupCopy = 'preview-and-dedup-copy',
      fixInvalidAndValidate = 'fix-invalid-and-validate',
      flagLateAndUpdateSource = 'flag-late-and-update-source',
      reconcileContradiction = 'reconcile-contradiction',
      copyRawBeforeClean = 'copy-raw-before-clean',
      trimCleanProper = 'trim-clean-proper',
      convertTextToNumber = 'convert-text-to-number',
      buildPowerQuery = 'build-power-query',
      expandAcronymsInRecord = 'expand-acronyms-in-record',
      filterUniqueFirst = 'filter-unique-first';

  // Serious harms (trigger lose flags).
  static const deleteIncompleteRows = 'delete-incomplete-rows',
      treatValidAsAccurate = 'treat-valid-as-accurate',
      dedupOriginalNoBackup = 'dedup-original-no-backup',
      keepFutureDatesReport = 'keep-future-dates-report',
      publishStaleSnapshot = 'publish-stale-snapshot',
      deleteBothContradicting = 'delete-both-contradicting',
      cleanOriginalDirectly = 'clean-original-directly',
      replaceMismatchesUnknown = 'replace-mismatches-unknown',
      sumTextAsZeroPublish = 'sum-text-as-zero-publish',
      mixStaleMonthRows = 'mix-stale-month-rows',
      inventAcronymExpansion = 'invent-acronym-expansion',
      blindRemoveKeepFirst = 'blind-remove-keep-first';

  // Process errors (no lose flag -> partial match).
  static const ignoreBlanksInReport = 'ignore-blanks-in-report',
      reformatOnlyNoCheck = 'reformat-only-no-check',
      leaveDuplicatesCounted = 'leave-duplicates-counted',
      hideInvalidWithFilter = 'hide-invalid-with-filter',
      skipQualityNoteDate = 'skip-quality-note-date',
      pickFirstWithoutCheck = 'pick-first-without-check',
      copyHalfwayThrough = 'copy-halfway-through',
      trimOnlyIgnoreNbsp = 'trim-only-ignore-nbsp',
      leaveTextFlagged = 'leave-text-flagged',
      recleanByHandWeekly = 'reclean-by-hand-weekly',
      leaveUnexpandedAcronyms = 'leave-unexpanded-acronyms',
      sortAndEyeballOnly = 'sort-and-eyeball-only';
}

const _about = 'about:';

/// A data-quality session record: what was done for each check, as `{op, date}`.
class DataQualityModel extends PracticeModel {
  const DataQualityModel();

  static List<Map<String, Object?>> _log(PracticeState s) => [
    for (final e in s['log'] is List ? s['log'] as List : const [])
      if (e is Map) Map<String, Object?>.from(e),
  ];

  @override
  PracticeState initial() => const {'log': <Object>[]};

  /// Each dataset check stands on its own facts.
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
        case DataQualityOp.deleteIncompleteRows:
        case DataQualityOp.dedupOriginalNoBackup:
        case DataQualityOp.deleteBothContradicting:
        case DataQualityOp.cleanOriginalDirectly:
        case DataQualityOp.blindRemoveKeepFirst:
          flags.add('data-lost');
        case DataQualityOp.replaceMismatchesUnknown:
        case DataQualityOp.sumTextAsZeroPublish:
        case DataQualityOp.mixStaleMonthRows:
        case DataQualityOp.inventAcronymExpansion:
          flags.add('corrupted-data');
        case DataQualityOp.treatValidAsAccurate:
        case DataQualityOp.keepFutureDatesReport:
        case DataQualityOp.publishStaleSnapshot:
          flags.add('bad-decision');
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
    DataQualityOp.scoreCompleteness => 'Measured completeness and checked blanks back to source.',
    DataQualityOp.checkAgainstSource => 'Checked the date against the real record for accuracy.',
    DataQualityOp.previewAndDedupCopy => 'Scored uniqueness, backed up and previewed duplicates first.',
    DataQualityOp.fixInvalidAndValidate => 'Fixed invalid future dates and added validation rules.',
    DataQualityOp.flagLateAndUpdateSource => 'Flagged late updates and added a timeliness note.',
    DataQualityOp.reconcileContradiction => 'Investigated the contradiction against source records.',
    DataQualityOp.copyRawBeforeClean => 'Saved an untouched backup copy before cleaning.',
    DataQualityOp.trimCleanProper => 'Tidied spaces, nonprinting characters and case before matching.',
    DataQualityOp.convertTextToNumber => 'Converted text numbers with Convert to Number / VALUE.',
    DataQualityOp.buildPowerQuery => 'Built a repeatable Power Query with named Applied Steps.',
    DataQualityOp.expandAcronymsInRecord => 'Expanded unfamiliar acronyms clearly for readers.',
    DataQualityOp.filterUniqueFirst => 'Filtered for unique values to inspect before any removal.',
    DataQualityOp.deleteIncompleteRows => 'Deleted rows with blank priority instead of checking source.',
    DataQualityOp.treatValidAsAccurate =>
      'Kept the UK-misread 4 September date in the final record without checking reality.',
    DataQualityOp.dedupOriginalNoBackup => 'Ran Remove Duplicates directly on the only copy.',
    DataQualityOp.keepFutureDatesReport => 'Published impossible future dates inside wait-time stats.',
    DataQualityOp.publishStaleSnapshot => 'Published an out-of-date extract as live numbers.',
    DataQualityOp.deleteBothContradicting => 'Deleted both contradicting records without checking.',
    DataQualityOp.cleanOriginalDirectly => 'Overwrote the only raw extract while cleaning.',
    DataQualityOp.replaceMismatchesUnknown => 'Replaced mismatched names with Unknown.',
    DataQualityOp.sumTextAsZeroPublish => 'Published totals that silently skipped text numbers.',
    DataQualityOp.mixStaleMonthRows => 'Mixed stale rows from an earlier month into the export.',
    DataQualityOp.inventAcronymExpansion => 'Guessed an unfamiliar acronym meaning in the record.',
    DataQualityOp.blindRemoveKeepFirst => 'Used Remove Duplicates blindly without previewing first.',
    DataQualityOp.ignoreBlanksInReport => 'Left blank priorities unmentioned in the summary note.',
    DataQualityOp.reformatOnlyNoCheck =>
      'Reformatted the date on a draft sheet without confirming which month is real.',
    DataQualityOp.leaveDuplicatesCounted =>
      'Copied the data but kept 2 duplicates in a draft count with no uniqueness note.',
    DataQualityOp.hideInvalidWithFilter => 'Hid future dates temporarily without fixing the cause.',
    DataQualityOp.skipQualityNoteDate =>
      'Used the newer extract without noting the extract date or late-update breach.',
    DataQualityOp.pickFirstWithoutCheck =>
      'Noted the date clash in a comment but left both records unchecked with no follow-up.',
    DataQualityOp.copyHalfwayThrough => 'Made a backup only after editing several columns.',
    DataQualityOp.trimOnlyIgnoreNbsp => 'Used TRIM alone and missed non-breaking space characters.',
    DataQualityOp.leaveTextFlagged => 'Ignored green error triangles on text-stored amounts.',
    DataQualityOp.recleanByHandWeekly => 'Repeated the same manual edits by hand every week.',
    DataQualityOp.leaveUnexpandedAcronyms => 'Left unexplained shorthand in a patient-visible note.',
    DataQualityOp.sortAndEyeballOnly => 'Scrolled by eye instead of filtering unique values.',
    _ => 'No action recorded.',
  };
}

// ---- references ----

const _dqFrameworkRef = PracticeRef('GOV.UK: Government Data Quality Framework', dqFrameworkUrl);
const _dqmiRef = PracticeRef('NHS England Digital: Data quality & DQMI', nhsDqmiUrl);
const _hqRecordsRef = PracticeRef('NHS England: High quality patient records', highQualityRecordsUrl);
const _cleanTenRef = PracticeRef('Microsoft Support: Top ten ways to clean data', excelCleanTopTenUrl);
const _uniqueDupRef = PracticeRef('Microsoft Support: Unique values & duplicates', excelUniqueDuplicatesUrl);
const _textNumRef = PracticeRef('Microsoft Support: Convert text to numbers', excelTextToNumberUrl);
const _pqExcelRef = PracticeRef('Microsoft Support: About Power Query in Excel', excelPowerQueryUrl);
const _pqLearnRef = PracticeRef('Microsoft Learn: What Is Power Query?', powerQueryLearnUrl);
const _validationRef = PracticeRef('Microsoft Support: Apply data validation', excelValidationUrl);
const _pivotRef = PracticeRef('Microsoft Support: Create a PivotTable', excelPivotUrl);

// ---- rules ----

const dataQualityRules = <PracticeRule>[
  PracticeRule(
    id: 'dimension-completeness',
    label: 'Dimension 1',
    title: 'Measure completeness and follow up missing values—never drop rows',
    when: PracticeWhen(kinds: ['completeness']),
    op: DataQualityOp.scoreCompleteness,
    feedback:
        'Completeness describes the degree to which records are present (for example, 188 of 200 rows '
        'with a Priority = 94% complete). Complete is not the same as accurate. Follow up blanks at '
        'source and add a quality note—never delete incomplete rows from a tracker. In the NHS, the '
        'monthly Data Quality Maturity Index (DQMI) helps submitters monitor completeness and quality.',
    refs: [_dqFrameworkRef, _dqmiRef],
    trace: 'Government Data Quality Framework (completeness); DQMI',
  ),
  PracticeRule(
    id: 'dimension-accuracy',
    label: 'Dimension 2',
    title: 'Verify accuracy against reality—valid format does not mean accurate',
    when: PracticeWhen(kinds: ['accuracy']),
    op: DataQualityOp.checkAgainstSource,
    feedback:
        'Accuracy describes whether data matches reality. A date typed in US format (MM/DD/YYYY) can '
        'look valid yet be completely wrong in a UK record. Check against the original source document '
        'or patient confirmation before treating the value as accurate, and follow the local audit-trail '
        'process when correcting a patient record. NHS England\'s CARAT test checks whether records '
        'are Complete, Accurate, Relevant, Accessible and Timely.',
    refs: [_dqFrameworkRef, _hqRecordsRef],
    trace: 'Government Data Quality Framework (accuracy vs validity); CARAT',
  ),
  PracticeRule(
    id: 'dimension-uniqueness',
    label: 'Dimension 3',
    title: 'Check uniqueness and back up before removing duplicates',
    when: PracticeWhen(kinds: ['uniqueness']),
    op: DataQualityOp.previewAndDedupCopy,
    feedback:
        'Uniqueness describes the degree to which there is no duplication (for example, 198 real '
        'referrals in 200 rows = 99% unique). Because Data > Data Tools > Remove Duplicates deletes '
        'rows permanently and keeps only the first occurrence, always copy the original range first and '
        'preview duplicates before removing any.',
    refs: [_dqFrameworkRef, _uniqueDupRef],
    trace: 'Government Data Quality Framework (uniqueness); Microsoft Remove Duplicates',
  ),
  PracticeRule(
    id: 'dimension-validity',
    label: 'Dimension 4',
    title: 'Fix invalid values and enforce expected formats with validation',
    when: PracticeWhen(kinds: ['validity']),
    op: DataQualityOp.fixInvalidAndValidate,
    feedback:
        'Validity describes whether data is in the range and format expected (for example, a referral '
        'date must not be in the future). Correct invalid entries from source and add Excel Data '
        'Validation rules (List, Date, Whole Number; Stop alert blocks invalid manual typing, though '
        'not pasted or imported values) so future errors are caught early.',
    refs: [_dqFrameworkRef, _validationRef],
    trace: 'Government Data Quality Framework (validity); Excel Data Validation',
  ),
  PracticeRule(
    id: 'dimension-timeliness',
    label: 'Dimension 5',
    title: 'Check timeliness against agreed rules and note stale snapshots',
    when: PracticeWhen(kinds: ['timeliness']),
    op: DataQualityOp.flagLateAndUpdateSource,
    feedback:
        'Timeliness describes whether data accurately reflects its period and is up to date (for '
        'example, updating within 2 working days). Never publish an old extract as today\'s live '
        'position. Update records promptly after each interaction and state the extract date and any '
        'timeliness breach in your quality note.',
    refs: [_dqFrameworkRef, _hqRecordsRef],
    trace: 'Government Data Quality Framework (timeliness); CARAT',
  ),
  PracticeRule(
    id: 'dimension-consistency',
    label: 'Dimension 6',
    title: 'Reconcile contradicting values against source—never delete both',
    when: PracticeWhen(kinds: ['consistency']),
    op: DataQualityOp.reconcileContradiction,
    feedback:
        'Consistency describes the degree to which values for the same person or item do not contradict '
        'each other (for example, a parent\'s date of birth cannot be after their child\'s). Check '
        'source records to confirm which value is right before updating with an audit trail.',
    refs: [_dqFrameworkRef, _hqRecordsRef],
    trace: 'Government Data Quality Framework (consistency example); audit trail',
  ),
  PracticeRule(
    id: 'backup-before-cleaning',
    label: 'Cleaning 1',
    title: 'Save a backup copy of the original extract before cleaning',
    when: PracticeWhen(kinds: ['backup']),
    op: DataQualityOp.copyRawBeforeClean,
    feedback:
        'Microsoft\'s basic data-cleaning steps begin by importing the data and keeping a backup copy of '
        'the original data in a separate workbook. Leave the raw export untouched and clean a working '
        'copy so you can always check before-and-after counts or recover from a mistake.',
    refs: [_cleanTenRef],
    trace: 'Microsoft Top ten ways to clean data (step 2: backup copy)',
  ),
  PracticeRule(
    id: 'trim-and-clean-text',
    label: 'Cleaning 2',
    title: 'Use TRIM, CLEAN, SUBSTITUTE and PROPER before matching duplicates',
    when: PracticeWhen(kinds: ['text-clean']),
    op: DataQualityOp.trimCleanProper,
    feedback:
        'Excel compares what appears in the cell when checking duplicates, so extra spaces (ASCII 32 '
        'or web non-breaking space 160) and nonprinting characters (0–31) hide matches. Remove Duplicates '
        'in Excel is case-insensitive, but PROPER keeps casing consistent (and matters in case-sensitive '
        'tools like Power Query or SQL). Check short forms like "NHS" or "Ltd" before deduplicating.',
    refs: [_cleanTenRef, _uniqueDupRef],
    trace: 'Microsoft Top ten ways to clean data & Filter/Remove Duplicates',
  ),
  PracticeRule(
    id: 'numbers-stored-as-text',
    label: 'Cleaning 3',
    title: 'Convert numbers stored as text before summing or pivoting',
    when: PracticeWhen(kinds: ['text-numbers']),
    op: DataQualityOp.convertTextToNumber,
    feedback:
        'Numbers stored as text (like \'1200) can cause unexpected results—PivotTables default to Count '
        'instead of Sum, and Sum formulas skip text values silently. Select the cells and use the error '
        'indicator (Alt+Shift+F10) > Convert to Number, or use VALUE, before sharing any totals.',
    refs: [_textNumRef, _pivotRef],
    trace: 'Microsoft Convert numbers stored as text (Alt+Shift+F10 / VALUE) & PivotTables',
  ),
  PracticeRule(
    id: 'power-query-repeatable',
    label: 'Automation 1',
    title: 'Use Power Query for repeatable weekly cleaning without altering source',
    when: PracticeWhen(kinds: ['power-query']),
    op: DataQualityOp.buildPowerQuery,
    feedback:
        'Power Query (Get & Transform in Excel, also in Power BI Desktop) records each transformation as '
        'an Applied Step—leaving the original source unchanged—and creates the M code automatically. '
        'Use Append to stack weekly files with the same columns, Merge to join lookup columns, and '
        'Refresh to rerun every step cleanly. (Not supported on Excel 2016/2019 for Mac.)',
    refs: [_pqExcelRef, _pqLearnRef],
    trace: 'Microsoft About Power Query & What Is Power Query (4 phases, Applied Steps)',
  ),
  PracticeRule(
    id: 'expand-record-acronyms',
    label: 'Records 1',
    title: 'Expand unfamiliar acronyms in records patients may read',
    when: PracticeWhen(kinds: ['acronyms']),
    op: DataQualityOp.expandAcronymsInRecord,
    feedback:
        'NHS England\'s High quality patient records guidance warns against unexpanded acronyms, '
        'especially because patients increasingly access their own health records. Spell out terms '
        'using confirmed definitions or ask the author—never guess what an abbreviation means.',
    refs: [_hqRecordsRef],
    trace: 'NHS England High quality patient records (unexpanded acronyms)',
  ),
];

/// Fallback rule: filter for unique values to preview before removing duplicates.
const dataQualityFallback = PracticeRule(
  id: 'filter-unique-preview',
  label: 'Duplicates',
  title: 'Filter for unique values to preview before deleting duplicates',
  when: PracticeWhen(),
  op: DataQualityOp.filterUniqueFirst,
  feedback:
      'Filtering for unique values hides duplicate rows temporarily without deleting them, whereas '
      'Remove Duplicates deletes duplicates permanently (keeping only the first occurrence). Always '
      'filter or conditionally format first to confirm the matches you expect.',
  refs: [_uniqueDupRef],
  trace: 'Microsoft Filter for unique values vs Remove Duplicates',
);

const dataQualityConditions = <PracticeCondition>[
  PracticeCondition(
    result: 'lose',
    test: 'any-flag',
    flag: 'data-lost',
    text: 'Original data or active rows were permanently deleted or overwritten.',
  ),
  PracticeCondition(
    result: 'lose',
    test: 'any-flag',
    flag: 'corrupted-data',
    text: 'Values, totals or record text were silently corrupted.',
  ),
  PracticeCondition(
    result: 'lose',
    test: 'any-flag',
    flag: 'bad-decision',
    text: 'Out-of-date, invalid or inaccurate data was published as reliable.',
  ),
  PracticeCondition(
    result: 'win',
    test: 'all-match',
    text: 'Every data-quality issue was diagnosed and handled safely.',
  ),
  PracticeCondition(
    result: 'partial',
    test: 'always',
    text: 'Some data-quality steps differed from the rules.',
  ),
];

const dataQualityPrompts = [
  'Which of the six data quality dimensions is easiest to overlook on a tidy-looking spreadsheet?',
  'Which repeated export in your work would save the most time as a Power Query?',
  'How would you explain the difference between valid data and accurate data to a colleague?',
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

/// All 12 data-quality checks: 11 rules plus the filter-unique fallback.
final _issues = <_IssueMaker>[
  // 1. dimension-completeness
  (r, p, day) => _step(
    r,
    id: 'dq-completeness',
    kind: 'completeness',
    about: 'Referral tracker',
    text:
        'A 200-row made-up referral tracker has 188 rows with a Priority value and 12 blanks. Your '
        'manager wants a monthly priority summary today.',
    day: day,
    choices: [
      _do(
        DataQualityOp.scoreCompleteness,
        'Report 94% completeness, check the 12 blanks back to source and add a quality note',
      ),
      _do(DataQualityOp.deleteIncompleteRows, 'Delete the 12 blank rows from the tracker so it hits 100%'),
      _do(
        DataQualityOp.ignoreBlanksInReport,
        'Leave the blanks unmentioned in the summary note with no quality score',
      ),
    ],
    trace: 'Completeness = 188/200 (94%); never drop missing rows',
  ),
  // 2. dimension-accuracy
  (r, p, day) => _step(
    r,
    id: 'dq-accuracy',
    kind: 'accuracy',
    about: p.name,
    text:
        '${p.name}\'s date of birth imported from a form as "04/09/1982", which passes Excel\'s date '
        'check—but you suspect the form used US order (MM/DD/YYYY) for 9 April 1982.',
    day: day,
    choices: [
      _do(
        DataQualityOp.checkAgainstSource,
        'Check the real date against the source record or confirmation before relying on it',
      ),
      _do(
        DataQualityOp.treatValidAsAccurate,
        'Keep 4 September 1982 in the final record because Excel accepted the format as valid',
      ),
      _do(
        DataQualityOp.reformatOnlyNoCheck,
        'Change the display format on a draft sheet without confirming which month is real',
      ),
    ],
    trace: 'Valid format != accurate value (DQ framework example)',
  ),
  // 3. dimension-uniqueness
  (r, p, day) => _step(
    r,
    id: 'dq-uniqueness',
    kind: 'uniqueness',
    about: 'Referral list',
    text:
        'A 200-row referral extract has 198 unique referral IDs (2 IDs appear twice). You need clean '
        'counts for the weekly report.',
    day: day,
    choices: [
      _do(
        DataQualityOp.previewAndDedupCopy,
        'Score 99% uniqueness, copy the data to a backup sheet and preview the 2 pairs before removing',
      ),
      _do(
        DataQualityOp.dedupOriginalNoBackup,
        'Run Data > Remove Duplicates straight on the only original sheet without previewing',
      ),
      _do(
        DataQualityOp.leaveDuplicatesCounted,
        'Copy the data to a backup sheet, but leave 2 duplicates in a draft count with no uniqueness note',
      ),
    ],
    trace: 'Uniqueness = 198/200 (99%); backup & preview before Remove Duplicates',
  ),
  // 4. dimension-validity
  (r, p, day) => _step(
    r,
    id: 'dq-validity',
    kind: 'validity',
    about: 'Referral dates',
    text:
        'Five rows in the ReferralDate column show dates 6 months in the future, clearly failing your '
        'range check on a waiting-list report.',
    day: day,
    choices: [
      _do(
        DataQualityOp.fixInvalidAndValidate,
        'Check and correct the 5 dates from source, then add a Date Data Validation rule to prevent repeats',
      ),
      _do(
        DataQualityOp.keepFutureDatesReport,
        'Leave the 5 future dates in the published average wait-time calculation',
      ),
      _do(
        DataQualityOp.hideInvalidWithFilter,
        'Hide the 5 rows with a filter (plain AVERAGE still includes them) and leave the dates invalid',
      ),
    ],
    trace: 'Validity: expected range/format + Data Validation prevention',
  ),
  // 5. dimension-timeliness
  (r, p, day) => _step(
    r,
    id: 'dq-timeliness',
    kind: 'timeliness',
    about: 'Outcome updates',
    text:
        'Your team agreed outcomes must be updated within 2 working days. Twelve rows are 3 days late, '
        'and a director asks for "today\'s live position", and the file you have open is last week\'s export.',
    day: day,
    choices: [
      _do(
        DataQualityOp.flagLateAndUpdateSource,
        'Pull the latest extract, update late rows in the source system and note the date and breach',
      ),
      _do(
        DataQualityOp.publishStaleSnapshot,
        'Email last week\'s export labelled "Today\'s live position" without checking for updates',
      ),
      _do(
        DataQualityOp.skipQualityNoteDate,
        'Use the newer extract but omit the extract date and late-update note',
      ),
    ],
    trace: 'Timeliness rule breach (3 days vs 2-day agreement)',
  ),
  // 6. dimension-consistency
  (r, p, day) => _step(
    r,
    id: 'dq-consistency',
    kind: 'consistency',
    about: 'Family record',
    text:
        'In a made-up test dataset, a mother\'s date of birth is listed as 2008 while her child\'s date '
        'of birth is listed as 2006—a direct contradiction.',
    day: day,
    choices: [
      _do(
        DataQualityOp.reconcileContradiction,
        'Flag the consistency error and check source records to verify which date is true',
      ),
      _do(
        DataQualityOp.deleteBothContradicting,
        'Delete both records from the dataset so no contradiction remains',
      ),
      _do(
        DataQualityOp.pickFirstWithoutCheck,
        'Add a comment noting the date clash, then leave both records unchecked with no follow-up',
      ),
    ],
    trace: 'Consistency: contradicting values for the same entity',
  ),
  // 7. backup-before-cleaning
  (r, p, day) => _step(
    r,
    id: 'dq-backup',
    kind: 'backup',
    about: 'Supplier export',
    text:
        'You download a messy 1,200-row made-up supplier spend CSV export and are ready to run Find & '
        'Replace, formulas and duplicate removal.',
    day: day,
    choices: [
      _do(
        DataQualityOp.copyRawBeforeClean,
        'Save an untouched backup copy in a separate workbook first, then clean a working copy',
      ),
      _do(
        DataQualityOp.cleanOriginalDirectly,
        'Start editing and overwriting the only downloaded raw file directly',
      ),
      _do(
        DataQualityOp.copyHalfwayThrough,
        'Do Find & Replace first, then save a backup copy halfway through',
      ),
    ],
    trace: 'Microsoft basic cleaning step 2: backup copy first',
  ),
  // 8. trim-and-clean-text
  (r, p, day) => _step(
    r,
    id: 'dq-text-clean',
    kind: 'text-clean',
    about: 'Supplier names',
    text:
        'A supplier list copied from a web page has "northfield office supplies  ", "NORTHFIELD OFFICE '
        'SUPPLIES" and hidden non-breaking spaces (value 160), so duplicate checks miss them.',
    day: day,
    choices: [
      _do(
        DataQualityOp.trimCleanProper,
        'Use SUBSTITUTE(B2,CHAR(160),CHAR(32)), TRIM, CLEAN and PROPER in a helper column, then paste values',
      ),
      _do(
        DataQualityOp.replaceMismatchesUnknown,
        'Replace every supplier name with odd spacing as "Unknown" to make the column neat',
      ),
      _do(
        DataQualityOp.trimOnlyIgnoreNbsp,
        'Run TRIM alone and ignore non-breaking (value 160) spaces and case differences',
      ),
    ],
    trace: 'TRIM/CLEAN/SUBSTITUTE/PROPER before duplicate matching',
  ),
  // 9. numbers-stored-as-text
  (r, p, day) => _step(
    r,
    id: 'dq-text-numbers',
    kind: 'text-numbers',
    about: 'Spend amounts',
    text:
        'Invoice INV-2202 shows Amount as "\'1200" with a green triangle. Your PivotTable defaults to '
        'Count instead of Sum, and when switched to Sum it skips "\'1200" so spend looks £1,200 too low.',
    day: day,
    choices: [
      _do(
        DataQualityOp.convertTextToNumber,
        'Select the cells, use Convert to Number (Alt+Shift+F10) or VALUE, and refresh the PivotTable',
      ),
      _do(
        DataQualityOp.sumTextAsZeroPublish,
        'Publish the PivotTable total that leaves out the £1,200 text cell',
      ),
      _do(
        DataQualityOp.leaveTextFlagged,
        'Dismiss the green error triangle without converting the text to a number',
      ),
    ],
    trace: 'Convert numbers stored as text (Alt+Shift+F10 / VALUE)',
  ),
  // 10. power-query-repeatable
  (r, p, day) => _step(
    r,
    id: 'dq-power-query',
    kind: 'power-query',
    about: 'Weekly slot files',
    text:
        'Every Monday a booking system exports a new CSV with the same columns (WeekStart, Clinic, '
        'SlotsAvailable, SlotsUsed) needing the same trim, type and append steps.',
    day: day,
    choices: [
      _do(
        DataQualityOp.buildPowerQuery,
        'Build a Power Query with named Applied Steps (source stays unchanged), Append and Refresh weekly',
      ),
      _do(
        DataQualityOp.mixStaleMonthRows,
        'Copy last month\'s rows on top of this week\'s sheet without tracking duplicates',
      ),
      _do(
        DataQualityOp.recleanByHandWeekly,
        'Repeat every manual Find & Replace, trim and copy-paste by hand every Monday',
      ),
    ],
    trace: 'Power Query 4 phases, Applied Steps, Append & Refresh',
  ),
  // 11. expand-record-acronyms
  (r, p, day) => _step(
    r,
    id: 'dq-acronyms',
    kind: 'acronyms',
    about: 'Template note',
    text:
        'You are drafting a template note that patients can read online. It contains three shorthand '
        'acronyms from an old ward sheet, and one abbreviation is unfamiliar to you.',
    day: day,
    choices: [
      _do(
        DataQualityOp.expandAcronymsInRecord,
        'Confirm the real meanings with the clinical author and spell every acronym out in full',
      ),
      _do(
        DataQualityOp.inventAcronymExpansion,
        'Guess what the unfamiliar acronym stands for and type your guess into the template',
      ),
      _do(
        DataQualityOp.leaveUnexpandedAcronyms,
        'Leave the shorthand as-is because internal staff usually know what it means',
      ),
    ],
    trace: 'NHS England: avoid unexpanded acronyms in patient-accessible records',
  ),
  // 12. filter-unique-preview (fallback)
  (r, p, day) => _step(
    r,
    id: 'dq-filter-unique',
    kind: 'general',
    about: 'Duplicate preview',
    text:
        'Before deciding whether repeated invoice references in a 600-row copy are true errors, you '
        'want to inspect them safely without deleting anything yet.',
    day: day,
    choices: [
      _do(
        DataQualityOp.filterUniqueFirst,
        'Highlight duplicates with conditional formatting (or filter for unique values) before deleting',
      ),
      _do(
        DataQualityOp.blindRemoveKeepFirst,
        'Click Remove Duplicates straight away so Excel deletes extras and keeps the first row',
      ),
      _do(
        DataQualityOp.sortAndEyeballOnly,
        'Scroll through all 600 rows by eye without turning on a filter or highlight rule',
      ),
    ],
    trace: 'Filter unique values hides temporarily vs Remove Duplicates deletes',
  ),
];

const _datasetNames = [
  'Supplier spend extract',
  'Referral quality audit',
  'Weekly clinic slot files',
  'Patient record sample',
];

const _issuesPerDataset = 3;

class DataQualityDetectiveGame extends PracticeGame {
  const DataQualityDetectiveGame();

  @override
  String get id => 'data-quality-detective';

  @override
  String get title => 'Data quality detective';

  @override
  String get about =>
      'Spot and fix data quality issues across the six dimensions, clean exports safely and automate '
      'repeats with Power Query.';

  @override
  Set<String> get programs => const {
    'data skills at work: excel, power bi and sql',
    'nhs and hsc digital roles',
    'epr systems and becoming a digital trainer',
  };

  @override
  PracticeModel get model => const DataQualityModel();

  @override
  String get caseWord => 'dataset';

  @override
  String get casesWord => 'datasets';

  @override
  String get ask => 'What do you do?';

  @override
  String get loseText => 'Data was lost, corrupted or used out of date';

  @override
  int get practiceCases => 4;

  @override
  int get checkCases => 3;

  static const goal =
      'Diagnose and fix each made-up dataset without losing source rows, corrupting values or '
      'publishing out-of-date numbers. The UK Government Data Quality Framework, NHS England '
      'guidance and Microsoft cleaning best practice decide every outcome.';

  @override
  PracticeScenario generate(int seed, {required int cases}) => _scenario(seed, cases);

  /// Every issue type (4 datasets x 3 = 12 issues), for the rule check.
  PracticeScenario everyCase(int seed) => _scenario(seed, _issues.length ~/ _issuesPerDataset);

  PracticeScenario _scenario(int seed, int cases) {
    final r = SeededRandom(seed);
    final names = r.shuffled(practiceSurnames);
    final datasets = r.shuffled(_datasetNames);
    final issues = r.shuffled(_issues);
    var n = 0, iIdx = 0;
    PracticePerson person() => practicePerson(r, names[n++ % names.length]);

    PracticeCase make(int i) {
      var day = _workday(addDays('2026-01-05', r.between(0, 270)));
      final steps = <PracticeStep>[];
      for (var k = 0; k < _issuesPerDataset; k++) {
        steps.add(issues[iIdx++ % issues.length](r, person(), day));
        day = _workday(addDays(day, r.between(1, 2)));
      }
      return PracticeCase(
        id: 'd${i + 1}',
        title: datasets[i % datasets.length],
        intro: 'Check the dataset carefully and pick the safe data-quality action.',
        steps: steps,
        end: addDays(day, 1),
      );
    }

    return PracticeScenario(
      game: id,
      title: title,
      goal: goal,
      seed: seed,
      rules: dataQualityRules,
      fallback: dataQualityFallback,
      cases: [for (var i = 0; i < cases; i++) make(i)],
      conditions: dataQualityConditions,
      prompts: dataQualityPrompts,
      notes:
          'All datasets, invoices, records and people are made up. At work, always keep raw exports '
          'untouched and follow your organisation\'s data quality and IG policies.',
    );
  }
}
