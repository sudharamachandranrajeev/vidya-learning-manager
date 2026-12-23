/// The For you page's course picks: courses like the ones finished (40%),
/// like the ones started (20%), like the ones added (20%), and new subjects
/// (20%). Worked out on this device from categories and topic words: no
/// network, no AI.
library;

import 'dart:math' as math;

import 'built_in.dart';
import 'catalogue.dart';
import 'course_words.dart';
import 'inbox.dart';
import 'stats.dart';

enum PickGroup {
  completed(40, 'Like the ones you finished'),
  started(20, 'Like the ones you started'),
  enrolled(20, 'Goes with the ones you added'),
  fresh(20, 'New subjects');

  const PickGroup(this.weight, this.label);

  /// Its share of the list, in percent.
  final int weight;
  final String label;
}

/// A course that could be suggested: one of Vidya's own ([builtIn]), or one
/// on the web at [url].
class Candidate {
  Candidate({
    required this.id,
    required this.title,
    required this.about,
    required this.category,
    required this.words,
    this.related = const {},
    this.source = 'In Vidya',
    this.url = '',
    this.builtIn,
  });

  Candidate.vidya(BuiltInCourse b)
    : this(
        id: courseSuggestionId(b.title),
        title: b.title,
        about: b.about,
        category: b.category,
        words: _builtInWords(b),
        builtIn: b,
      );

  /// The same id as the daily check's suggestion of the course, so putting
  /// one away puts away both.
  final String id;
  final String title;
  final String about;
  final String category;
  final Set<String> words;

  /// Titles of Vidya's courses it is known to go with.
  final Set<String> related;

  /// Where it is, in words the learner sees.
  final String source;
  final String url;
  final BuiltInCourse? builtIn;
}

typedef Pick = ({Candidate course, PickGroup group, String because});

/// How [n] places are shared by weight between the groups that have anything
/// [available]. A group that is empty, or runs out, gives its share to the
/// others in proportion.
Map<PickGroup, int> sharePlaces(int n, Map<PickGroup, int> available) {
  final out = {for (final g in PickGroup.values) g: 0};
  var left = n;
  while (left > 0) {
    final open = [
      for (final g in PickGroup.values)
        if (out[g]! < (available[g] ?? 0)) g,
    ];
    if (open.isEmpty) break;
    final total = open.fold(0, (a, g) => a + g.weight);
    final give = {for (final g in open) g: left * g.weight ~/ total};
    // What rounding down left over goes to the largest remainders.
    final byRemainder = [...open]
      ..sort((a, b) {
        final c = (left * b.weight % total).compareTo(left * a.weight % total);
        return c != 0 ? c : a.index.compareTo(b.index);
      });
    var over = left - give.values.fold(0, (a, b) => a + b);
    for (final g in byRemainder) {
      if (over-- <= 0) break;
      give[g] = give[g]! + 1;
    }
    for (final g in open) {
      final got = math.min(give[g]!, available[g]! - out[g]!);
      out[g] = out[g]! + got;
      left -= got;
    }
  }
  return out;
}

