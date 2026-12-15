import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_names.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/landora_logo.dart';
import '../../authentication/providers/auth_providers.dart';
import '../../onboarding/providers/onboarding_providers.dart';

/// Brand moment while auth state restores; then routes to onboarding,
/// welcome, or straight home for returning signed-in users.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  static const minimumDisplay = Duration(milliseconds: 1400);

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  @override
  void initState() {
    super.initState();
    unawaited(_decide());
  }

  Future<void> _decide() async {
    final results = await Future.wait<Object?>([
      Future<void>.delayed(SplashScreen.minimumDisplay),
      ref
          .read(authStateProvider.future)
          .timeout(const Duration(seconds: 5), onTimeout: () => null)
          .catchError((Object _) => null),
    ]);
    if (!mounted) return;

    final user = results[1];
    final onboardingSeen = ref.read(onboardingSeenProvider);
    if (!onboardingSeen) {
      context.goNamed(RouteNames.onboarding);
    } else if (user != null) {
      context.goNamed(RouteNames.home);
    } else {
      context.goNamed(RouteNames.welcome);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    return Scaffold(
      backgroundColor: AppColors.primaryDeep,
      body: Center(
        child: FadeTransition(
          opacity: fade,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, 0.06),
              end: Offset.zero,
            ).animate(fade),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const LandoraLogo(size: 52, onDark: true),
                const SizedBox(height: 20),
                Text(
                  AppConstants.tagline,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.surface.withValues(alpha: 0.72),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
