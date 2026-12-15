import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../shared/enums/ad_placement.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/models/advertisement.dart';
import '../../../views/providers/view_providers.dart';
import '../../providers/platform_providers.dart';

/// Renders the live advertisements for [placement], or nothing. Always
/// labelled "Sponsored". Failures stay silent: an ad never blocks a page.
///
/// With more than one live ad they rotate every [interval], with dots to
/// show which is showing; swiping or tapping a dot changes it by hand.
class AdSlot extends ConsumerWidget {
  const AdSlot({
    super.key,
    required this.placement,
    this.padding = EdgeInsets.zero,
    this.interval = const Duration(seconds: 5),
  });

  final AdPlacement placement;
  final EdgeInsetsGeometry padding;
  final Duration interval;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ads = ref.watch(liveAdsProvider(placement)).value ?? const [];
    if (ads.isEmpty) return const SizedBox.shrink();
    final tracker = ref.read(viewTrackerProvider);
    return Padding(
      padding: padding,
      child: ads.length == 1
          ? _Shown(
              key: ValueKey(ads.single.id),
              ad: ads.single,
              onShown: tracker.ad,
              child: AdCard(ad: ads.single),
            )
          : AdCarousel(ads: ads, interval: interval, onShown: tracker.ad),
    );
  }
}

/// Several ads in one slot, changing every [interval].
class AdCarousel extends StatefulWidget {
  const AdCarousel({
    super.key,
    required this.ads,
    this.interval = const Duration(seconds: 5),
    this.onShown,
  });

  final List<Advertisement> ads;
  final Duration interval;

  /// Called once for each ad as it comes into view (to count views).
  final ValueChanged<Advertisement>? onShown;

  @override
  State<AdCarousel> createState() => _AdCarouselState();
}

class _AdCarouselState extends State<AdCarousel> {
  int _index = 0;
  int _direction = 1;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _restart();
  }

  @override
  void didUpdateWidget(AdCarousel old) {
    super.didUpdateWidget(old);
    if (_index >= widget.ads.length) _index = 0;
    if (old.interval != widget.interval) _restart();
  }

  /// Starts the clock again, so a manual change gets a full [interval].
  void _restart() {
    _timer?.cancel();
    _timer = Timer.periodic(widget.interval, (_) => _step(1, manual: false));
  }

  void _step(int by, {bool manual = true}) {
    if (!mounted || widget.ads.length < 2) return;
    _go((_index + by) % widget.ads.length, manual: manual);
  }

  void _go(int i, {bool manual = true}) {
    if (i == _index) return;
    setState(() {
      _direction = i > _index || (i == 0 && _index == widget.ads.length - 1)
          ? 1
          : -1;
      _index = i;
    });
    if (manual) _restart();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = widget.ads[_index];
    final still = reduceMotion(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GestureDetector(
          onHorizontalDragEnd: (d) {
            final v = d.primaryVelocity ?? 0;
            if (v.abs() > 200) _step(v < 0 ? 1 : -1);
          },
          child: AnimatedSize(
            duration: still ? Duration.zero : AppDurations.slow,
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: AnimatedSwitcher(
              duration: still
                  ? Duration.zero
                  : const Duration(milliseconds: 450),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              layoutBuilder: (current, previous) => Stack(
                alignment: Alignment.topCenter,
                children: [...previous, ?current],
              ),
              transitionBuilder: (child, animation) {
                final incoming = child.key == ValueKey(ad.id);
                final from = Offset(0.08 * _direction * (incoming ? 1 : -1), 0);
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween(
                      begin: from,
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                );
              },
              child: _Shown(
                key: ValueKey(ad.id),
                ad: ad,
                onShown: widget.onShown,
                child: AdCard(ad: ad),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        _AdDots(count: widget.ads.length, index: _index, onTap: _go),
      ],
    );
  }
}

/// Reports [ad] to [onShown] when it first appears.
class _Shown extends StatefulWidget {
  const _Shown({
    super.key,
    required this.ad,
    required this.onShown,
    required this.child,
  });

  final Advertisement ad;
  final ValueChanged<Advertisement>? onShown;
  final Widget child;

  @override
  State<_Shown> createState() => _ShownState();
}

class _ShownState extends State<_Shown> {
  @override
  void initState() {
    super.initState();
    widget.onShown?.call(widget.ad);
  }

  @override
  void didUpdateWidget(_Shown old) {
    super.didUpdateWidget(old);
    if (old.ad.id != widget.ad.id) widget.onShown?.call(widget.ad);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Page dots: the current one stretches into a pill.
class _AdDots extends StatelessWidget {
  const _AdDots({
    required this.count,
    required this.index,
    required this.onTap,
  });

  final int count;
  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Advert ${index + 1} of $count',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < count; i++)
            GestureDetector(
              key: Key('ad-dot-$i'),
              behavior: HitTestBehavior.opaque,
              onTap: () => onTap(i),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 3,
                  vertical: AppSpacing.xs,
                ),
                child: AnimatedContainer(
                  duration: AppDurations.medium,
                  curve: Curves.easeOutCubic,
                  width: i == index ? 20 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    borderRadius: AppRadius.brPill,
                    color: i == index
                        ? context.colors.primary
                        : context.tokens.border,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class AdCard extends StatelessWidget {
  const AdCard({super.key, required this.ad});
  final Advertisement ad;

  Future<void> _open() async {
    final url = Uri.tryParse(ad.targetUrl ?? '');
    if (url != null && url.scheme == 'https') {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasLink = (ad.targetUrl ?? '').startsWith('https://');
    return Semantics(
      container: true,
      label: 'Sponsored: ${ad.title}',
      child: Material(
        color: context.tokens.subtleSurface,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.brLg,
          side: BorderSide(color: context.tokens.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: hasLink ? _open : null,
          child: Row(
            children: [
              if (ad.imageUrl?.isNotEmpty ?? false)
                SizedBox(
                  width: 120,
                  height: 96,
                  child: AppNetworkImage(ad.imageUrl!),
                ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SPONSORED',
                        style: context.text.labelSmall?.copyWith(
                          color: context.tokens.textSecondary,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        ad.title,
                        style: context.text.titleSmall,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (ad.body.isNotEmpty)
                        Text(
                          ad.body,
                          style: context.text.bodySmall,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
              ),
              if (hasLink)
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.md),
                  child: Icon(
                    Icons.open_in_new_rounded,
                    size: 18,
                    color: context.colors.primary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The administrators' announcement, when one is set.
class AnnouncementBanner extends ConsumerWidget {
  const AnnouncementBanner({super.key, this.padding = EdgeInsets.zero});

  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text =
        ref.watch(platformSettingsProvider).value?.announcement.trim() ?? '';
    if (text.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: padding,
      child: Material(
        color: context.colors.secondaryContainer,
        borderRadius: AppRadius.brMd,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              Icon(
                Icons.campaign_outlined,
                size: 18,
                color: context.colors.onSecondaryContainer,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  text,
                  style: context.text.bodySmall?.copyWith(
                    color: context.colors.onSecondaryContainer,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
