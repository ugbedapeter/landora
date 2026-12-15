import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/app_dimensions.dart';

/// Whether the platform asked us to reduce motion.
bool reduceMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// The real screen size, in the same units as [RenderBox.localToGlobal].
///
/// [MediaQuery] can report a virtual size (see `CompactScale`), while global
/// positions are always measured on the real screen.
Size _screenSize(BuildContext context) {
  final view = View.maybeOf(context);
  if (view == null) return MediaQuery.sizeOf(context);
  return view.physicalSize / view.devicePixelRatio;
}

/// Fades and slides its child in the first time it scrolls into view.
///
/// Works inside any [Scrollable]; outside one it plays straight away.
/// Honors the platform's reduce-motion setting.
class Reveal extends StatefulWidget {
  const Reveal({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 560),
    this.offset = const Offset(0, 18),
    this.curve = Curves.easeOutCubic,
    this.scale = 1,
  });

  final Widget child;
  final Duration delay;
  final Duration duration;

  /// Starting scale, grown to 1 as it appears (1 = no scaling).
  final double scale;

  /// Where the child starts, in logical pixels, relative to its resting place.
  final Offset offset;
  final Curve curve;

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  late final Animation<double> _t = CurvedAnimation(
    parent: _controller,
    curve: widget.curve,
  );
  Timer? _timer;
  bool _triggered = false;
  bool _scheduled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _schedule();
  }

  // Checked after each frame until it has appeared. Frames only happen when
  // something changes (scrolling, a carousel, content loading above it), so
  // an idle screen costs nothing, and no kind of movement is missed.
  void _schedule() {
    if (_triggered || _scheduled) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      _check();
    });
  }

  void _check() {
    if (_triggered || !mounted) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) {
      _schedule();
      return;
    }
    final origin = box.localToGlobal(Offset.zero);
    final screen = _screenSize(context);
    if (origin.dy > screen.height * 0.94 || origin.dx > screen.width * 1.02) {
      _schedule();
      return;
    }
    _triggered = true;
    // Coming in from above (scrolling back up, or a list rebuilt mid-way):
    // it has been seen already, so show it as it is rather than replay.
    final bottom = box.localToGlobal(Offset(0, box.size.height)).dy;
    if (origin.dy < 0 && bottom < screen.height * 0.5) {
      _controller.value = 1;
      return;
    }
    if (widget.delay == Duration.zero) {
      _controller.forward();
    } else {
      _timer = Timer(widget.delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (reduceMotion(context)) return widget.child;
    return AnimatedBuilder(
      animation: _t,
      child: widget.child,
      builder: (context, child) {
        final v = _t.value;
        Widget out = Transform.translate(
          offset: widget.offset * (1 - v),
          child: child,
        );
        if (widget.scale != 1) {
          out = Transform.scale(
            scale: widget.scale + (1 - widget.scale) * v,
            child: out,
          );
        }
        return Opacity(opacity: v.clamp(0.0, 1.0), child: out);
      },
    );
  }
}

/// Lifts its child slightly and deepens the shadow on hover (pointer
/// devices), and presses it down a touch while tapped.
class HoverLift extends StatefulWidget {
  const HoverLift({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(16)),
    this.lift = 4,
    this.onTap,
    this.restShadow = AppShadows.sm,
    this.hoverShadow = AppShadows.lg,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final double lift;
  final VoidCallback? onTap;
  final List<BoxShadow> restShadow;
  final List<BoxShadow> hoverShadow;

  @override
  State<HoverLift> createState() => _HoverLiftState();
}

class _HoverLiftState extends State<HoverLift> {
  bool _hover = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final still = reduceMotion(context);
    final dy = still ? 0.0 : (_pressed ? -1.0 : (_hover ? -widget.lift : 0.0));
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() {
        _hover = false;
        _pressed = false;
      }),
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : MouseCursor.defer,
      child: GestureDetector(
        onTap: widget.onTap,
        onTapDown: widget.onTap == null
            ? null
            : (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(0, dy, 0),
          decoration: BoxDecoration(
            borderRadius: widget.borderRadius,
            boxShadow: _hover ? widget.hoverShadow : widget.restShadow,
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Shrinks its child a little while pressed: a tactile cue for buttons.
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.child, this.scale = 0.97});

  final Widget child;
  final double scale;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down && !reduceMotion(context) ? widget.scale : 1,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// A soft, repeating ripple ring: used behind the map pin.
class PulseRing extends StatefulWidget {
  const PulseRing({super.key, required this.color, this.size = 72});

  final Color color;
  final double size;

  @override
  State<PulseRing> createState() => _PulseRingState();
}

class _PulseRingState extends State<PulseRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final rings = <Widget>[];
          for (final phase in const [0.0, 0.5]) {
            final t = (_controller.value + phase) % 1;
            rings.add(
              Center(
                child: Container(
                  width: widget.size * (0.25 + 0.75 * t),
                  height: widget.size * (0.25 + 0.75 * t),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.color.withValues(alpha: 0.28 * (1 - t)),
                  ),
                ),
              ),
            );
          }
          return Stack(children: rings);
        },
      ),
    );
  }
}

