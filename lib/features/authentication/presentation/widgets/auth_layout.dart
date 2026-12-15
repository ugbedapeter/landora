import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_images.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/landora_logo.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../shared/extensions/context_extensions.dart';

/// Shared frame for welcome and auth screens.
///
/// Wide screens: photography panel on the left, form on the right.
/// Narrow screens: single scrolling column with the logo on top.
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.child,
    this.title,
    this.subtitle,
    this.showBack = true,
    this.imageUrl,
  });

  final Widget child;
  final String? title;
  final String? subtitle;
  final bool showBack;
  final String? imageUrl;

  static const _splitBreakpoint = 900.0;

  @override
  Widget build(BuildContext context) {
    final isSplit = MediaQuery.sizeOf(context).width >= _splitBreakpoint;

    final form = _FormColumn(
      title: title,
      subtitle: subtitle,
      showBack: showBack,
      showLogo: !isSplit,
      child: child,
    );

    if (!isSplit) {
      return Scaffold(body: SafeArea(child: form));
    }

    return Scaffold(
      body: Row(
        children: [
          Expanded(
            flex: 5,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: _ImagePanel(imageUrl: imageUrl ?? AppImages.auth),
            ),
          ),
          Expanded(flex: 4, child: SafeArea(child: form)),
        ],
      ),
    );
  }
}

class _FormColumn extends StatelessWidget {
  const _FormColumn({
    required this.child,
    required this.title,
    required this.subtitle,
    required this.showBack,
    required this.showLogo,
  });

  final Widget child;
  final String? title;
  final String? subtitle;
  final bool showBack;
  final bool showLogo;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (showBack || showLogo)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.sm,
              AppSpacing.sm,
              AppSpacing.lg,
              0,
            ),
            child: Row(
              children: [
                if (showBack)
                  IconButton(
                    tooltip: 'Back',
                    icon: const Icon(Icons.arrow_back_rounded),
                    onPressed: () => context.canPop()
                        ? context.pop()
                        : context.go('/welcome'),
                  )
                else
                  const SizedBox(width: AppSpacing.sm),
                const Spacer(),
                if (showLogo) const LandoraLogo(size: 28),
              ],
            ),
          ),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.xl,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppDimensions.maxFormWidth,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (title != null) ...[
                      Reveal(
                        offset: const Offset(0, 14),
                        child: Semantics(
                          header: true,
                          child: Text(
                            title!,
                            style: context.text.headlineLarge,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    if (subtitle != null) ...[
                      Reveal(
                        delay: const Duration(milliseconds: 90),
                        offset: const Offset(0, 14),
                        child: Text(
                          subtitle!,
                          style: context.text.bodyLarge?.copyWith(
                            color: context.tokens.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxl),
                    ],
                    Reveal(
                      delay: const Duration(milliseconds: 180),
                      offset: const Offset(0, 18),
                      child: child,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ImagePanel extends StatelessWidget {
  const _ImagePanel({required this.imageUrl});
  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: AppRadius.brXl,
      child: Stack(
        fit: StackFit.expand,
        children: [
          SlowDrift(child: AppNetworkImage(imageUrl)),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x33000000),
                  Color(0x00000000),
                  Color(0xB3000000),
                ],
                stops: [0, 0.4, 1],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.xxxl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const LandoraLogo(size: 36, onDark: true),
                const Spacer(),
                Text(
                  AppConstants.tagline,
                  style: AppTextStyles.displaySmall.copyWith(
                    color: AppColors.surface,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Text(
                    AppConstants.heroSubtitle,
                    style: AppTextStyles.bodyLarge.copyWith(
                      color: AppColors.surface.withValues(alpha: 0.85),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
