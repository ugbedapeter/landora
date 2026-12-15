import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoPageTransitionsBuilder;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_dimensions.dart';
import 'app_radius.dart';
import 'app_text_styles.dart';
import 'page_transitions.dart';

/// Brand tokens that Material's [ColorScheme] has no slot for.
@immutable
class LandoraColors extends ThemeExtension<LandoraColors> {
  const LandoraColors({
    required this.textPrimary,
    required this.textSecondary,
    required this.border,
    required this.accent,
    required this.subtleSurface,
    required this.imagePlaceholder,
    required this.success,
  });

  final Color textPrimary;
  final Color textSecondary;
  final Color border;
  final Color accent;

  /// Tinted surface used for chips, icon wells and selected states.
  final Color subtleSurface;
  final Color imagePlaceholder;
  final Color success;

  static const light = LandoraColors(
    textPrimary: AppColors.textPrimary,
    textSecondary: AppColors.textSecondary,
    border: AppColors.border,
    accent: AppColors.accentGold,
    subtleSurface: AppColors.primaryLight,
    imagePlaceholder: AppColors.imagePlaceholder,
    success: AppColors.success,
  );

  static const dark = LandoraColors(
    textPrimary: AppColors.darkTextPrimary,
    textSecondary: AppColors.darkTextSecondary,
    border: AppColors.darkBorder,
    accent: AppColors.accentGold,
    subtleSurface: AppColors.darkPrimaryContainer,
    imagePlaceholder: AppColors.darkSurfaceHigh,
    success: AppColors.darkPrimary,
  );

  @override
  LandoraColors copyWith({
    Color? textPrimary,
    Color? textSecondary,
    Color? border,
    Color? accent,
    Color? subtleSurface,
    Color? imagePlaceholder,
    Color? success,
  }) => LandoraColors(
    textPrimary: textPrimary ?? this.textPrimary,
    textSecondary: textSecondary ?? this.textSecondary,
    border: border ?? this.border,
    accent: accent ?? this.accent,
    subtleSurface: subtleSurface ?? this.subtleSurface,
    imagePlaceholder: imagePlaceholder ?? this.imagePlaceholder,
    success: success ?? this.success,
  );

  @override
  LandoraColors lerp(LandoraColors? other, double t) {
    if (other == null) return this;
    return LandoraColors(
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      border: Color.lerp(border, other.border, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      subtleSurface: Color.lerp(subtleSurface, other.subtleSurface, t)!,
      imagePlaceholder: Color.lerp(
        imagePlaceholder,
        other.imagePlaceholder,
        t,
      )!,
      success: Color.lerp(success, other.success, t)!,
    );
  }
}

abstract final class AppTheme {
  static ThemeData get light => _build(
    brightness: Brightness.light,
    scheme: const ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.primary,
      onPrimary: AppColors.surface,
      primaryContainer: AppColors.primaryLight,
      onPrimaryContainer: AppColors.primaryDeep,
      secondary: AppColors.accentGold,
      onSecondary: AppColors.primaryDeep,
      secondaryContainer: Color(0xFFF4ECDD),
      onSecondaryContainer: Color(0xFF4A3A1C),
      tertiary: AppColors.primaryDeep,
      onTertiary: AppColors.surface,
      error: AppColors.error,
      onError: AppColors.surface,
      errorContainer: AppColors.errorLight,
      onErrorContainer: AppColors.error,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      onSurfaceVariant: AppColors.textSecondary,
      surfaceContainerLowest: AppColors.surface,
      surfaceContainerLow: AppColors.background,
      surfaceContainer: Color(0xFFF2F3EF),
      surfaceContainerHigh: Color(0xFFEDEEEA),
      surfaceContainerHighest: Color(0xFFE7E9E4),
      outline: Color(0xFFC9CEC8),
      outlineVariant: AppColors.border,
      shadow: Color(0xFF101814),
      scrim: Color(0xFF000000),
      inverseSurface: AppColors.primaryDeep,
      onInverseSurface: AppColors.surface,
      inversePrimary: AppColors.primaryLight,
    ),
    scaffold: AppColors.background,
    tokens: LandoraColors.light,
  );

