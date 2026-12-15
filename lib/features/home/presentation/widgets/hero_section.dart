import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_images.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../core/widgets/responsive_layout.dart';
import 'search_panel.dart';

/// Hero photography with headline; the search panel sits inside on wide
/// screens and directly beneath on phones.
class HeroSection extends StatelessWidget {
  const HeroSection({super.key});

  @override
  Widget build(BuildContext context) {
    final isMobile = context.isMobile;
    final headlineStyle = context.responsive(
      mobile: AppTextStyles.headlineLarge.copyWith(fontSize: 30),
      tablet: AppTextStyles.displayMedium,
      desktop: AppTextStyles.displayLarge,
    );

    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Reveal(offset: const Offset(0, 12), child: _TrustPill()),
        SizedBox(height: isMobile ? AppSpacing.md : AppSpacing.xl),
        Reveal(
          delay: const Duration(milliseconds: 120),
          offset: const Offset(0, 26),
          duration: const Duration(milliseconds: 760),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: Semantics(
              header: true,
              child: Text(
                AppConstants.tagline,
                style: headlineStyle.copyWith(color: AppColors.surface),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Reveal(
          delay: const Duration(milliseconds: 260),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Text(
              AppConstants.heroSubtitle,
              style:
                  (isMobile
                          ? AppTextStyles.bodyMedium
                          : AppTextStyles.bodyLarge.copyWith(fontSize: 18))
                      .copyWith(
                        color: AppColors.surface.withValues(alpha: 0.86),
                      ),
            ),
          ),
        ),
      ],
    );

    final image = Stack(
      fit: StackFit.expand,
      children: [
        SlowDrift(
          child: AppNetworkImage(
            isMobile ? AppImages.heroMobile : AppImages.hero,
            semanticLabel: 'Modern Nigerian home',
          ),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [Color(0xB30B1F18), Color(0x330B1F18)],
            ),
          ),
        ),
      ],
    );

    if (isMobile) {
      return ContentContainer(
        child: Column(
          children: [
            ClipRRect(
              borderRadius: AppRadius.brXl,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 340),
                child: Stack(
                  alignment: Alignment.bottomLeft,
                  children: [
                    Positioned.fill(child: image),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.xl,
                        120,
                        AppSpacing.xl,
                        AppSpacing.xl,
                      ),
                      child: copy,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const Reveal(
              delay: Duration(milliseconds: 380),
              child: SearchPanel(elevated: false),
            ),
          ],
        ),
      );
    }

    return ContentContainer(
      child: ClipRRect(
        borderRadius: AppRadius.brXl,
        child: Stack(
          children: [
            Positioned.fill(child: image),
            Padding(
              padding: EdgeInsets.fromLTRB(
                context.responsive(mobile: 24, tablet: 40, desktop: 64),
                context.responsive(mobile: 32, tablet: 56, desktop: 72),
                context.responsive(mobile: 24, tablet: 40, desktop: 64),
                context.responsive(mobile: 24, tablet: 40, desktop: 48),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  copy,
                  SizedBox(
                    height: context.responsive(
                      mobile: 32,
                      tablet: 48,
                      desktop: 56,
                    ),
                  ),
                  const Reveal(
                    delay: Duration(milliseconds: 380),
                    offset: Offset(0, 24),
                    child: SearchPanel(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrustPill extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.14),
        borderRadius: AppRadius.brPill,
        border: Border.all(color: AppColors.surface.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.verified_rounded,
            size: 15,
            color: AppColors.accentGold,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              'Verified listings across ${AppConstants.country}',
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.labelMedium.copyWith(
                color: AppColors.surface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
