/// The weekly refresh: looks in the free catalogues for courses and books
/// like the learner's, for the For you page.
///
/// What leaves the device is one of the fixed phrases in [searchWords] and
/// nothing else. A course the learner made up stands for the built-in course
/// most like it, so its own title is never sent. Microsoft gets no words at
/// all: its whole catalogue is fetched and searched here.
///
/// What is found, the switch and the dates stay on this device.
library;

import 'dart:convert';

import 'book.dart';
import 'built_in.dart';
import 'catalogue.dart';
import 'for_you.dart';
import 'readiness.dart' show daysBetween;
import 'resources.dart';

/// Device-only: what the last refresh found, as JSON.
const webCoursesKey = 'vidya.web';

/// Device-only: 'off' stops the refresh (on by default).
const webRefreshOnKey = 'vidya.web.on';

/// Device-only: the day of the last refresh that got an answer.
const webRefreshLastKey = 'vidya.web.last';

/// Device-only: the day of the last try, so a failing one waits a day.
const webRefreshTriedKey = 'vidya.web.tried';

const webRefreshDays = 7;

/// Subjects looked up in one refresh.
const webSubjects = 6;

/// Kept from one catalogue for one subject.
const _perSubject = 3;

/// Older books are left out: rules, prices and software move on.
const _bookYears = 15;

/// What is searched for each built-in course: the only words ever sent.
const searchWords = <String, String>{
  'NHS administrator (Band 2 to 4)': 'healthcare administration',
  'NHS and HSC digital roles': 'digital health',
  'NHS leadership': 'healthcare leadership',
  'NHS referral to treatment (RTT) in depth': 'healthcare operations',
  "Service users' rights and care": 'patient care',
  'NHS interview skills': 'job interview',
  'Project coordinator and administrator': 'project management',
  'PRINCE2 and project qualifications': 'project planning',
  'The UK driving test': 'road safety',
  'Data protection, information governance and cyber awareness': 'data protection',
  'Data skills at work: Excel, Power BI and SQL': 'power bi',
  'AI at work, safely': 'responsible ai',
  'Quality improvement and Lean': 'quality improvement',
  'IT service management and business analysis': 'business analysis',
  'ERP and procurement': 'procurement',
  'Corporate essentials and workplace awareness': 'workplace diversity',
  'Future-proof career roadmap': 'career planning',
  'Medical terminology and clinical coding': 'medical terminology',
  'Team leader and line manager': 'team leadership',
  'Workflow automation with Power Automate': 'power automate',
  'EPR systems and becoming a digital trainer': 'electronic health records',
  'Conscious decision-making at work': 'decision making',
  'Reading where money and jobs are going': 'labour economics',
  'Working alongside AI agents and new systems': 'ai agents',
  'Confidence, presence and influence': 'public speaking',
  'Thriving in different workplaces': 'organizational behavior',
  'Finance basics for budget holders': 'accounting',
  'Networking and personal brand': 'professional networking',
  'Working in Germany': 'german culture',
  'German for work: first steps': 'german language',
};

/// A course or book the refresh found.
class WebCourse {
  const WebCourse({
    required this.catalogue,
    required this.title,
    required this.url,
    required this.source,
    required this.access,
    required this.about,
    required this.subject,
  });

  WebCourse.of(Resource r, BuiltInCourse subject)
    : this(
        catalogue: r.catalogue,
        title: r.title,
        url: r.url,
        source: r.source,
        access: r.access,
        about: [
          if (r.kind.isNotEmpty) r.kind,
          if (r.author.isNotEmpty) r.author,
          if (r.level.isNotEmpty) r.level,
          if (r.minutes > 0) '${r.minutes} min' else if (r.length.isNotEmpty) r.length,
        ].join(' · '),
        subject: subject.title,
      );

  /// The id of the catalogue it came from.
  final String catalogue;
  final String title, url, source;
  final Access access;

  /// What it is, by whom and how long.
  final String about;

  /// The title of the built-in course it was looked up for.
  final String subject;

  static WebCourse? fromJson(Object? j) {
    if (j is! Map || !_isWeb('${j['url']}')) return null;
    return WebCourse(
      catalogue: '${j['catalogue']}',
      title: '${j['title']}',
      url: '${j['url']}',
      source: '${j['source']}',
      access: Access.of('${j['access']}'),
      about: '${j['about']}',
      subject: '${j['subject']}',
    );
  }

  Map<String, String> toJson() => {
    'catalogue': catalogue,
    'title': title,
    'url': url,
    'source': source,
    'access': access.key,
    'about': about,
    'subject': subject,
  };

  /// As a course For you may pick; null when its subject has left the app.
  Candidate? get candidate {
    final of = builtInCourses.where((b) => b.title == subject).firstOrNull;
    if (of == null) return null;
    return Candidate(
      id: 'pick.web.$url',
      title: title,
      about: about,
      category: of.category,
      words: subjectWords(title),
      related: {subject},
      source: '$source, ${access.label.toLowerCase()}',
      url: url,
    );
  }
}

