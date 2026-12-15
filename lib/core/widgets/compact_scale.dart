import 'dart:math' as math;
import 'dart:ui' show DisplayFeature;

import 'package:material_ui/material_ui.dart';

import '../utils/responsive.dart';

/// Shrinks the whole interface on phone-sized screens, like zooming a
/// browser out, so type, icons, spacing and cards all sit a size smaller.
///
/// Children are laid out on a larger virtual canvas (the real size divided
/// by the scale) and painted scaled down. Everything inside, including
/// dialogs, sheets and snack bars, sees the virtual size through
/// [MediaQuery], so layout code needs no changes. Tablets and desktops are
/// left untouched, and the virtual width never crosses the tablet
/// breakpoint, so a phone always gets the phone layout.
class CompactScale extends StatelessWidget {
  const CompactScale({super.key, required this.child});

  /// How large the interface is drawn on phones (1 = unchanged).
  static const double phoneScale = 0.86;

  final Widget child;

  /// The scale used for a screen [width] logical pixels wide.
  static double scaleForWidth(double width) {
    if (width <= 0 || width >= Breakpoints.tablet) return 1;
    // Keep the virtual width just under the tablet breakpoint.
    return math.min(1, math.max(phoneScale, width / (Breakpoints.tablet - 1)));
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final scale = scaleForWidth(mq.size.width);
    if (scale >= 1) return child;

    final virtual = mq.size / scale;
    EdgeInsets s(EdgeInsets e) => e / scale;
    return MediaQuery(
      data: mq.copyWith(
        size: virtual,
        devicePixelRatio: mq.devicePixelRatio * scale,
        padding: s(mq.padding),
        viewPadding: s(mq.viewPadding),
        viewInsets: s(mq.viewInsets),
        systemGestureInsets: s(mq.systemGestureInsets),
        displayFeatures: [
          for (final f in mq.displayFeatures)
            DisplayFeature(
              bounds: Rect.fromLTRB(
                f.bounds.left / scale,
                f.bounds.top / scale,
                f.bounds.right / scale,
                f.bounds.bottom / scale,
              ),
              type: f.type,
              state: f.state,
            ),
        ],
      ),
      child: FittedBox(
        fit: BoxFit.contain,
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: virtual.width,
          height: virtual.height,
          child: child,
        ),
      ),
    );
  }
}
