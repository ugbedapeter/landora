import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';

/// Width breakpoints, aligned with Material 3 window size classes.
abstract final class Breakpoints {
  /// Below this: phones (compact).
  static const double tablet = 600;

  /// At or above this: desktop / large web (expanded).
  static const double desktop = 1024;

  /// Very wide screens where we can afford extra columns.
  static const double wide = 1360;
}

enum ScreenSize { mobile, tablet, desktop }

ScreenSize screenSizeForWidth(double width) {
  if (width >= Breakpoints.desktop) return ScreenSize.desktop;
  if (width >= Breakpoints.tablet) return ScreenSize.tablet;
  return ScreenSize.mobile;
}

extension ResponsiveContext on BuildContext {
  double get screenWidth => MediaQuery.sizeOf(this).width;
  ScreenSize get screenSize => screenSizeForWidth(screenWidth);
  bool get isMobile => screenSize == ScreenSize.mobile;
  bool get isTablet => screenSize == ScreenSize.tablet;
  bool get isDesktop => screenSize == ScreenSize.desktop;

  /// Pick a value for the current screen size. Missing values fall back to
  /// the next smaller size.
  T responsive<T>({required T mobile, T? tablet, T? desktop}) =>
      switch (screenSize) {
        ScreenSize.mobile => mobile,
        ScreenSize.tablet => tablet ?? mobile,
        ScreenSize.desktop => desktop ?? tablet ?? mobile,
      };

  /// Horizontal page gutter for the current screen size.
  double get pageGutter => responsive(
    mobile: AppSpacing.lg + 4,
    tablet: AppSpacing.xxl,
    desktop: AppSpacing.xxxl,
  );
}

/// Grid column count for card grids, by available width (not screen width),
/// so grids inside sidebars or rails still size sensibly.
int gridColumnsForWidth(double width, {double minTileWidth = 260}) =>
    (width / minTileWidth).floor().clamp(1, 8);