/// Up to [limit] picks from [candidates], in the order of the groups. [have]
/// is the learner's catalogue. A course they have, or one in [hidden], is
/// never picked, and each is picked once, also when two sources list it.
/// [known] holds more titles and links to leave out: study items, and what
/// was put away. [pathway] holds the titles on the chosen career pathway, in
/// order: they lead among the new subjects. Vidya's own courses and outside
/// ones take turns in each group, so neither crowds out the other.
List<Pick> forYou(
  Stats s,
  List<CatalogueEntry> have,
  List<Candidate> candidates, {
  Set<String> hidden = const {},
  Iterable<String> known = const [],
  List<String> pathway = const [],
  int limit = 10,
}) {
  final mine = [
    for (final e in have)
      if (e.added && e.course?.status != 'dropped') e,
  ];
  // Dropped ones too: the learner has seen those.
  final titles = {
    for (final p in s.programs) _same(p.title),
    for (final c in s.courses)
      if ((c.programId ?? '').isEmpty) _same(c.title),
  };
  final outside = {
    for (final c in s.courses) ...{_same(c.title), if (c.url.isNotEmpty) _same(c.url)},
    for (final x in known) _same(x),
    for (final c in candidates)
      if (hidden.contains(c.id)) ...{_same(c.title), if (c.url.isNotEmpty) _same(c.url)},
  };
  final seen = <String>{};
  final open = <Candidate>[];
  for (final c in candidates) {
    final keys = {_same(c.title), if (c.url.isNotEmpty) _same(c.url)};
    if (hidden.contains(c.id) || keys.any(titles.contains) || keys.any(seen.contains)) continue;
    if (c.builtIn == null && keys.any(outside.contains)) continue;
    seen.addAll(keys);
    open.add(c);
  }
  if (open.isEmpty) return const [];

  final weight = _rarity([for (final c in candidates) c.words]);
  final seeds = _seeds(s, mine, weight);
  final touched = {for (final x in seeds) ?x.category};

  final options = {for (final g in PickGroup.values) g: <({Pick pick, double score})>[]};
  for (final (i, c) in open.indexed) {
    if (!touched.contains(c.category)) {
      final step = pathway.indexOf(c.title);
      options[PickGroup.fresh]!.add((
        pick: (
          course: c,
          group: PickGroup.fresh,
          because: step >= 0 ? 'On your career pathway.' : 'A new subject for you: ${c.category}.',
        ),
        // The pathway's order first, then the order given.
        score: step >= 0 ? 2 - step / 1000 : -i / 1000,
      ));
      continue;
    }
    for (final g in const [PickGroup.completed, PickGroup.started, PickGroup.enrolled]) {
      final stage = switch (g) {
        PickGroup.completed => Stage.done,
        PickGroup.started => Stage.inProgress,
        _ => Stage.notStarted,
      };
      String? like;
      var best = 0.0;
      for (final x in seeds) {
        if (x.stage != stage) continue;
        final v =
            (x.category == c.category ? 0.5 : 0.0) +
            // For a made-up course, what goes with the built-in one it is like,
            // and that one itself.
            (c.related.contains(x.like?.title) || c.title == x.like?.title ? 0.3 : 0.0) +
            _overlap(x.words, c.words, weight);
        if (v > best) (best, like) = (v, x.title);
      }
      if (like == null || best < _alike) continue;
      options[g]!.add((
        pick: (
          course: c,
          group: g,
          because: switch (g) {
            PickGroup.completed => 'Because you finished $like.',
            PickGroup.started => 'Like $like, which you have started.',
            _ => 'Goes with $like, which you have added.',
          },
        ),
        score: best,
      ));
    }
  }
  for (final g in const [PickGroup.completed, PickGroup.started, PickGroup.enrolled]) {
    options[g]!.sort((a, b) => b.score.compareTo(a.score));
  }
  options[PickGroup.fresh] = _spread(options[PickGroup.fresh]!);

  final taken = <String>{};
  final picks = {for (final g in PickGroup.values) g: <Pick>[]};
  // A course can suit several groups, so the places left are shared again
  // until all are filled or nothing is left.
  for (var left = limit; left > 0;) {
    final free = {
      for (final g in PickGroup.values)
        g: _takeTurns([
          for (final o in options[g]!)
            if (!taken.contains(o.pick.course.id)) o,
        ]),
    };
    final places = sharePlaces(left, {for (final g in PickGroup.values) g: free[g]!.length});
    final all = [for (final g in PickGroup.values) ...free[g]!.indexed.map((o) => (rank: o.$1, option: o.$2))]
      // Each group's first, then each group's second, and so on: a course that
      // suits two groups goes where it stands higher.
      ..sort((a, b) {
        final r = a.rank.compareTo(b.rank);
        if (r != 0) return r;
        final c = b.option.score.compareTo(a.option.score);
        return c != 0 ? c : a.option.pick.group.index.compareTo(b.option.pick.group.index);
      });
    var got = 0;
    for (final (rank: _, :option) in all) {
      final g = option.pick.group;
      if (places[g]! <= 0 || !taken.add(option.pick.course.id)) continue;
      places[g] = places[g]! - 1;
      picks[g]!.add(option.pick);
      got++;
    }
    if (got == 0) break;
    left -= got;
  }
  return [for (final g in PickGroup.values) ...picks[g]!];
}

