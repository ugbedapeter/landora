import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Typography: Poppins throughout. Headings and prices use its heavier
/// weights with tighter tracking; body and UI text use the regular and
/// medium weights. Poppins sets wide, so sizes sit a touch smaller than a
/// narrower face would need.
///
/// Styles carry no colour; colour comes from the active [TextTheme] so the
/// same scale works in light and dark mode.
abstract final class AppTextStyles {
  static TextStyle _heading(
    double size,
    FontWeight weight,
    double height, [
    double letterSpacing = -0.4,
  ]) => GoogleFonts.poppins(
    fontSize: size,
    fontWeight: weight,
    height: height,
    letterSpacing: letterSpacing,
  );

  static TextStyle _body(
    double size,
    FontWeight weight,
    double height, [
    double letterSpacing = 0,
  ]) => GoogleFonts.poppins(
    fontSize: size,
    fontWeight: weight,
    height: height,
    letterSpacing: letterSpacing,
  );

  static TextStyle get displayLarge =>
      _heading(56, FontWeight.w700, 1.08, -1.8);
  static TextStyle get displayMedium =>
      _heading(42, FontWeight.w700, 1.1, -1.2);
  static TextStyle get displaySmall =>
      _heading(33, FontWeight.w700, 1.15, -0.8);
  static TextStyle get headlineLarge =>
      _heading(29, FontWeight.w700, 1.18, -0.6);
  static TextStyle get headlineMedium =>
      _heading(24, FontWeight.w700, 1.22, -0.4);
  static TextStyle get headlineSmall =>
      _heading(20, FontWeight.w600, 1.28, -0.25);
  static TextStyle get titleLarge => _heading(18, FontWeight.w600, 1.32, -0.15);
  static TextStyle get titleMedium =>
      _heading(15.5, FontWeight.w600, 1.38, -0.1);
  static TextStyle get titleSmall => _body(14, FontWeight.w600, 1.42);
  static TextStyle get bodyLarge => _body(15, FontWeight.w400, 1.6);
  static TextStyle get bodyMedium => _body(14, FontWeight.w400, 1.55);
  static TextStyle get bodySmall => _body(12.5, FontWeight.w400, 1.45);
  static TextStyle get labelLarge => _body(14, FontWeight.w600, 1.25, 0);
  static TextStyle get labelMedium => _body(13, FontWeight.w500, 1.25, 0);
  static TextStyle get labelSmall => _body(11, FontWeight.w600, 1.25, 0.2);

  /// Prices are a key data point: bold and tight.
  static TextStyle get price => _heading(19, FontWeight.w700, 1.15, -0.4);

  /// Small uppercase eyebrow above section titles.
  static TextStyle get overline => _body(12, FontWeight.w700, 1.2, 1.4);

  static TextTheme textTheme(Color primary, Color secondary) => TextTheme(
    displayLarge: displayLarge.copyWith(color: primary),
    displayMedium: displayMedium.copyWith(color: primary),
    displaySmall: displaySmall.copyWith(color: primary),
    headlineLarge: headlineLarge.copyWith(color: primary),
    headlineMedium: headlineMedium.copyWith(color: primary),
    headlineSmall: headlineSmall.copyWith(color: primary),
    titleLarge: titleLarge.copyWith(color: primary),
    titleMedium: titleMedium.copyWith(color: primary),
    titleSmall: titleSmall.copyWith(color: primary),
    bodyLarge: bodyLarge.copyWith(color: primary),
    bodyMedium: bodyMedium.copyWith(color: secondary),
    bodySmall: bodySmall.copyWith(color: secondary),
    labelLarge: labelLarge.copyWith(color: primary),
    labelMedium: labelMedium.copyWith(color: primary),
    labelSmall: labelSmall.copyWith(color: secondary),
  );
}
