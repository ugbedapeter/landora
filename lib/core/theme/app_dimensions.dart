import 'package:material_ui/material_ui.dart';

abstract final class AppDimensions {
  /// Maximum width of page content on large screens.
  static const double maxContentWidth = 1240;

  /// Maximum width for single-column forms (auth, settings).
  static const double maxFormWidth = 440;

  static const double buttonHeight = 52;
  static const double buttonHeightSmall = 40;
  static const double inputHeight = 52;
  static const double desktopHeaderHeight = 76;
  static const double mobileAppBarHeight = 64;
  static const double iconSm = 16;
  static const double iconMd = 20;
  static const double iconLg = 24;
  static const double avatarSm = 32;
  static const double avatarMd = 48;
  static const double avatarLg = 72;

  /// Width of a property card inside horizontal carousels.
  static const double carouselCardWidth = 290;
}

/// Soft, layered shadows. Kept subtle so cards feel lifted, not floating.
abstract final class AppShadows {
  static const List<BoxShadow> sm = [
    BoxShadow(color: Color(0x0A101814), blurRadius: 6, offset: Offset(0, 2)),
  ];
  static const List<BoxShadow> md = [
    BoxShadow(color: Color(0x0D101814), blurRadius: 18, offset: Offset(0, 6)),
    BoxShadow(color: Color(0x08101814), blurRadius: 4, offset: Offset(0, 1)),
  ];
  static const List<BoxShadow> lg = [
    BoxShadow(color: Color(0x14101814), blurRadius: 40, offset: Offset(0, 16)),
    BoxShadow(color: Color(0x0A101814), blurRadius: 8, offset: Offset(0, 2)),
  ];
}

abstract final class AppDurations {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration medium = Duration(milliseconds: 250);
  static const Duration slow = Duration(milliseconds: 400);
}