/// Fades (and lifts slightly) its child back in whenever [trigger] changes,
/// e.g. when switching tabs. The child is never rebuilt from scratch, so
/// tab state survives.
class SwitchFade extends StatefulWidget {
  const SwitchFade({super.key, required this.trigger, required this.child});

  final Object trigger;
  final Widget child;

  @override
  State<SwitchFade> createState() => _SwitchFadeState();
}

class _SwitchFadeState extends State<SwitchFade>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
    value: 1,
  );
  late final Animation<double> _t = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );

  @override
  void didUpdateWidget(SwitchFade old) {
    super.didUpdateWidget(old);
    if (old.trigger != widget.trigger && !reduceMotion(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _t,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: 0.25 + 0.75 * _t.value,
        child: Transform.translate(
          offset: Offset(0, 10 * (1 - _t.value)),
          child: child,
        ),
      ),
    );
  }
}

/// A very slow, endless push-in on photography (a "Ken Burns" drift) that
/// makes hero images feel alive. Still when reduce-motion is on.
class SlowDrift extends StatefulWidget {
  const SlowDrift({
    super.key,
    required this.child,
    this.amount = 0.06,
    this.period = const Duration(seconds: 18),
    this.focus = const Alignment(0.2, -0.2),
  });

  final Widget child;

  /// How far it zooms, as a fraction (0.06 = 6%).
  final double amount;
  final Duration period;
  final Alignment focus;

  @override
  State<SlowDrift> createState() => _SlowDriftState();
}

class _SlowDriftState extends State<SlowDrift>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.period,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: AnimatedBuilder(
        animation: _controller,
        child: widget.child,
        builder: (_, child) => Transform.scale(
          scale:
              1 + widget.amount * Curves.easeInOut.transform(_controller.value),
          alignment: widget.focus,
          child: child,
        ),
      ),
    );
  }
}

/// Moves its child against the scroll a little, so a photo seems to sit
/// deeper than the page. Give it an oversized, clipped child.
class ScrollParallax extends StatefulWidget {
  const ScrollParallax({super.key, required this.child, this.factor = 0.12});

  final Widget child;

  /// Pixels moved per pixel of distance from the viewport centre.
  final double factor;

  @override
  State<ScrollParallax> createState() => _ScrollParallaxState();
}

class _ScrollParallaxState extends State<ScrollParallax> {
  ScrollPosition? _position;
  double _shift = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final position = Scrollable.maybeOf(context, axis: Axis.vertical)?.position;
    if (position != _position) {
      _position?.removeListener(_update);
      _position = position?..addListener(_update);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _update());
  }

  void _update() {
    if (!mounted || reduceMotion(context)) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return;
    final centre = box.localToGlobal(box.size.center(Offset.zero)).dy;
    // The child is scaled 1.25x, leaving 12.5% spare on each edge.
    final limit = box.size.height * 0.11;
    final shift = ((centre - _screenSize(context).height / 2) * -widget.factor)
        .clamp(-limit, limit);
    if ((shift - _shift).abs() > 0.5) setState(() => _shift = shift);
  }

  @override
  void dispose() {
    _position?.removeListener(_update);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: Transform.translate(
        offset: Offset(0, _shift),
        child: Transform.scale(scale: 1.25, child: widget.child),
      ),
    );
  }
}
