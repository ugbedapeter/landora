import 'package:material_ui/material_ui.dart';

/// Landora brand palette.
///
/// Green is the brand anchor but should be used with restraint: primary
/// actions, selected states and small accents. Surfaces stay warm and neutral.
abstract final class AppColors {
  // Brand
  static const Color primary = Color(0xFF174B3A);
  static const Color primaryDeep = Color(0xFF103629);
  static const Color primaryLight = Color(0xFFE6F0E9);
  static const Color accentGold = Color(0xFFC5A46D);

  // Neutrals (light)
  static const Color background = Color(0xFFF8F8F5);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF202522);
  static const Color textSecondary = Color(0xFF747B76);
  static const Color border = Color(0xFFE7EAE6);

  // Neutrals (dark) — derived from the brand greens, never pure black.
  static const Color darkBackground = Color(0xFF0E1412);
  static const Color darkSurface = Color(0xFF161E1B);
  static const Color darkSurfaceHigh = Color(0xFF1E2824);
  static const Color darkTextPrimary = Color(0xFFF1F3F0);
  static const Color darkTextSecondary = Color(0xFFA3ABA6);
  static const Color darkBorder = Color(0xFF2A3531);
  static const Color darkPrimary = Color(0xFF7FB89F);
  static const Color darkPrimaryContainer = Color(0xFF1D3D31);

  // Feedback
  static const Color success = Color(0xFF2E7D5B);
  static const Color warning = Color(0xFFB7791F);
  static const Color error = Color(0xFFB3261E);
  static const Color errorLight = Color(0xFFFBEAE9);

  // Overlays
  static const Color scrim = Color(0x99000000);
  static const Color imagePlaceholder = Color(0xFFEDEFEB);
}
