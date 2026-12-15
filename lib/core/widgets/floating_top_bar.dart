import 'package:material_ui/material_ui.dart';

import '../../shared/extensions/context_extensions.dart';
import 'motion.dart';

/// A rounded bar that floats below the status bar with a margin on every
/// side, the top-of-screen partner of `FloatingNavBar`.
///
/// Use as a [Scaffold.appBar]. It slides down into place when first shown
/// and its shadow deepens while the page beneath is scrolled.
class FloatingTopBar extends StatefulWidget implements PreferredSizeWidget {
  const FloatingTopBar({
    super.key,
    required this.child,
    this.barHeight = 60,
    this.padding = const EdgeInsets.symmetric(horizontal: 10),
  });

  final Widget child;
  final double barHeight;

  /// Inside the bar, around [child].
  final EdgeInsets padding;

  /// Space between the bar and the screen edges.
  static const EdgeInsets margin = EdgeInsets.fromLTRB(14, 8, 14, 6);

  @override
  Size get preferredSize => Size.fromHeight(barHeight + margin.vertical);

  @override
  State<FloatingTopBar> createState() => _FloatingTopBarState();
}

class _FloatingTopBarState extends State<FloatingTopBar> {
  ScrollNotificationObserverState? _observer;
  bool _scrolled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _observer?.removeListener(_onScroll);
    _observer = ScrollNotificationObserver.maybeOf(context)
      ?..addListener(_onScroll);
  }

  @override
  void dispose() {
    _observer?.removeListener(_onScroll);
    super.dispose();
  }

  void _onScroll(ScrollNotification n) {
    // Only the page's own vertical scroll, not carousels inside it.
    if (n is! ScrollUpdateNotification || n.depth != 0) return;
    if (n.metrics.axis != Axis.vertical) return;
    final scrolled = n.metrics.extentBefore > 4;
    if (scrolled != _scrolled) setState(() => _scrolled = scrolled);
  }

  @override
  Widget build(BuildContext context) {
    final shadowAlpha = context.isDark ? 0.4 : (_scrolled ? 0.14 : 0.07);
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: FloatingTopBar.margin,
        child: Reveal(
          offset: const Offset(0, -18),
          duration: const Duration(milliseconds: 520),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            height: widget.barHeight,
            decoration: BoxDecoration(
              color: context.colors.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: context.tokens.border),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF101814).withValues(alpha: shadowAlpha),
                  blurRadius: _scrolled ? 30 : 20,
                  offset: Offset(0, _scrolled ? 12 : 6),
                ),
                const BoxShadow(
                  color: Color(0x0A101814),
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Material(
              type: MaterialType.transparency,
              child: Padding(padding: widget.padding, child: widget.child),
            ),
          ),
        ),
      ),
    );
  }
}
