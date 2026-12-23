/// Made-up people for the practice games.
library;

import 'practice.dart';

/// A made-up patient: name and pronouns.
class PracticePerson {
  const PracticePerson(this.name, this.he, this.him, this.his);
  final String name, he, him, his;
  String get heCap => '${he[0].toUpperCase()}${he.substring(1)}';
  String get hisCap => '${his[0].toUpperCase()}${his.substring(1)}';
}

const practiceSurnames = [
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

PracticePerson practicePerson(SeededRandom r, String surname) {
  final woman = r.nextBool();
  final title = woman ? ['Mrs', 'Ms', 'Miss'][r.nextInt(3)] : 'Mr';
  return woman
      ? PracticePerson('$title $surname', 'she', 'her', 'her')
      : PracticePerson('$title $surname', 'he', 'him', 'his');
}
