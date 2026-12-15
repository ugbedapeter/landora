import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_images.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/landora_logo.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../authentication/presentation/widgets/auth_layout.dart';
import '../../../authentication/providers/auth_providers.dart';

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void continueAsGuest() {
      ref.read(guestModeProvider.notifier).enable();
      context.goNamed(RouteNames.home);
    }

    final actions = _WelcomeActions(onGuest: continueAsGuest);

    if (MediaQuery.sizeOf(context).width >= 900) {
      return AuthLayout(
        showBack: false,
        imageUrl: AppImages.hero,
        title: 'Welcome to Landora',
        subtitle: 'Create an account to save homes, message agents and book inspections — or start exploring right away.',
        child: actions,
      );
    }

    // Mobile: full-bleed photography with actions on a sheet.
    return Scaffold(
      backgroundColor: AppColors.primaryDeep,
      body: _MobileWelcome(actions: actions),
    );
  }
}

/// The app's first impression on phones: the photo drifts slowly, the
/// headline rises in line by line, then the actions arrive on a sheet.
/// Scrolls rather than clipping on short screens.
class _MobileWelcome extends StatefulWidget {
  const _MobileWelcome({required this.actions});
  final Widget actions;

  @override
  State<_MobileWelcome> createState() => _MobileWelcomeState();
}

class _MobileWelcomeState extends State<_MobileWelcome>
    with TickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  late final AnimationController _drift = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 18),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _intro.value = 1;
      _drift.stop();
    } else {
      if (!_intro.isAnimating && _intro.value == 0) _intro.forward();
      if (!_drift.isAnimating) _drift.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    _drift.dispose();
    super.dispose();
  }

  /// A slice of the intro, eased.
  Animation<double> _part(double begin, double end) => CurvedAnimation(
    parent: _intro,
    curve: Interval(begin, end, curve: Curves.easeOutCubic),
  );

  Widget _rise(Animation<double> a, Widget child, {double dy = 24}) =>
      AnimatedBuilder(
        animation: a,
        child: child,
        builder: (_, child) => Opacity(
          opacity: a.value,
          child: Transform.translate(
            offset: Offset(0, dy * (1 - a.value)),
            child: child,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedBuilder(
          animation: _drift,
          builder: (_, child) => Transform.scale(
            scale: 1.06 + 0.06 * Curves.easeInOut.transform(_drift.value),
            alignment: const Alignment(0.2, -0.3),
            child: child,
          ),
          child: AppNetworkImage(AppImages.heroMobile),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x66000000), Color(0x00000000), Color(0xE60B1F18)],
              stops: [0, 0.28, 0.72],
            ),
          ),
        ),
        SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _rise(
                        _part(0, 0.4),
                        const Padding(
                          padding: EdgeInsets.all(AppSpacing.xl),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: LandoraLogo(size: 30, onDark: true),
                          ),
                        ),
                        dy: -12,
                      ),
                      const Spacer(),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xl,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _rise(
                              _part(0.1, 0.55),
                              Text(
                                AppConstants.tagline,
                                style: AppTextStyles.displaySmall.copyWith(
                                  color: AppColors.surface,
                                  fontSize: 34,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            _rise(
                              _part(0.22, 0.68),
                              Text(
                                AppConstants.heroSubtitle,
                                style: AppTextStyles.bodyLarge.copyWith(
                                  color: AppColors.surface.withValues(
                                    alpha: 0.85,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      _rise(
                        _part(0.38, 1),
                        Container(
                          margin: const EdgeInsets.fromLTRB(
                            AppSpacing.md,
                            0,
                            AppSpacing.md,
                            AppSpacing.md,
                          ),
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          decoration: BoxDecoration(
                            color: context.colors.surface,
                            borderRadius: AppRadius.brXl,
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x40000000),
                                blurRadius: 40,
                                offset: Offset(0, 16),
                              ),
                            ],
                          ),
                          child: widget.actions,
                        ),
                        dy: 60,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _WelcomeActions extends StatelessWidget {
  const _WelcomeActions({required this.onGuest});
  final VoidCallback onGuest;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        AppButton(
          label: 'Create account',
          expand: true,
          onPressed: () => context.pushNamed(RouteNames.register),
        ),
        const SizedBox(height: AppSpacing.md),
        AppButton.secondary(
          label: 'Sign in',
          expand: true,
          onPressed: () => context.pushNamed(RouteNames.login),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppButton.text(
          label: 'Continue as guest',
          expand: true,
          onPressed: onGuest,
        ),
      ],
    );
  }
}