typedef _Seed = ({String title, Stage stage, String? category, Set<String> words, BuiltInCourse? like});

/// The learner's courses with their subject. One they made up belongs where
/// the built-in course most like it is.
List<_Seed> _seeds(Stats s, List<CatalogueEntry> mine, double Function(String) weight) => [
  for (final e in mine)
    () {
      final words = _entryWords(s, e);
      var like = e.builtIn;
      if (like == null) {
        var best = 0.0;
        for (final b in builtInCourses) {
          final its = _builtInWords(b);
          final v = _overlap(words, its, weight);
          if (v > best && (v > _alike || _covers(its, words, weight))) (best, like) = (v, b);
        }
      }
      return (title: e.title, stage: e.stage, category: like?.category, words: words, like: like);
    }(),
];

/// The subjects to look up on the web, as built-in courses: shared between
/// the learner's finished, started and added courses and new subjects like
/// the picks are. [week] moves each list on, so every subject has its turn.
List<BuiltInCourse> refreshSubjects(
  Stats s,
  List<CatalogueEntry> have, {
  List<String> pathway = const [],
  int limit = 6,
  int week = 0,
}) {
  final seeds = _seeds(s, [
    for (final e in have)
      if (e.added && e.course?.status != 'dropped') e,
  ], _rarity([for (final b in builtInCourses) _builtInWords(b)]));
  final taken = <String>{};
  List<BuiltInCourse> at(Stage stage) => [
    for (final x in seeds)
      if (x.stage == stage)
        if (x.like case final b? when taken.add(b.title)) b,
  ];
  final groups = {
    PickGroup.completed: at(Stage.done),
    PickGroup.started: at(Stage.inProgress),
    PickGroup.enrolled: at(Stage.notStarted),
  };
  final touched = {for (final x in seeds) ?x.category};
  final byCategory = <String, List<BuiltInCourse>>{};
  for (final b in builtInCourses) {
    if (!touched.contains(b.category)) byCategory.putIfAbsent(b.category, () => []).add(b);
  }
  groups[PickGroup.fresh] = [
    // One of each new subject: the pathway's if it has one, else this week's.
    for (final l in byCategory.values)
      l.where((b) => pathway.contains(b.title)).firstOrNull ?? l[week % l.length],
  ];
  final places = sharePlaces(limit, {for (final e in groups.entries) e.key: e.value.length});
  return [
    for (final MapEntry(key: g, value: l) in groups.entries)
      for (var i = 0; i < places[g]!; i++) l[(week * places[g]! + i) % l.length],
  ];
}

/// Below this, two courses are not called alike.
const _alike = 0.12;

/// [options] with Vidya's own and outside courses in turn, each in the order
/// given and Vidya's first.
List<({Pick pick, double score})> _takeTurns(List<({Pick pick, double score})> options) {
  final own = [
    for (final o in options)
      if (o.pick.course.builtIn != null) o,
  ];
  final web = [
    for (final o in options)
      if (o.pick.course.builtIn == null) o,
  ];
  return [
    for (var i = 0; i < math.max(own.length, web.length); i++) ...[
      if (i < own.length) own[i],
      if (i < web.length) web[i],
    ],
  ];
}

final _tracking = RegExp(r'^(wt\.|utm_)', caseSensitive: false);

/// A title or link in the form two sources of the same course share: lower
/// case, and a link without its language, tracking marks and last slash.
String _same(String text) {
  final t = text.trim().toLowerCase();
  if (!t.startsWith('https://') && !t.startsWith('http://')) return t;
  final u = Uri.tryParse(t);
  if (u == null) return t;
  final path = u.path.replaceFirst(RegExp(r'^/[a-z]{2}-[a-z]{2}(?=/)'), '').replaceFirst(RegExp(r'/+$'), '');
  // As written: decoding throws on links in an older encoding (`?q=M%FCnchen`).
  final query = [
    for (final part in u.query.split('&'))
      if (part.isNotEmpty && !_tracking.hasMatch(part)) part,
  ];
  return '${u.host}$path${query.isEmpty ? '' : '?${query.join('&')}'}';
}