  static ThemeData get dark => _build(
    brightness: Brightness.dark,
    scheme: const ColorScheme(
      brightness: Brightness.dark,
      primary: AppColors.darkPrimary,
      onPrimary: AppColors.primaryDeep,
      primaryContainer: AppColors.darkPrimaryContainer,
      onPrimaryContainer: AppColors.primaryLight,
      secondary: AppColors.accentGold,
      onSecondary: AppColors.primaryDeep,
      secondaryContainer: Color(0xFF3A301F),
      onSecondaryContainer: Color(0xFFF4ECDD),
      tertiary: AppColors.primaryLight,
      onTertiary: AppColors.primaryDeep,
      error: Color(0xFFF2B8B5),
      onError: Color(0xFF601410),
      errorContainer: Color(0xFF3B1513),
      onErrorContainer: Color(0xFFF9DEDC),
      surface: AppColors.darkSurface,
      onSurface: AppColors.darkTextPrimary,
      onSurfaceVariant: AppColors.darkTextSecondary,
      surfaceContainerLowest: AppColors.darkBackground,
      surfaceContainerLow: Color(0xFF131A17),
      surfaceContainer: AppColors.darkSurface,
      surfaceContainerHigh: AppColors.darkSurfaceHigh,
      surfaceContainerHighest: Color(0xFF26312D),
      outline: Color(0xFF45524D),
      outlineVariant: AppColors.darkBorder,
      shadow: Color(0xFF000000),
      scrim: Color(0xFF000000),
      inverseSurface: AppColors.darkTextPrimary,
      onInverseSurface: AppColors.darkBackground,
      inversePrimary: AppColors.primary,
    ),
    scaffold: AppColors.darkBackground,
    tokens: LandoraColors.dark,
  );

