import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../shared/extensions/context_extensions.dart';

/// Round translucent button used over photography.
class GalleryIconButton extends StatelessWidget {
  const GalleryIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.size = 44,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface.withValues(alpha: 0.94),
      shape: const CircleBorder(),
      child: SizedBox.square(
        dimension: size,
        child: IconButton(
          tooltip: tooltip,
          padding: EdgeInsets.zero,
          onPressed: onPressed,
          icon: Icon(icon, color: AppColors.textPrimary, size: size * 0.45),
        ),
      ),
    );
  }
}

/// Listing photo gallery: swipeable main image with arrows on pointer
/// devices, an animated thumbnail strip, and a full-screen viewer.
class PropertyGallery extends StatefulWidget {
  const PropertyGallery({
    super.key,
    required this.images,
    required this.title,
    this.topLeft,
    this.topRight,
    this.height,
  });

  final List<String> images;
  final String title;

  /// Overlay controls (back button, favourite…).
  final Widget? topLeft;
  final Widget? topRight;
  final double? height;

  @override
  State<PropertyGallery> createState() => _PropertyGalleryState();
}

class _PropertyGalleryState extends State<PropertyGallery> {
  late final PageController _controller = PageController();
  final ScrollController _thumbs = ScrollController();
  int _index = 0;
  bool _hovering = false;

  double get _thumbWidth => context.isMobile ? 76 : 112;
  double get _thumbHeight => context.isMobile ? 56 : 76;
  static const double _thumbGap = AppSpacing.sm + 2;

  @override
  void dispose() {
    _controller.dispose();
    _thumbs.dispose();
    super.dispose();
  }

  void _goTo(int index) {
    if (index < 0 || index >= widget.images.length) return;
    _controller.animateToPage(
      index,
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeInOutCubic,
    );
  }

