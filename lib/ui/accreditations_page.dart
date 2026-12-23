/// Certifications, memberships and courses from outside Vidya, with who awards
/// each, what it costs, and how and when it was checked.
library;

import 'package:brahma_core/brahma_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/providers.dart';
import '../domain/accreditations.dart';
import 'common.dart';
import 'soft.dart';
import 'zen.dart';

final accreditationsProvider = FutureProvider<List<Accreditation>>(
  (ref) async => parseAccreditations(await rootBundle.loadString(accreditationsAsset)),
);

class AccreditationsPage extends ConsumerStatefulWidget {
  const AccreditationsPage({super.key});

  @override
  ConsumerState<AccreditationsPage> createState() => _AccreditationsPageState();
}

class _AccreditationsPageState extends ConsumerState<AccreditationsPage> {
  final _query = TextEditingController();
  AccreditationSection? _section;
  String? _country;
  bool _free = false;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _clear() => setState(() {
    _query.clear();
    _section = null;
    _country = null;
    _free = false;
  });

  @override
  Widget build(BuildContext context) => PageScaffold(
    title: 'Accreditations',
    banner: 'page.accreditations',
    body: AsyncView(
      ref.watch(accreditationsProvider),
      onRetry: () => ref.invalidate(accreditationsProvider),
      builder: (all) => ListView(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 96 + MediaQuery.paddingOf(context).bottom),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: _list(context, all)),
            ),
          ),
        ],
      ),
    ),
  );

  List<Widget> _list(BuildContext context, List<Accreditation> all) {
    final found = [
      for (final a in all)
        if (a.matches(_query.text) && (_country == null || a.country == _country) && (!_free || a.isFree)) a,
    ];
    final shown = [
      for (final a in found)
        if (_section == null || a.section == _section) a,
    ];
    final small = Theme.of(context).textTheme.bodySmall?.copyWith(color: muted(context));
    Widget chip(String key, String label, bool selected, VoidCallback pick) => ChoiceChip(
      key: ValueKey('accreditations.$key'),
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(pick),
    );
    return [
      TextField(
        key: const ValueKey('accreditations.search'),
        controller: _query,
        onChanged: (_) => setState(() {}),
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search),
          hintText: 'Search ${all.length} entries',
          suffixIcon: _query.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear search',
                  icon: const Icon(Icons.clear),
                  onPressed: () => setState(_query.clear),
                ),
        ),
      ),
      const SizedBox(height: 12),
      FilterRow([
        chip('all', 'All ${found.length}', _section == null, () => _section = null),
        for (final x in AccreditationSection.values)
          chip(
            x.name,
            '${x.label} ${found.where((a) => a.section == x).length}',
            _section == x,
            () => _section = _section == x ? null : x,
          ),
      ]),
      const SizedBox(height: 8),
      FilterRow([
        chip('everywhere', 'Every country', _country == null, () => _country = null),
        for (final MapEntry(:key, :value) in accreditationCountries.entries)
          chip(key, value, _country == key, () => _country = _country == key ? null : key),
        chip('free', 'Free only', _free, () => _free = !_free),
      ]),
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 14, 4, 18),
        child: Text(
          'Each entry was compared with its official page on the date shown. Prices and rules change, so '
          'read the official page before you pay. Vidya earns nothing from these links.',
          style: small,
        ),
      ),
      if (shown.isEmpty)
        EmptyState(
          icon: Icons.search_off_outlined,
          title: 'Nothing matches.',
          message: 'Try a different word, or clear the filters.',
          actions: [OutlinedButton(onPressed: _clear, child: const Text('Clear filters'))],
        ),
      for (final x in AccreditationSection.values)
        if (shown.where((a) => a.section == x).toList() case final items when items.isNotEmpty) ...[
          CountHeading(x.label, items.length),
          for (final a in items)
            Padding(
              key: ValueKey('accreditation-${a.id}'),
              padding: const EdgeInsets.only(bottom: 12),
              child: _Entry(a, ref.watch(todayProvider)),
            ),
          const SizedBox(height: 8),
        ],
      if (shown.isNotEmpty) Text('Showing ${shown.length} of ${all.length} entries.', style: small),
    ];
  }
}

class _Entry extends StatelessWidget {
  const _Entry(this.a, this.today);
  final Accreditation a;
  final String today;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final quiet = t.bodySmall?.copyWith(color: muted(context));
    final facts = [if (a.level.isNotEmpty) a.level, a.cost, if (a.time.isNotEmpty) a.time];
    return SoftCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SoftIcon(switch (a.section) {
            AccreditationSection.certification => Icons.workspace_premium_outlined,
            AccreditationSection.membership => Icons.groups_outlined,
            AccreditationSection.university => Icons.account_balance_outlined,
            AccreditationSection.free => Icons.menu_book_outlined,
            AccreditationSection.provider => Icons.school_outlined,
          }),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.title, style: t.titleSmall),
                Text('${a.awardedBy} · ${accreditationCountries[a.country] ?? a.country}', style: quiet),
                const SizedBox(height: 6),
                Text(a.about, style: t.bodyMedium),
                const SizedBox(height: 6),
                Text(facts.join(' · '), style: t.bodySmall),
                if (a.courses.isNotEmpty) Text('Goes with: ${a.courses.join('; ')}', style: quiet),
                const SizedBox(height: 6),
                Text(
                  'Checked ${niceDate(a.checked)}: ${a.verifiedBy}'
                  '${a.isOld(today) ? '. Over six months ago, so details may have changed' : ''}.',
                  style: quiet,
                ),
                Wrap(
                  spacing: 4,
                  children: [
                    TextButton.icon(
                      key: ValueKey('open-${a.id}'),
                      onPressed: () => openLink(context, a.url),
                      icon: const Icon(Icons.open_in_new, size: 18),
                      label: Text('Official page', semanticsLabel: 'Official page of ${a.title}'),
                    ),
                    if (a.verifiedUrl != a.url)
                      TextButton(
                        key: ValueKey('proof-${a.id}'),
                        onPressed: () => openLink(context, a.verifiedUrl),
                        child: Text('How it was checked', semanticsLabel: 'How ${a.title} was checked'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