  static ThemeData _build({
    required Brightness brightness,
    required ColorScheme scheme,
    required Color scaffold,
    required LandoraColors tokens,
  }) {
    final textTheme = AppTextStyles.textTheme(
      tokens.textPrimary,
      tokens.textSecondary,
    );
    final isDark = brightness == Brightness.dark;

    final inputBorder = OutlineInputBorder(
      borderRadius: AppRadius.brMd,
      borderSide: BorderSide(color: tokens.border),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffold,
      canvasColor: scaffold,
      textTheme: textTheme,
      extensions: [tokens],
      splashFactory: InkSparkle.splashFactory,
      dividerTheme: DividerThemeData(
        color: tokens.border,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scaffold,
        surfaceTintColor: Colors.transparent,
        foregroundColor: tokens.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
        systemOverlayStyle: isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.brLg,
          side: BorderSide(color: tokens.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        hintStyle: AppTextStyles.bodyMedium.copyWith(
          color: tokens.textSecondary,
        ),
        labelStyle: AppTextStyles.bodyMedium.copyWith(
          color: tokens.textSecondary,
        ),
        floatingLabelStyle: AppTextStyles.labelMedium.copyWith(
          color: scheme.primary,
        ),
        prefixIconColor: tokens.textSecondary,
        suffixIconColor: tokens.textSecondary,
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        errorBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: scheme.error, width: 1.6),
        ),
        errorStyle: AppTextStyles.bodySmall.copyWith(color: scheme.error),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style:
            FilledButton.styleFrom(
              backgroundColor: scheme.primary,
              foregroundColor: scheme.onPrimary,
              minimumSize: const Size(64, AppDimensions.buttonHeight),
              padding: const EdgeInsets.symmetric(horizontal: 24),
              shape: const RoundedRectangleBorder(borderRadius: AppRadius.brMd),
              textStyle: AppTextStyles.labelLarge,
              elevation: 0,
              disabledBackgroundColor: scheme.primary.withValues(alpha: 0.32),
              disabledForegroundColor: scheme.onPrimary.withValues(alpha: 0.85),
              animationDuration: const Duration(milliseconds: 220),
            ).copyWith(
              overlayColor: WidgetStateProperty.resolveWith(
                (s) => s.contains(WidgetState.pressed)
                    ? Colors.white.withValues(alpha: 0.12)
                    : s.contains(WidgetState.hovered)
                    ? Colors.white.withValues(alpha: 0.07)
                    : null,
              ),
            ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(64, AppDimensions.buttonHeight),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.brMd),
          textStyle: AppTextStyles.labelLarge,
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: tokens.textPrimary,
          minimumSize: const Size(64, AppDimensions.buttonHeight),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          side: BorderSide(color: tokens.border, width: 1.2),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.brMd),
          textStyle: AppTextStyles.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
          textStyle: AppTextStyles.labelLarge,
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.brSm),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surface,
        selectedColor: scheme.primary,
        side: BorderSide(color: tokens.border),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.brPill),
        // Selected chips sit on the primary colour, so their label flips
        // to onPrimary to stay readable.
        labelStyle: AppTextStyles.labelMedium.copyWith(
          color: WidgetStateColor.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? scheme.onPrimary
                : tokens.textPrimary,
          ),
        ),
        secondaryLabelStyle: AppTextStyles.labelMedium.copyWith(
          color: scheme.onPrimary,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        showCheckmark: false,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: tokens.subtleSurface,
        elevation: 0,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => AppTextStyles.labelSmall.copyWith(
            letterSpacing: 0.1,
            color: states.contains(WidgetState.selected)
                ? scheme.primary
                : tokens.textSecondary,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 24,
            color: states.contains(WidgetState.selected)
                ? scheme.primary
                : tokens.textSecondary,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: tokens.subtleSurface,
        selectedIconTheme: IconThemeData(color: scheme.primary),
        unselectedIconTheme: IconThemeData(color: tokens.textSecondary),
        selectedLabelTextStyle: AppTextStyles.labelMedium.copyWith(
          color: scheme.primary,
        ),
        unselectedLabelTextStyle: AppTextStyles.labelMedium.copyWith(
          color: tokens.textSecondary,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        elevation: 6,
        actionTextColor: AppColors.accentGold,
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        backgroundColor: isDark
            ? AppColors.darkSurfaceHigh
            : AppColors.primaryDeep,
        contentTextStyle: AppTextStyles.bodyMedium.copyWith(
          color: AppColors.surface,
        ),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.brMd),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: tokens.border,
        modalBarrierColor: const Color(0x8C0B1410),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.brXl),
        titleTextStyle: textTheme.headlineSmall,
        contentTextStyle: textTheme.bodyMedium,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: tokens.subtleSurface,
          selectedForegroundColor: scheme.primary,
          side: BorderSide(color: tokens.border),
          textStyle: AppTextStyles.labelMedium,
        ),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: RisePageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: RisePageTransitionsBuilder(),
          TargetPlatform.linux: RisePageTransitionsBuilder(),
          TargetPlatform.windows: RisePageTransitionsBuilder(),
          TargetPlatform.fuchsia: RisePageTransitionsBuilder(),
        },
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: tokens.subtleSurface,
        circularTrackColor: Colors.transparent,
        linearMinHeight: 4,
        borderRadius: AppRadius.brPill,
      ),
      tooltipTheme: TooltipThemeData(
        waitDuration: const Duration(milliseconds: 400),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurfaceHigh : AppColors.primaryDeep,
          borderRadius: AppRadius.brSm,
        ),
        textStyle: AppTextStyles.labelMedium.copyWith(color: AppColors.surface),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? scheme.onPrimary
              : tokens.textSecondary,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? scheme.primary
              : tokens.subtleSurface,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? Colors.transparent
              : tokens.border,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        side: BorderSide(color: scheme.outline, width: 1.5),
      ),
      listTileTheme: ListTileThemeData(
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.brMd),
        iconColor: tokens.textSecondary,
        titleTextStyle: AppTextStyles.titleSmall.copyWith(
          color: tokens.textPrimary,
        ),
        subtitleTextStyle: AppTextStyles.bodySmall.copyWith(
          color: tokens.textSecondary,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shadowColor: const Color(0x33101814),
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.brMd,
          side: BorderSide(color: tokens.border),
        ),
        textStyle: AppTextStyles.bodyMedium.copyWith(color: tokens.textPrimary),
      ),
      menuTheme: MenuThemeData(
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(scheme.surface),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: AppRadius.brMd,
              side: BorderSide(color: tokens.border),
            ),
          ),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: scheme.primary,
        unselectedLabelColor: tokens.textSecondary,
        labelStyle: AppTextStyles.labelLarge,
        unselectedLabelStyle: AppTextStyles.labelLarge.copyWith(
          fontWeight: FontWeight.w500,
        ),
        indicatorColor: scheme.primary,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: tokens.border,
      ),
      scrollbarTheme: ScrollbarThemeData(
        thickness: const WidgetStatePropertyAll(6),
        radius: const Radius.circular(6),
        thumbColor: WidgetStatePropertyAll(
          tokens.textSecondary.withValues(alpha: 0.35),
        ),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: scheme.primary,
        selectionColor: scheme.primary.withValues(alpha: 0.18),
        selectionHandleColor: scheme.primary,
      ),
    );
  }
}
