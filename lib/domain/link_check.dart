/// The monthly link check: Vidya opens each course reference's link,
/// politely, one after another, and keeps on this device the day it last
/// answered with a page and that page's title. A link that fails twice in a
/// row is marked dead; one whose page title no longer matches is marked
/// changed. Nothing is sent anywhere but the request for the page itself.
library;

import 'dart:convert';

import 'package:brahma_core/brahma_core.dart' show niceDate;
import 'package:drift/drift.dart';

import 'book.dart';
import 'lesson.dart' show isLibrarySource;
import 'readiness.dart' show daysBetween;
import 'resources.dart' show PoliteLimiter;
import 'study_items.dart';

/// Device-only: the state of each link checked, as JSON (url to state).
const linkStatesKey = 'vidya.links';

/// Device-only: the day the last full check finished.
const linkCheckLastKey = 'vidya.links.last';

/// Device-only: 'off' stops the monthly check (on by default).
const linkCheckOnKey = 'vidya.links.on';

/// Days between full checks.
const linkCheckDays = 30;

/// Failures in a row that mark a link dead.
const deadAfter = 2;

/// What the last checks found for one link.
class LinkState {
  const LinkState({this.ok = '', this.tried = '', this.title = '', this.fails = 0, this.changed = false});

  /// The day the link last answered with a page ('' when never).
  final String ok;

  /// The day it was last tried.
  final String tried;

  /// The page title it last answered with.
  final String title;

  /// Failures in a row.
  final int fails;

  /// Whether the page's title no longer matches the reference's title.
  final bool changed;

  bool get dead => fails >= deadAfter;

  static LinkState fromJson(Object? j) => j is Map
      ? LinkState(
          ok: '${j['ok'] ?? ''}',
          tried: '${j['tried'] ?? ''}',
          title: '${j['title'] ?? ''}',
          fails: j['fails'] is num ? (j['fails'] as num).toInt() : 0,
          changed: j['changed'] == true,
        )
      : const LinkState();

  Map<String, Object> toJson() => {
    if (ok.isNotEmpty) 'ok': ok,
    if (tried.isNotEmpty) 'tried': tried,
    if (title.isNotEmpty) 'title': title,
    if (fails > 0) 'fails': fails,
    if (changed) 'changed': true,
  };
}

Map<String, LinkState> decodeLinkStates(String s) {
  if (s.isEmpty) return {};
  try {
    final j = jsonDecode(s);
    if (j is! Map) return {};
    return {for (final e in j.entries) '${e.key}': LinkState.fromJson(e.value)};
  } on FormatException {
    return {};
  }
}

String encodeLinkStates(Map<String, LinkState> m) =>
    jsonEncode({for (final e in m.entries) e.key: e.value.toJson()});

/// Whether a full check is due: never run, or [linkCheckDays] since.
bool linkCheckDue(String last, String today) => last.isEmpty || daysBetween(last, today) >= linkCheckDays;

List<String> _words(String s) => [
  for (final w in s.toLowerCase().split(RegExp(r'[^a-z0-9]+')))
    if (w.length > 2) w,
];

/// Whether a page titled [got] is the reference titled [expected]: one
/// holds the other, or most of the reference's words are in the page's
/// title (sites add their name, or shorten).
bool titleMatches(String expected, String got) {
  final e = _words(expected), g = _words(got).toSet();
  if (e.isEmpty || g.isEmpty) return false;
  final a = e.join(' '), b = _words(got).join(' ');
  if (a.contains(b) || b.contains(a)) return true;
  return e.where(g.contains).length / e.length >= 0.6;
}

/// What a reference's link check says, for its item, in order of weight.
enum LinkVerdict {
  dead('Link not working'),
  changed('Page changed: check it'),
  checked('Checked'),
  unchecked('UNVERIFIED: link not checked yet');

  const LinkVerdict(this.label);
  final String label;
}

