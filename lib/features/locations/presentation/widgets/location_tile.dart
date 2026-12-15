import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../shared/models/location_area.dart';

/// Photo tile for a popular area with a subtle zoom on hover.
class LocationTile extends StatefulWidget {
  const LocationTile({
    super.key,
    required this.location,
    required this.onTap,
    this.large = false,
  });

  final LocationArea location;
  final VoidCallback onTap;
  final bool large;

  @override
  State<LocationTile> createState() => _LocationTileState();
}

class _LocationTileState extends State<LocationTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final loc = widget.location;
    final stateLabel = loc.state == 'FCT' ? 'FCT (Abuja)' : loc.state;

    return Semantics(
      button: true,
      label: 'Browse properties in ${loc.name}, $stateLabel',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: PressScale(
            scale: 0.97,
            child: ClipRRect(
              borderRadius: AppRadius.brLg,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  AnimatedScale(
                    scale: _hovered ? 1.06 : 1,
                    duration: AppDurations.slow,
                    curve: Curves.easeOut,
                    child: AppNetworkImage(loc.imageUrl),
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x00000000), Color(0xB3000000)],
                        stops: [0.45, 1],
                      ),
                    ),
                  ),
                  // The darkening deepens a touch on hover so the words lift.
                  AnimatedOpacity(
                    opacity: _hovered ? 1 : 0,
                    duration: AppDurations.slow,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x00000000), Color(0x66000000)],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          loc.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              (widget.large
                                      ? AppTextStyles.headlineSmall
                                      : AppTextStyles.titleLarge)
                                  .copyWith(color: AppColors.surface),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          stateLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.surface.withValues(alpha: 0.85),
                          ),
                        ),
                        // "See homes" opens up under the name on hover.
                        AnimatedSize(
                          duration: AppDurations.medium,
                          curve: Curves.easeOutCubic,
                          alignment: Alignment.topLeft,
                          child: _hovered
                              ? Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                    'See homes',
                                    style: AppTextStyles.labelLarge.copyWith(
                                      color: AppColors.accentGold,
                                    ),
                                  ),
                                )
                              : const SizedBox(width: double.infinity),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
