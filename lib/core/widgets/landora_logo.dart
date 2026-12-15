import 'package:material_ui/material_ui.dart';

import '../../shared/extensions/context_extensions.dart';
import '../constants/app_constants.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_text_styles.dart';

/// Wordmark + monogram. [onDark] renders it for photo/green backgrounds.
class LandoraLogo extends StatelessWidget {
  const LandoraLogo({
    super.key,
    this.size = 32,
    this.onDark = false,
    this.showWordmark = true,
  });

  final double size;
  final bool onDark;
  final bool showWordmark;

  @override
  Widget build(BuildContext context) {
    final markColor = onDark ? AppColors.surface : context.colors.primary;
    final markForeground = onDark
        ? AppColors.primaryDeep
        : context.colors.onPrimary;
    final textColor = onDark ? AppColors.surface : context.tokens.textPrimary;

    return Semantics(
      label: AppConstants.appName,
      // Scales down instead of overflowing in tight app bars.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: markColor,
                borderRadius: BorderRadius.circular(size * 0.3),
              ),
              alignment: Alignment.center,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(
                    Icons.roofing_rounded,
                    size: size * 0.62,
                    color: markForeground,
                  ),
                  Positioned(
                    right: size * 0.16,
                    top: size * 0.18,
                    child: Container(
                      width: size * 0.14,
                      height: size * 0.14,
                      decoration: const BoxDecoration(
                        color: AppColors.accentGold,
                        borderRadius: AppRadius.brPill,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (showWordmark) ...[
              SizedBox(width: size * 0.32),
              ExcludeSemantics(
                child: Text(
                  'Landora',
                  maxLines: 1,
                  style: AppTextStyles.titleLarge.copyWith(
                    fontSize: size * 0.68,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                    color: textColor,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
