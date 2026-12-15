import 'package:material_ui/material_ui.dart';

/// Landora's page transition: the incoming page rises a little and fades
/// in; the page underneath dims and eases back. Calm, quick and the same
/// everywhere, so moving around the app always feels the same.
///
/// iOS keeps the Cupertino transition for its swipe-back gesture.
class RisePageTransitionsBuilder extends PageTransitionsBuilder {
  const RisePageTransitionsBuilder();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 420);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 300);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return child;
    return _RiseTransition(
      animation: animation,
      secondaryAnimation: secondaryAnimation,
      child: child,
    );
  }
}

class _RiseTransition extends StatelessWidget {
  const _RiseTransition({
    required this.animation,
    required this.secondaryAnimation,
    required this.child,
  });

  final Animation<double> animation;
  final Animation<double> secondaryAnimation;
  final Widget child;

  static final _inCurve = CurveTween(curve: Curves.easeOutQuart);
  static final _outCurve = CurveTween(curve: Curves.easeInOutCubic);

  @override
  Widget build(BuildContext context) {
    final enter = animation.drive(_inCurve);
    final leave = secondaryAnimation.drive(_outCurve);
    return AnimatedBuilder(
      animation: Listenable.merge([enter, leave]),
      child: child,
      builder: (context, child) {
        final t = enter.value;
        final s = leave.value;
        // Incoming: rise 28px, fade and grow from 98.5%.
        // Covered: ease back to 97% and dim.
        final scale = (0.985 + 0.015 * t) * (1 - 0.03 * s);
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, 28 * (1 - t)),
            child: Transform.scale(
              scale: scale,
              // Same widget shape at every frame, so the covered page
              // keeps its state (scroll position, inputs).
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.06 * s),
                ),
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }
}
