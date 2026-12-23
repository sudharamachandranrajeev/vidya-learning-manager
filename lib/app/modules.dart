import 'package:brahma_core/brahma_core.dart';
import 'package:flutter/material.dart';

import '../ui/accreditations_page.dart';
import '../ui/achievements_page.dart';
import '../ui/hints.dart';
import '../ui/home_page.dart';
import '../ui/inbox_page.dart';
import '../ui/learn_page.dart';
import '../ui/more_page.dart';
import '../ui/notes_page.dart';
import '../ui/portfolio_page.dart';
import '../ui/progress_page.dart';
import '../ui/review_page.dart';
import '../ui/skills_page.dart';
import 'settings_page.dart';

Destination _d(
  String id,
  String label,
  IconData icon,
  IconData selected,
  Widget page, {
  bool primary = false,
}) => Destination(
  id: id,
  label: label,
  icon: icon,
  selectedIcon: selected,
  primary: primary,
  page: (_) => page,
);

final learningModule = AppModule(
  id: 'learning',
  name: 'Learning',
  destinations: [
    _d('home', 'Home', Icons.spa_outlined, Icons.spa, const HomePage(), primary: true),
    _d('learn', 'All courses', Icons.menu_book_outlined, Icons.menu_book, const LearnPage(), primary: true),
    _d(
      'foryou',
      'For you',
      Icons.auto_awesome_outlined,
      Icons.auto_awesome,
      const InboxPage(),
      primary: true,
    ),
    _d(
      'accreditations',
      'Accreditations',
      Icons.workspace_premium_outlined,
      Icons.workspace_premium,
      const AccreditationsPage(),
      primary: true,
    ),
  ],
);

final modules = <AppModule>[learningModule];

/// The screens behind More, in the order it lists them.
final moreScreens = <Destination>[
  _d('progress', 'Progress', Icons.insights_outlined, Icons.insights, const ProgressPage()),
  _d(
    'achievements',
    'Achievements',
    Icons.emoji_events_outlined,
    Icons.emoji_events,
    const AchievementsPage(),
  ),
  _d('review', 'Review', Icons.style_outlined, Icons.style, const ReviewPage()),
  _d('skills', 'Skills', Icons.track_changes, Icons.track_changes, const SkillsPage()),
  _d('portfolio', 'Portfolio', Icons.folder_special_outlined, Icons.folder_special, const PortfolioPage()),
  _d('notes', 'Notes', Icons.edit_note, Icons.edit_note, const NotesPage()),
  _d('settings', 'Settings', Icons.settings_outlined, Icons.settings, const SettingsPage()),
];

/// The guide Help searches. A screen under More is not in the menu, so its
/// entry says where it is.
final guideTexts = <String, String>{
  ...vidyaHints,
  for (final d in moreScreens)
    if (vidyaHints[d.hint] case final about?) d.hint: 'More, then ${d.label}: $about',
};

/// More is app-wide, so it comes after every module's screens.
final moreDestination = _d(
  'more',
  'More',
  Icons.more_horiz,
  Icons.more_horiz,
  MorePage(moreScreens),
  primary: true,
);

/// The menu: the main pages, then More.
List<Destination> get allDestinations => [for (final m in modules) ...m.destinations, moreDestination];