bool _isWeb(String url) {
  final u = Uri.tryParse(url);
  return u != null && u.scheme == 'https' && u.host.isNotEmpty;
}

/// Whether [r] is worth suggesting for [query]: a course or a fairly recent
/// book, not paid, and about the subject.
bool _fits(Resource r, String query, int year) {
  if (r.access == Access.paid || r.access == Access.unknown || !_isWeb(r.url)) return false;
  if (r.type == 'book') {
    final published = int.tryParse(RegExp(r'\d{4}$').firstMatch(r.kind)?[0] ?? '');
    if (published == null || year - published > _bookYears) return false;
  } else if (r.type != 'course') {
    return false;
  }
  // A short word must be the whole word: "bi" is not "big".
  final title = ' ${_plain(r.title)} ';
  bool has(String w) => title.contains(w.length < 4 ? ' $w ' : ' $w');
  final words = queryWords(query);
  if (words.every(has)) return true;
  // Its words far apart in the summary are often another subject: "code
  // improvements" and "quality" are not quality improvement.
  return words.any(has) && ' ${_plain(r.summary)} '.contains(' $query ');
}

String _plain(String s) => s.toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), ' ').trim();

/// Whether a refresh is due: never done or a week old, and not tried today.
bool webRefreshDue({required String last, required String tried, required String today}) =>
    tried != today && (last.isEmpty || daysBetween(last, today) >= webRefreshDays);

/// How a refresh went. [stopped] when the switch was turned off meanwhile.
typedef WebRefreshResult = ({int found, List<String> failed, bool stopped});

extension WebCourseBook on LearningBook {
  Future<bool> webRefreshOn() async => await db.localSetting(webRefreshOnKey) != 'off';

  Future<void> setWebRefreshOn(bool on) => db.setLocalSetting(webRefreshOnKey, on ? 'on' : 'off');

  Future<String> lastWebRefresh() async => await db.localSetting(webRefreshLastKey) ?? '';

  Future<bool> isWebRefreshDue(String today) async => webRefreshDue(
    last: await lastWebRefresh(),
    tried: await db.localSetting(webRefreshTriedKey) ?? '',
    today: today,
  );

  Future<List<WebCourse>> webCourses() async {
    try {
      final j = jsonDecode(await db.localSetting(webCoursesKey) ?? '[]');
      return [
        if (j is List)
          for (final x in j) ?WebCourse.fromJson(x),
      ];
    } on FormatException {
      return const [];
    }
  }

  /// Looks each subject up in every one of [catalogues]. One that fails is
  /// not asked again in this refresh, and keeps what it found last time. The
  /// switch is read before every request, so turning it off stops the rest.
  Future<WebRefreshResult> refreshWebCourses(
    List<ResourceCatalogue> catalogues, {
    required String today,
    List<String> pathway = const [],
  }) async {
    if (!await webRefreshOn()) return (found: 0, failed: const <String>[], stopped: true);
    await db.setLocalSetting(webRefreshTriedKey, today);
    final s = await stats(today);
    final subjects = refreshSubjects(
      s,
      catalogue(s, await db.select(db.learnItems).get()),
      pathway: pathway,
      limit: webSubjects,
      week: DateTime.parse('${today}T00:00:00Z').millisecondsSinceEpoch ~/ Duration.millisecondsPerDay ~/ 7,
    );
    final year = int.parse(today.substring(0, 4));
    final failed = <ResourceCatalogue>{};
    final found = <String, WebCourse>{};
    for (final b in subjects) {
      final query = searchWords[b.title];
      if (query == null) continue;
      for (final c in catalogues) {
        if (failed.contains(c)) continue;
        if (!await webRefreshOn()) return (found: 0, failed: const <String>[], stopped: true);
        try {
          final hits = (await c.search(query)).where((r) => _fits(r, query, year)).toList();
          for (final r in hits.take(_perSubject)) {
            found.putIfAbsent(r.url, () => WebCourse.of(r, b));
          }
        } on Object {
          failed.add(c);
        }
      }
    }
    // Switching off cuts the last request short; that is not an answer.
    if (!await webRefreshOn()) return (found: 0, failed: const <String>[], stopped: true);
    if (failed.length < catalogues.length) {
      final silent = {for (final c in failed) c.id};
      for (final x in await webCourses()) {
        if (silent.contains(x.catalogue)) found.putIfAbsent(x.url, () => x);
      }
      await db.setLocalSetting(webCoursesKey, jsonEncode([for (final x in found.values) x.toJson()]));
      await db.setLocalSetting(webRefreshLastKey, today);
    }
    return (found: found.length, failed: [for (final c in failed) c.name], stopped: false);
  }
}