/// One subject after the other, so new subjects are not all of one kind.
List<({Pick pick, double score})> _spread(List<({Pick pick, double score})> options) {
  options.sort((a, b) => b.score.compareTo(a.score));
  final path = [
    for (final o in options)
      if (o.score > 1) o,
  ];
  final byCategory = <String, List<({Pick pick, double score})>>{};
  for (final o in options.skip(path.length)) {
    byCategory.putIfAbsent(o.pick.course.category, () => []).add(o);
  }
  return [
    ...path,
    for (var i = 0; byCategory.values.any((l) => i < l.length); i++)
      for (final l in byCategory.values)
        if (i < l.length) l[i],
  ];
}

/// How much a shared word says: a word in few courses says more.
double Function(String) _rarity(List<Set<String>> all) {
  final counts = <String, int>{};
  for (final words in all) {
    for (final w in words) {
      counts[w] = (counts[w] ?? 0) + 1;
    }
  }
  return (w) => math.log(1 + all.length / (counts[w] ?? 1));
}

/// How much two sets of words share, 0 to 1.
double _overlap(Set<String> a, Set<String> b, double Function(String) weight) {
  if (a.isEmpty || b.isEmpty) return 0;
  double size(Iterable<String> words) => words.fold(0, (t, w) => t + weight(w) * weight(w));
  final shared = size(a.where(b.contains));
  return shared == 0 ? 0 : shared / math.sqrt(size(a) * size(b));
}

/// Whether [all] has at least two of [some]'s words, and a quarter of what
/// they say. A course the learner made up has few words, so next to the many
/// of a built-in course [_overlap] alone is always small.
bool _covers(Set<String> all, Set<String> some, double Function(String) weight) {
  double size(Iterable<String> words) => words.fold(0, (t, w) => t + weight(w) * weight(w));
  final shared = some.where(all.contains).toList();
  return shared.length > 1 && size(shared) >= size(some) / 4;
}

final _vidyaWords = <String, Set<String>>{};
Set<String> _builtInWords(BuiltInCourse b) => _vidyaWords[b.title] ??= {
  ...subjectWords('${b.title} ${b.about}'),
  ...(courseWords[b.title] ?? '').split(' ').where((w) => w.isNotEmpty),
};

Set<String> _entryWords(Stats s, CatalogueEntry e) => {
  if (e.builtIn != null) ..._builtInWords(e.builtIn!),
  ...subjectWords('${e.title} ${e.about} ${e.words}'),
  for (final c in s.courses)
    if (e.course?.id == c.id || (e.program != null && c.programId == e.program!.id && c.status != 'dropped'))
      for (final t in s.topicsOf(c.id)) ...subjectWords(t.title),
};

/// The words in [text] that say what it is about: lower case, without the
/// small words and a plain plural "s".
Set<String> subjectWords(String text) => {
  for (final w in text.toLowerCase().split(RegExp(r'[^\p{L}\p{N}]+', unicode: true)))
    if ((w.length > 2 || _short.contains(w)) && !_small.contains(w) && !RegExp(r'^\d+$').hasMatch(w))
      w.length > 4 && w.endsWith('s') && !w.endsWith('ss') ? w.substring(0, w.length - 1) : w,
};

const _short = {'ai', 'bi', 'qi', 'hr', 'pc'};
final _small =
    'a about after all also an and any are as at be before best but by can do does each eg first for free from get '
            'give good has have how in into is it its just know like made make more most need new next not of on one only or '
            'other our out own part practice real right set she should so some step steps take test than that the their them '
            'then there these they this through time to two uk under up use used using we well what when where which who why '
            'will with work working works you your module modules course courses level basics skills learn learning start '
            'source sources hours week weeks day days'
        .split(' ')
        .toSet();
