import 'package:material_ui/material_ui.dart';

import 'motion.dart';

/// "99+" style label for a count.
String badgeLabel(int count, {int max = 99}) =>
    count > max ? '$max+' : '$count';

/// A count on top of [child] (an icon) that pops in when it appears or
/// changes. Hidden at zero.
class CountBadge extends StatelessWidget {
  const CountBadge({
    super.key,
    required this.count,
    required this.child,
    this.semanticLabel,
  });

  final int count;
  final Widget child;

  /// Read out after the icon, e.g. "3 new".
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      value: count > 0 ? (semanticLabel ?? '$count new') : null,
      child: Badge(
        isLabelVisible: count > 0,
        label: _Pop(count: count, child: Text(badgeLabel(count))),
        child: child,
      ),
    );
  }
}

/// A standalone count pill, e.g. at the end of a sidebar row. Takes no
/// space at zero.
class CountPill extends StatelessWidget {
  const CountPill({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      child: count <= 0
          ? const SizedBox.shrink()
          : _Pop(
              count: count,
              child: Badge(label: Text(badgeLabel(count))),
            ),
    );
  }
}

class _Pop extends StatelessWidget {
  const _Pop({required this.count, required this.child});

  final int count;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (reduceMotion(context)) return child;
    return TweenAnimationBuilder<double>(
      // A new key restarts the pop each time the count changes.
      key: ValueKey(count),
      tween: Tween(begin: 0.6, end: 1),
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutBack,
      builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
      child: child,
    );
  }
}
