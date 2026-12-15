import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../extensions/context_extensions.dart';

/// Trust marker for verified agents and listings.
class VerifiedBadge extends StatelessWidget {
  const VerifiedBadge({
    super.key,
    this.compact = false,
    this.onImage = false,
    this.label = 'Verified',
  });

  final String label;

  /// Icon only.
  final bool compact;

  /// Solid white pill for use over photography.
  final bool onImage;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.primary;
    if (compact) {
      return Tooltip(
        message: label,
        child: Icon(Icons.verified_rounded, size: 18, color: color),
      );
    }
    return Semantics(
      label: label,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: onImage ? AppColors.surface : context.tokens.subtleSurface,
          borderRadius: AppRadius.brPill,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.verified_rounded,
              size: 14,
              color: onImage ? AppColors.primary : color,
            ),
            const SizedBox(width: 4),
            Flexible(
              child: ExcludeSemantics(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.labelSmall?.copyWith(
                    color: onImage ? AppColors.primary : color,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
