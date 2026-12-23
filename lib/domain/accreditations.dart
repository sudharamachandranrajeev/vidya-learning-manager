/// The Accreditations page's list: certifications, memberships and courses
/// from outside Vidya, each checked by hand against its official page. It
/// ships with the app (`assets/data/accreditations.json`); nothing is fetched.
library;

import 'dart:convert';

import 'built_in.dart';
import 'for_you.dart';

enum AccreditationSection {
  certification('Certifications'),
  membership('Memberships'),
  university('University and college courses'),
  free('Free courses'),
  provider('Training providers');

  const AccreditationSection(this.label);
  final String label;
}

/// Countries as the file writes them, and as the page shows them.
const accreditationCountries = {
  'UK': 'UK',
  'NI': 'Northern Ireland',
  'Germany': 'Germany',
  'International': 'International',
};

class Accreditation {
  Accreditation.fromJson(Map<String, dynamic> j)
    : id = j['id'] as String,
      section = AccreditationSection.values.byName(j['section'] as String),
      title = j['title'] as String,
      awardedBy = j['awardedBy'] as String,
      about = j['about'] as String,
      level = j['level'] as String,
      cost = j['cost'] as String,
      isFree = j['costKind'] == 'free',
      time = j['time'] as String,
      country = j['country'] as String,
      url = j['url'] as String,
      verifiedBy = j['verifiedBy'] as String,
      verifiedUrl = j['verifiedUrl'] as String,
      checked = j['checked'] as String,
      courses = [for (final c in j['courses'] as List) c as String];

  final String id;
  final AccreditationSection section;
  final String title;
  final String awardedBy;
  final String about;

  /// Empty when the official page gives none; so is [time].
  final String level;
  final String cost;
  final bool isFree;
  final String time;
  final String country;

  /// The official page.
  final String url;

  /// What confirms it (a register, or the awarding body), and where.
  final String verifiedBy;
  final String verifiedUrl;

  /// The day a person last compared this with the official page.
  final String checked;

  /// Titles of the built-in courses it goes with.
  final List<String> courses;

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    return q.isEmpty ||
        [
          title,
          awardedBy,
          about,
          level,
          accreditationCountries[country],
          ...courses,
        ].join('\n').toLowerCase().contains(q);
  }

  /// Not checked for six months: prices and rules may have changed.
  bool isOld(String today) {
    final d = DateTime.parse(checked);
    return !DateTime.utc(d.year, d.month + 6, d.day).isAfter(DateTime.parse('${today}T00:00:00Z'));
  }

  /// As a course For you may pick; null for a membership or a provider, which
  /// is not a course.
  Candidate? get candidate {
    if (section == AccreditationSection.membership || section == AccreditationSection.provider) return null;
    final fits = [
      for (final b in builtInCourses)
        if (courses.contains(b.title)) b,
    ];
    if (fits.isEmpty) return null;
    return Candidate(
      id: 'pick.accreditation.$id',
      title: title,
      about: about,
      category: fits.first.category,
      words: subjectWords('$title $about'),
      related: {...courses},
      source: '$awardedBy. $cost',
      url: url,
    );
  }
}

const accreditationsAsset = 'assets/data/accreditations.json';

List<Accreditation> parseAccreditations(String raw) => [
  for (final x in jsonDecode(raw) as List) Accreditation.fromJson(x as Map<String, dynamic>),
];
