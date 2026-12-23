/// The "Still water" parts: cards with soft depth that glow under the mouse
/// and sink when pressed, tinted icons, and a list whose rows leave
/// gracefully. From the Azure kit in Nithya; everything is still under
/// reduced motion.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'zen.dart';

/// Soft depth: a tight contact shadow and a wide faint one. None at night,
/// where a shadow cannot be seen and the hairline does the work.
List<BoxShadow> softDepth(BuildContext context) => isDark(context)
    ? const []
    : [
        BoxShadow(color: stone.withValues(alpha: 0.05), blurRadius: 2, offset: const Offset(0, 1)),
        BoxShadow(
          color: stone.withValues(alpha: 0.14),
          blurRadius: 28,
          spreadRadius: -16,
          offset: const Offset(0, 10),
        ),
      ];

/// One tile. With [onTap] the whole card opens something and sinks a touch
/// while it is held. [lit] washes the top corner with the accent, for the one
/// card that leads the page.
class SoftCard extends StatelessWidget {
  const SoftCard({
    super.key,
    required this.child,
    this.onTap,
    this.lit = false,
    this.padding = const EdgeInsets.all(20),
  });
  final Widget child;
  final VoidCallback? onTap;
  final bool lit;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final glow = Theme.of(context).colorScheme.primary.withValues(alpha: isDark(context) ? 0.22 : 0.14);
    final inside = Padding(padding: padding, child: child);
    final card = DecoratedBox(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), boxShadow: softDepth(context)),
      child: SpotlightCard(
        padding: EdgeInsets.zero,
        radius: 24,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: lit
                ? RadialGradient(
                    center: Alignment.topRight,
                    radius: 1.1,
                    colors: [glow, glow.withValues(alpha: 0)],
                  )
                : null,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: onTap == null ? inside : InkWell(onTap: onTap, child: inside),
          ),
        ),
      ),
    );
    return onTap == null ? card : Tilt(child: card);
  }
}

/// An icon on a small tinted square.
class SoftIcon extends StatelessWidget {
  const SoftIcon(this.icon, {super.key, this.color});
  final IconData icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
      child: Icon(icon, size: 20, color: c),
    );
  }
}

/// Filter chips: on a phone one row that scrolls sideways, so the list
/// starts near the top; with more room they wrap.
class FilterRow extends StatelessWidget {
  const FilterRow(this.chips, {super.key});
  final List<Widget> chips;

  @override
  Widget build(BuildContext context) => MediaQuery.sizeOf(context).width >= 720
      ? Wrap(spacing: 8, runSpacing: 8, children: chips)
      : SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(
            children: [for (final c in chips) Padding(padding: const EdgeInsets.only(right: 8), child: c)],
          ),
        );
}

/// A section's name and how many it holds.
class CountHeading extends StatelessWidget {
  const CountHeading(this.title, this.count, {super.key});
  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
      child: Semantics(
        header: true,
        child: Row(
          children: [
            Flexible(child: Text(title, style: t.titleMedium)),
            const SizedBox(width: 8),
            Text('$count', style: t.bodyMedium?.copyWith(color: muted(context))),
          ],
        ),
      ),
    );
  }
}

/// A list whose rows leave gracefully: a removed one fades and shrinks a
/// touch while the ones below close the gap, and a new one rises in. Every
/// child needs a key.
class ClosingList extends StatefulWidget {
  const ClosingList({super.key, required this.children});
  final List<Widget> children;

  @override
  State<ClosingList> createState() => _ClosingListState();
}

class _ClosingListState extends State<ClosingList> {
  late List<Widget> _shown = [...widget.children];
  final _leaving = <Key>{};
  final _arriving = <Key>{};

  @override
  void didUpdateWidget(ClosingList old) {
    super.didUpdateWidget(old);
    final next = {for (final c in widget.children) c.key!};
    final had = {for (final c in _shown) c.key!};
    if (reducedMotion(context)) {
      _shown = [...widget.children];
      _leaving.clear();
      return;
    }
    final merged = [...widget.children];
    // Rows on their way out keep the place they had.
    for (final (i, c) in _shown.indexed) {
      if (next.contains(c.key)) continue;
      _leaving.add(c.key!);
      merged.insert(math.min(i, merged.length), c);
    }
    _leaving.removeWhere(next.contains);
    _arriving.addAll(next.where((k) => !had.contains(k)));
    _shown = merged;
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final c in _shown)
        _Closing(
          key: ValueKey(c.key),
          leaving: _leaving.contains(c.key),
          arriving: _arriving.contains(c.key),
          onGone: () => setState(() {
            _leaving.remove(c.key);
            _arriving.remove(c.key);
            _shown.removeWhere((x) => x.key == c.key);
          }),
          child: c,
        ),
    ],
  );
}

class _Closing extends StatefulWidget {
  const _Closing({
    super.key,
    required this.leaving,
    required this.arriving,
    required this.onGone,
    required this.child,
  });
  final bool leaving;
  final bool arriving;
  final VoidCallback onGone;
  final Widget child;

  @override
  State<_Closing> createState() => _ClosingState();
}

class _ClosingState extends State<_Closing> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: Pace.slow, value: widget.arriving ? 0 : 1)
    ..addStatusListener((s) {
      if (s == AnimationStatus.dismissed && widget.leaving) widget.onGone();
    });
  late final _size = CurvedAnimation(parent: _c, curve: Ease.out, reverseCurve: Ease.out.flipped);

  @override
  void initState() {
    super.initState();
    if (widget.arriving) _c.forward();
  }

  @override
  void didUpdateWidget(_Closing old) {
    super.didUpdateWidget(old);
    if (widget.leaving == old.leaving) return;
    widget.leaving ? _c.reverse() : _c.forward();
  }

  @override
  void dispose() {
    _size.dispose();
    _c.dispose();
    super.dispose();
  }

  // A row on its way out takes no more taps.
  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: widget.leaving,
    child: SizeTransition(
      sizeFactor: _size,
      child: FadeTransition(
        opacity: _c,
        child: ScaleTransition(scale: Tween(begin: 0.97, end: 1.0).animate(_size), child: widget.child),
      ),
    ),
  );
}