/// The verdict for an item with [url], from this device's [states] and the
/// day the plan says it was [planChecked] (''), with the day it rests on.
({LinkVerdict verdict, String day}) linkVerdict(
  String url,
  Map<String, LinkState> states,
  String planChecked,
) {
  final s = states[url];
  if (s != null && s.dead) return (verdict: LinkVerdict.dead, day: s.tried);
  if (s != null && s.changed) return (verdict: LinkVerdict.changed, day: s.tried);
  final ok = s?.ok ?? '';
  final day = ok.compareTo(planChecked) > 0 ? ok : planChecked;
  return day.isEmpty ? (verdict: LinkVerdict.unchecked, day: '') : (verdict: LinkVerdict.checked, day: day);
}

/// How a full check went.
typedef LinkCheckResult = ({int checked, int dead, int changed});

/// Reads the title of a page, throwing when it cannot be reached.
typedef TitleReader = Future<String> Function(String url);

extension LinkCheckBook on LearningBook {
  Future<Map<String, LinkState>> linkStates() async =>
      decodeLinkStates(await db.localSetting(linkStatesKey) ?? '');

  Future<bool> linkCheckOn() async => await db.localSetting(linkCheckOnKey) != 'off';

  Future<void> setLinkCheckOn(bool on) => db.setLocalSetting(linkCheckOnKey, on ? 'on' : 'off');

  Future<String> lastLinkCheck() async => await db.localSetting(linkCheckLastKey) ?? '';

  /// Every web link the courses' study items hold (in use, not deleted),
  /// each once, with the title of the first item that has it.
  Future<Map<String, String>> courseLinks() async {
    final out = <String, String>{};
    for (final i
        in await (db.select(db.learnItems)
              ..where((i) => i.deleted.not() & i.retired.equals('') & i.url.isNotValue(''))
              ..orderBy([(i) => OrderingTerm.asc(i.topicId), (i) => OrderingTerm.asc(i.ord)]))
            .get()) {
      final u = Uri.tryParse(i.url.trim());
      if (u == null || !(u.scheme == 'https' || u.scheme == 'http')) continue;
      if (isJobAdvert(i.url)) continue;
      out.putIfAbsent(i.url, () => i.title);
    }
    return out;
  }

  /// Checks every course link, one at a time through [limiter], and saves
  /// what each answered as it goes (a check cut short keeps what it did).
  Future<LinkCheckResult> checkLinks(
    TitleReader read, {
    required String today,
    PoliteLimiter? limiter,
    void Function(int done, int total)? onProgress,
  }) async {
    final gate = limiter ?? PoliteLimiter(minGap: const Duration(seconds: 1));
    final links = await courseLinks();
    final states = await linkStates();
    var done = 0, dead = 0, changed = 0;
    onProgress?.call(0, links.length);
    for (final MapEntry(key: url, value: title) in links.entries) {
      await gate.wait();
      final was = states[url] ?? const LinkState();
      try {
        final got = await read(url);
        final moved = got.isNotEmpty && !titleMatches(title, got);
        states[url] = LinkState(ok: today, tried: today, title: got, changed: moved);
        if (moved) changed++;
      } on Object {
        final next = LinkState(ok: was.ok, tried: today, title: was.title, fails: was.fails + 1);
        states[url] = next;
        if (next.dead) dead++;
      }
      await db.setLocalSetting(linkStatesKey, encodeLinkStates(states));
      onProgress?.call(++done, links.length);
    }
    await db.setLocalSetting(linkCheckLastKey, today);
    return (checked: done, dead: dead, changed: changed);
  }
}

/// The line a plan's reference shows under its title: whether its site is
/// in the checked library, and what the link checks found.
String referenceLine(String url, Map<String, LinkState> states, Map<String, Object?> content) {
  final planChecked = content['checked'] is String ? content['checked'] as String : '';
  final (:verdict, :day) = linkVerdict(url, states, planChecked);
  return [
    if (!isLibrarySource(url)) 'Unchecked source',
    switch (verdict) {
      LinkVerdict.checked => 'Link checked ${niceDate(day)}',
      LinkVerdict.unchecked => verdict.label,
      _ => '${verdict.label} (${niceDate(day)})',
    },
  ].join(' · ');
}
