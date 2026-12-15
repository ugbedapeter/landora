import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/constants/app_images.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/landora_logo.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../providers/onboarding_providers.dart';

class _Slide {
  const _Slide(this.image, this.eyebrow, this.title, this.body);
  final String image;
  final String eyebrow;
  final String title;
  final String body;
}

final _slides = [
  _Slide(
    AppImages.onboardingDiscover,
    'Discover',
    'Homes across Nigeria, in one place',
    'Browse apartments, duplexes, land and short stays from Lekki to Maitama — with real photos and clear pricing.',
  ),
  _Slide(
    AppImages.onboardingAgents,
    'Trust',
    'Work with verified agents',
    'Every verified agent is identity-checked, so you can enquire, book inspections and negotiate with confidence.',
  ),
  _Slide(
    AppImages.onboardingMove,
    'Move',
    'Make your next move with ease',
    'Save favourites, get alerts for new listings and keep every conversation organised until you get the keys.',
  ),
];

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageController = PageController();
  int _page = 0;

  bool get _isLast => _page == _slides.length - 1;

  Future<void> _finish() async {
    await ref.read(onboardingSeenProvider.notifier).complete();
    if (mounted) context.goNamed(RouteNames.welcome);
  }

  void _next() {
    if (_isLast) {
      _finish();
      return;
    }
    _goTo(_page + 1);
  }

  void _goTo(int page) {
    if (_pageController.hasClients) {
      _pageController.animateToPage(
        page,
        duration: AppDurations.slow,
        curve: Curves.easeOutCubic,
      );
    }
    setState(() => _page = page);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 900;
    return Scaffold(
      body: SafeArea(
        child: isWide ? _buildWide(context) : _buildNarrow(context),
      ),
    );
  }

  Widget _buildNarrow(BuildContext context) {
    return Column(
      children: [
        _TopBar(onSkip: _finish, showSkip: !_isLast),
        Expanded(
          child: PageView.builder(
            controller: _pageController,
            itemCount: _slides.length,
            onPageChanged: (p) => setState(() => _page = p),
            itemBuilder: (context, i) => AnimatedBuilder(
              animation: _pageController,
              builder: (context, _) {
                // How far this slide sits from the centre: 0 when settled,
                // ±1 one page away. Drives a gentle parallax while swiping.
                final position =
                    _pageController.hasClients &&
                        _pageController.position.haveDimensions
                    ? _pageController.page ?? _page.toDouble()
                    : _page.toDouble();
                final delta = reduceMotion(context)
                    ? 0.0
                    : (i - position).clamp(-1.0, 1.0);
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xl,
                  ),
                  child: Column(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: AppRadius.brXl,
                          child: Transform.translate(
                            offset: Offset(-delta * 90, 0),
                            child: Transform.scale(
                              scale: 1.18,
                              child: AppNetworkImage(_slides[i].image),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxl),
                      Opacity(
                        opacity: (1 - delta.abs() * 1.4).clamp(0.0, 1.0),
                        child: Transform.translate(
                          offset: Offset(delta * 48, 0),
                          child: _SlideText(slide: _slides[i]),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.xl,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: Row(
            children: [
              _Dots(count: _slides.length, index: _page, onTap: _goTo),
              const Spacer(),
              AppButton(
                label: _isLast ? 'Get started' : 'Next',
                icon: _isLast ? null : Icons.arrow_forward_rounded,
                onPressed: _next,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildWide(BuildContext context) {
    final slide = _slides[_page];
    return Row(
      children: [
        Expanded(
          flex: 6,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 600),
              switchInCurve: Curves.easeOutCubic,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale: Tween(begin: 1.04, end: 1.0).animate(animation),
                  child: child,
                ),
              ),
              child: AppNetworkImage(
                slide.image,
                key: ValueKey(slide.image),
                borderRadius: AppRadius.brXl,
              ),
            ),
          ),
        ),
        Expanded(
          flex: 5,
          child: Column(
            children: [
              _TopBar(onSkip: _finish, showSkip: !_isLast),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xxl,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 360),
                            switchInCurve: Curves.easeOutCubic,
                            layoutBuilder: (current, previous) => Stack(
                              alignment: Alignment.topLeft,
                              children: [...previous, ?current],
                            ),
                            transitionBuilder: (child, animation) =>
                                FadeTransition(
                                  opacity: animation,
                                  child: SlideTransition(
                                    position: Tween(
                                      begin: const Offset(0.06, 0),
                                      end: Offset.zero,
                                    ).animate(animation),
                                    child: child,
                                  ),
                                ),
                            child: _SlideText(
                              key: ValueKey(_page),
                              slide: slide,
                              large: true,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xxxl),
                          Row(
                            children: [
                              _Dots(
                                count: _slides.length,
                                index: _page,
                                onTap: _goTo,
                              ),
                              const Spacer(),
                              AppButton(
                                label: _isLast ? 'Get started' : 'Next',
                                icon: _isLast
                                    ? null
                                    : Icons.arrow_forward_rounded,
                                onPressed: _next,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.onSkip, required this.showSkip});
  final VoidCallback onSkip;
  final bool showSkip;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
      ),
      child: Row(
        children: [
          const LandoraLogo(size: 28),
          const Spacer(),
          AnimatedOpacity(
            opacity: showSkip ? 1 : 0,
            duration: AppDurations.fast,
            child: TextButton(
              onPressed: showSkip ? onSkip : null,
              child: Text(
                'Skip',
                style: TextStyle(color: context.tokens.textSecondary),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SlideText extends StatelessWidget {
  const _SlideText({super.key, required this.slide, this.large = false});
  final _Slide slide;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          slide.eyebrow,
          style: context.text.labelLarge?.copyWith(
            color: context.tokens.accent,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          slide.title,
          style: large
              ? context.text.displaySmall
              : context.text.headlineMedium,
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          slide.body,
          style: context.text.bodyLarge?.copyWith(
            color: context.tokens.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.index, required this.onTap});
  final int count;
  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < count; i++)
          Semantics(
            button: true,
            label: 'Page ${i + 1} of $count',
            selected: i == index,
            child: GestureDetector(
              onTap: () => onTap(i),
              child: AnimatedContainer(
                duration: AppDurations.medium,
                margin: const EdgeInsets.only(right: 6),
                width: i == index ? 24 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: i == index
                      ? context.colors.primary
                      : context.tokens.border,
                  borderRadius: AppRadius.brPill,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