  void _onPageChanged(int i) {
    setState(() => _index = i);
    if (!_thumbs.hasClients) return;
    final viewport = _thumbs.position.viewportDimension;
    final target = i * (_thumbWidth + _thumbGap) - (viewport - _thumbWidth) / 2;
    _thumbs.animateTo(
      target.clamp(0, _thumbs.position.maxScrollExtent),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _openFullscreen() async {
    final result = await Navigator.of(context).push<int>(
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black,
        transitionDuration: const Duration(milliseconds: 320),
        pageBuilder: (_, _, _) => FullscreenGallery(
          images: widget.images,
          title: widget.title,
          initialIndex: _index,
        ),
        transitionsBuilder: (_, animation, _, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween(begin: 0.96, end: 1.0).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
    if (result != null && result != _index && mounted) {
      _controller.jumpToPage(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final images = widget.images;
    final height =
        widget.height ??
        context.responsive(mobile: 280.0, tablet: 420.0, desktop: 520.0);
    final multiple = images.length > 1;
    final showArrows = !context.isMobile && multiple;
    final zoom = _hovering && !reduceMotion(context) ? 1.045 : 1.0;

    final main = MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: ClipRRect(
        borderRadius: context.isMobile ? AppRadius.brLg : AppRadius.brXl,
        child: SizedBox(
          height: height,
          child: Stack(
            children: [
              Positioned.fill(
                child: images.isEmpty
                    ? const AppNetworkImage('')
                    : PageView.builder(
                        controller: _controller,
                        itemCount: images.length,
                        onPageChanged: _onPageChanged,
                        itemBuilder: (_, i) => GestureDetector(
                          onTap: _openFullscreen,
                          child: MouseRegion(
                            cursor: SystemMouseCursors.zoomIn,
                            child: AnimatedScale(
                              scale: i == _index ? zoom : 1,
                              duration: const Duration(milliseconds: 1200),
                              curve: Curves.easeOutCubic,
                              child: AppNetworkImage(
                                images[i],
                                semanticLabel:
                                    '${widget.title}, photo ${i + 1} of ${images.length}',
                              ),
                            ),
                          ),
                        ),
                      ),
              ),
              // Soft top and bottom shading so overlay controls stay legible.
              const Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [0, 0.22, 0.7, 1],
                        colors: [
                          Color(0x33000000),
                          Color(0x00000000),
                          Color(0x00000000),
                          Color(0x40000000),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (widget.topLeft != null)
                Positioned(left: 12, top: 12, child: widget.topLeft!),
              if (widget.topRight != null)
                Positioned(right: 12, top: 12, child: widget.topRight!),
              if (showArrows) ...[_arrow(left: true), _arrow(left: false)],
              if (images.isNotEmpty)
                Positioned(
                  right: 14,
                  bottom: 14,
                  child: _Counter(
                    index: _index,
                    total: images.length,
                    onTap: _openFullscreen,
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    if (!multiple) return main;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        main,
        SizedBox(height: context.isMobile ? AppSpacing.sm + 2 : AppSpacing.md),
        SizedBox(
          height: _thumbHeight + 4,
          child: ListView.separated(
            controller: _thumbs,
            scrollDirection: Axis.horizontal,
            itemCount: images.length,
            separatorBuilder: (_, _) => const SizedBox(width: _thumbGap),
            itemBuilder: (_, i) => _Thumb(
              url: images[i],
              index: i,
              width: _thumbWidth,
              selected: i == _index,
              onTap: () => _goTo(i),
            ),
          ),
        ),
      ],
    );
  }

  Widget _arrow({required bool left}) {
    final enabled = left ? _index > 0 : _index < widget.images.length - 1;
    final shift = _hovering || reduceMotion(context) ? 0.0 : (left ? -8 : 8);
    return Positioned(
      left: left ? 16 : null,
      right: left ? null : 16,
      top: 0,
      bottom: 0,
      child: Center(
        child: AnimatedOpacity(
          duration: AppDurations.medium,
          opacity: !enabled ? 0.0 : (_hovering ? 1.0 : 0.75),
          child: AnimatedSlide(
            duration: AppDurations.slow,
            curve: Curves.easeOutCubic,
            offset: Offset(shift / 44, 0),
            child: GalleryIconButton(
              icon: left
                  ? Icons.chevron_left_rounded
                  : Icons.chevron_right_rounded,
              tooltip: left ? 'Previous photo' : 'Next photo',
              onPressed: enabled ? () => _goTo(_index + (left ? -1 : 1)) : null,
            ),
          ),
        ),
      ),
    );
  }
}

/// "3 / 8" pill; the number rolls when the photo changes.
class _Counter extends StatelessWidget {
  const _Counter({
    required this.index,
    required this.total,
    required this.onTap,
  });

  final int index;
  final int total;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = AppTextStyles.labelSmall.copyWith(
      color: AppColors.surface,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Material(
      color: const Color(0x8C0B1410),
      borderRadius: AppRadius.brPill,
      child: InkWell(
        borderRadius: AppRadius.brPill,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.photo_library_outlined,
                size: 14,
                color: AppColors.surface,
              ),
              const SizedBox(width: 6),
              ClipRect(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 280),
                  transitionBuilder: (child, a) => SlideTransition(
                    position: Tween(
                      begin: const Offset(0, 0.8),
                      end: Offset.zero,
                    ).animate(a),
                    child: FadeTransition(opacity: a, child: child),
                  ),
                  child: Text(
                    '${index + 1}',
                    key: ValueKey(index),
                    style: style,
                  ),
                ),
              ),
              Text(' / $total', style: style),
            ],
          ),
        ),
      ),
    );
  }
}

class _Thumb extends StatefulWidget {
  const _Thumb({
    required this.url,
    required this.index,
    required this.width,
    required this.selected,
    required this.onTap,
  });

  final String url;
  final int index;
  final double width;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_Thumb> createState() => _ThumbState();
}

class _ThumbState extends State<_Thumb> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    return Semantics(
      button: true,
      selected: selected,
      label: 'Show photo ${widget.index + 1}',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            width: widget.width,
            margin: const EdgeInsets.symmetric(vertical: 2),
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              borderRadius: AppRadius.brMd,
              border: Border.all(
                color: selected
                    ? context.tokens.textPrimary
                    : Colors.transparent,
                width: 2,
              ),
            ),
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 280),
              opacity: selected || _hover ? 1 : 0.62,
              child: ClipRRect(
                borderRadius: AppRadius.brSm,
                child: AnimatedScale(
                  duration: const Duration(milliseconds: 420),
                  curve: Curves.easeOutCubic,
                  scale: _hover && !selected ? 1.08 : 1,
                  child: AppNetworkImage(widget.url),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Full-screen, zoomable photo viewer. Pops with the last viewed index.
class FullscreenGallery extends StatefulWidget {
  const FullscreenGallery({
    super.key,
    required this.images,
    required this.title,
    this.initialIndex = 0,
  });

  final List<String> images;
  final String title;
  final int initialIndex;

  @override
  State<FullscreenGallery> createState() => _FullscreenGalleryState();
}

class _FullscreenGalleryState extends State<FullscreenGallery> {
  late final PageController _controller = PageController(
    initialPage: widget.initialIndex,
  );
  late int _index = widget.initialIndex;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _step(int delta) {
    final next = _index + delta;
    if (next < 0 || next >= widget.images.length) return;
    _controller.animateToPage(
      next,
      duration: AppDurations.medium,
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final images = widget.images;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _step(-1),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () => _step(1),
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            Navigator.of(context).pop(_index),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: Colors.black,
          body: SafeArea(
            child: Stack(
              children: [
                PageView.builder(
                  controller: _controller,
                  itemCount: images.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (_, i) => InteractiveViewer(
                    minScale: 1,
                    maxScale: 4,
                    child: Center(
                      child: AppNetworkImage(
                        images[i],
                        fit: BoxFit.contain,
                        semanticLabel: '${widget.title}, photo ${i + 1}',
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  top: 12,
                  right: 16,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${_index + 1} of ${images.length}',
                          style: AppTextStyles.labelMedium.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ),
                      GalleryIconButton(
                        icon: Icons.close_rounded,
                        tooltip: 'Close',
                        onPressed: () => Navigator.of(context).pop(_index),
                      ),
                    ],
                  ),
                ),
                if (!context.isMobile && images.length > 1) ...[
                  Positioned(
                    left: 16,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: GalleryIconButton(
                        icon: Icons.chevron_left_rounded,
                        tooltip: 'Previous photo',
                        onPressed: _index > 0 ? () => _step(-1) : null,
                      ),
                    ),
                  ),
                  Positioned(
                    right: 16,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: GalleryIconButton(
                        icon: Icons.chevron_right_rounded,
                        tooltip: 'Next photo',
                        onPressed: _index < images.length - 1
                            ? () => _step(1)
                            : null,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
