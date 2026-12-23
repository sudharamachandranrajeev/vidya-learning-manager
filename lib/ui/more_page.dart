import 'package:brahma_core/brahma_core.dart';
import 'package:flutter/material.dart';

import 'hints.dart';
import 'zen.dart';

/// Every screen that is not one of the main pages, with what it is for.
class MorePage extends StatelessWidget {
  const MorePage(this.screens, {super.key});
  final List<Destination> screens;

  @override
  Widget build(BuildContext context) => PageScaffold(
    title: 'More',
    children: [
      Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final d in screens)
                  ListTile(
                    key: Key('more-${d.id}'),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                    leading: Icon(d.icon),
                    title: Text(d.label),
                    subtitle: switch (vidyaHints[d.hint]) {
                      final about? => Text(about, style: TextStyle(color: muted(context))),
                      null => null,
                    },
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () =>
                        Navigator.of(context)
                            .push(MaterialPageRoute(builder: (c) => Backdrop(child: d.page(c)))),
                  ),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}
