import 'dart:math' as math;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/landora_logo.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../core/widgets/responsive_layout.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../domain/info_pages.dart';

/// Goes back if there's somewhere to go, else home.
void leaveInfoPage(BuildContext context) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.goNamed(RouteNames.home);
  }
}

/// Opens an info page on top of the current one, so back returns here.
void openInfoPage(BuildContext context, InfoPage page) =>
    context.pushNamed(page.routeName);

/// Frame shared by every info page: a pinned bar whose logo gives way to
/// the page title once the hero scrolls away, the hero, the body, and
/// links to the other pages.
class InfoPageScaffold extends StatelessWidget {
  const InfoPageScaffold({
    super.key,
    required this.page,
    required this.hero,
    required this.body,
    this.showRelated = true,
  });

  final InfoPage page;
  final Widget hero;
  final Widget body;
  final bool showRelated;

  @override
  Widget build(BuildContext context) {
    final isMobile = context.isMobile;
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            toolbarHeight: 60,
            titleSpacing: 0,
            leading: IconButton(
              tooltip: 'Back',
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => leaveInfoPage(context),
            ),
            title: _BarTitle(label: page.label),
          ),
          SliverToBoxAdapter(
            child: ContentContainer(
              verticalPadding: isMobile ? AppSpacing.xs : AppSpacing.md,
              child: hero,
            ),
          ),
          SliverToBoxAdapter(
            child: ContentContainer(
              verticalPadding: isMobile ? AppSpacing.xl : AppSpacing.xxxl,
              child: body,
            ),
          ),
          if (showRelated)
            SliverToBoxAdapter(child: RelatedInfoPages(current: page)),
          SliverToBoxAdapter(
            child: SizedBox(
              height: AppSpacing.huge + MediaQuery.paddingOf(context).bottom,
            ),
          ),
        ],
      ),
    );
  }
}

/// The logo while the hero is in view; the page title after.
class _BarTitle extends StatefulWidget {
  const _BarTitle({required this.label});
  final String label;

  @override
  State<_BarTitle> createState() => _BarTitleState();
}

class _BarTitleState extends State<_BarTitle> {
  ScrollPosition? _position;
  bool _scrolled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final position = Scrollable.maybeOf(context)?.position;
    if (position != _position) {
      _position?.removeListener(_update);
      _position = position?..addListener(_update);
    }
  }

  void _update() {
    final scrolled = (_position?.pixels ?? 0) > 180;
    if (scrolled != _scrolled) setState(() => _scrolled = scrolled);
  }

  @override
  void dispose() {
    _position?.removeListener(_update);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: AppDurations.slow,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, a) => FadeTransition(
        opacity: a,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, 0.35),
            end: Offset.zero,
          ).animate(a),
          child: child,
        ),
      ),
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.centerLeft,
        children: [...previous, ?current],
      ),
      child: _scrolled
          ? Text(
              widget.label,
              key: const ValueKey('title'),
              style: context.text.titleMedium,
              overflow: TextOverflow.ellipsis,
            )
          : const SizedBox(
              key: ValueKey('logo'),
              height: 26,
              child: LandoraLogo(),
            ),
    );
  }
}

/// Deep-green banner that opens each page: an eyebrow, a large title, a
/// short summary and optional extras (a search field, a date…). Slow gold
/// rings drift behind it.
class InfoHero extends StatelessWidget {
  const InfoHero({
    super.key,
    required this.icon,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    this.meta,
    this.child,
  });

  final IconData icon;
  final String eyebrow;
  final String title;
  final String subtitle;

  /// Small print under the summary, e.g. "Last updated …".
  final String? meta;

  /// Extra content at the bottom of the banner.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final isMobile = context.isMobile;
    final titleStyle = context.responsive(
      mobile: AppTextStyles.headlineLarge.copyWith(fontSize: 30),
      tablet: AppTextStyles.displaySmall,
      desktop: AppTextStyles.displayMedium,
    );
    final pad = context.responsive(mobile: 24.0, tablet: 44.0, desktop: 64.0);

    return Reveal(
      scale: 0.97,
      duration: const Duration(milliseconds: 700),
      offset: const Offset(0, 16),
      child: SizedBox(
        width: double.infinity,
        child: ClipRRect(
          borderRadius: AppRadius.brXl,
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.primaryDeep, AppColors.primary],
              ),
            ),
            child: Stack(
              children: [
                Positioned.fill(child: _HeroRings(icon: icon)),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    pad,
                    isMobile ? 32 : 56,
                    pad,
                    isMobile ? 28 : 52,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Reveal(
                        delay: const Duration(milliseconds: 120),
                        offset: const Offset(0, 10),
                        child: _Eyebrow(icon: icon, label: eyebrow),
                      ),
                      SizedBox(
                        height: isMobile ? AppSpacing.lg : AppSpacing.xl,
                      ),
                      Reveal(
                        delay: const Duration(milliseconds: 220),
                        offset: const Offset(0, 24),
                        duration: const Duration(milliseconds: 760),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 720),
                          child: Semantics(
                            header: true,
                            child: Text(
                              title,
                              style: titleStyle.copyWith(
                                color: AppColors.surface,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Reveal(
                        delay: const Duration(milliseconds: 340),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 600),
                          child: Text(
                            subtitle,
                            style:
                                (isMobile
                                        ? AppTextStyles.bodyMedium
                                        : AppTextStyles.bodyLarge.copyWith(
                                            fontSize: 17,
                                          ))
                                    .copyWith(
                                      color: AppColors.surface.withValues(
                                        alpha: 0.82,
                                      ),
                                    ),
                          ),
                        ),
                      ),
                      if (meta != null) ...[
                        const SizedBox(height: AppSpacing.lg),
                        Reveal(
                          delay: const Duration(milliseconds: 420),
                          child: Text(
                            meta!,
                            style: AppTextStyles.labelMedium.copyWith(
                              color: AppColors.accentGold,
                            ),
                          ),
                        ),
                      ],
                      if (child != null) ...[
                        SizedBox(
                          height: isMobile ? AppSpacing.xl : AppSpacing.xxl,
                        ),
                        Reveal(
                          delay: const Duration(milliseconds: 460),
                          offset: const Offset(0, 20),
                          child: child!,
                        ),
                      ],
                    ],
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

class _Eyebrow extends StatelessWidget {
  const _Eyebrow({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.1),
        borderRadius: AppRadius.brPill,
        border: Border.all(color: AppColors.surface.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppColors.accentGold),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              label.toUpperCase(),
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.overline.copyWith(
                color: AppColors.surface,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Concentric gold rings anchored top-right that breathe very slowly, with
/// the page's icon drawn large and faint among them.
class _HeroRings extends StatefulWidget {
  const _HeroRings({required this.icon});
  final IconData icon;

  @override
  State<_HeroRings> createState() => _HeroRingsState();
}

class _HeroRingsState extends State<_HeroRings>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 9),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, c) {
          final size = math.min(c.maxWidth * 0.55, 420.0);
          return Stack(
            children: [
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (_, _) => CustomPaint(
                    painter: _RingsPainter(
                      Curves.easeInOut.transform(_controller.value),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: -size * 0.12,
                bottom: -size * 0.18,
                child: Icon(
                  widget.icon,
                  size: size * 0.7,
                  color: AppColors.surface.withValues(alpha: 0.045),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _RingsPainter extends CustomPainter {
  const _RingsPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width * 0.96, size.height * 0.04);
    final base = math.max(size.width, size.height) * 0.16;
    for (var i = 0; i < 6; i++) {
      final r = base * (1 + i * 0.62) * (1 + 0.035 * t * (i + 1) / 6);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = AppColors.accentGold.withValues(
          alpha: (0.22 - i * 0.03).clamp(0.03, 1),
        );
      canvas.drawCircle(centre, r, paint);
    }
    // A soft glow where the rings meet.
    canvas.drawCircle(
      centre,
      base * 1.4,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.accentGold.withValues(alpha: 0.16 + 0.05 * t),
            AppColors.accentGold.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: centre, radius: base * 1.4)),
    );
  }

  @override
  bool shouldRepaint(_RingsPainter old) => old.t != t;
}

/// Small numbered heading used through long pages: "01  Title".
class InfoHeading extends StatelessWidget {
  const InfoHeading({
    super.key,
    required this.title,
    this.number,
    this.subtitle,
  });

  final String title;
  final int? number;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (number != null) ...[
          Text(
            number!.toString().padLeft(2, '0'),
            style: AppTextStyles.overline.copyWith(
              color: context.tokens.accent,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
        Semantics(
          header: true,
          child: Text(
            title,
            style: context.responsive(
              mobile: context.text.headlineSmall,
              desktop: context.text.headlineMedium,
            ),
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: AppSpacing.sm),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Text(
              subtitle!,
              style: context.text.bodyLarge?.copyWith(
                color: context.tokens.textSecondary,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Renders an [InfoSection]'s paragraphs, bullet lists and callouts.
class InfoBlocks extends StatelessWidget {
  const InfoBlocks({super.key, required this.blocks});
  final List<InfoBlock> blocks;

  @override
  Widget build(BuildContext context) {
    final body = context.text.bodyLarge?.copyWith(
      color: context.tokens.textSecondary,
      height: 1.7,
      fontSize: context.isMobile ? 14.5 : 15.5,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, block) in blocks.indexed) ...[
          if (i > 0) const SizedBox(height: AppSpacing.md),
          switch (block) {
            InfoParagraph(:final text) => Text(text, style: body),
            InfoBullets(:final items) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final item in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 9, right: 12),
                          child: Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: context.colors.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        Expanded(child: Text(item, style: body)),
                      ],
                    ),
                  ),
              ],
            ),
            InfoCallout(:final text, :final icon) => InfoNote(
              icon: icon,
              text: text,
            ),
          },
        ],
      ],
    );
  }
}

/// A tinted note with an icon.
class InfoNote extends StatelessWidget {
  const InfoNote({
    super.key,
    required this.text,
    this.icon = Icons.info_outline_rounded,
    this.color,
  });

  final String text;
  final IconData icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.colors.primary;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.07),
        borderRadius: AppRadius.brMd,
        border: Border(left: BorderSide(color: c, width: 3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: c),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              text,
              style: context.text.bodyMedium?.copyWith(
                color: context.tokens.textPrimary,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A long legal document with a contents list. On desktop the contents
/// stay in view beside the text and follow the section being read; on
/// smaller screens they fold into an "On this page" card.
class LegalDocument extends StatefulWidget {
  const LegalDocument({super.key, required this.intro, required this.sections});

  final String intro;
  final List<InfoSection> sections;

  @override
  State<LegalDocument> createState() => _LegalDocumentState();
}

class _LegalDocumentState extends State<LegalDocument> {
  final _rowKey = GlobalKey();
  final _contentsKey = GlobalKey();
  late final _keys = {for (final s in widget.sections) s.id: GlobalKey()};
  ScrollPosition? _position;
  String? _active;
  double _shift = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final position = Scrollable.maybeOf(context)?.position;
    if (position != _position) {
      _position?.removeListener(_update);
      _position = position?..addListener(_update);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _update());
  }

  @override
  void dispose() {
    _position?.removeListener(_update);
    super.dispose();
  }

  /// The viewport's render box: positions are measured against it.
  RenderBox? get _viewport =>
      Scrollable.maybeOf(context)?.context.findRenderObject() as RenderBox?;

  double? _topOf(GlobalKey key) {
    final box = key.currentContext?.findRenderObject() as RenderBox?;
    final viewport = _viewport;
    if (box == null || viewport == null || !box.attached) return null;
    return box.localToGlobal(Offset.zero, ancestor: viewport).dy;
  }

  double get _stickTop => 60 + MediaQuery.paddingOf(context).top + 24;

  void _update() {
    if (!mounted) return;
    // The section being read: the last one whose heading has passed the
    // top of the reading area.
    String? active = widget.sections.first.id;
    for (final s in widget.sections) {
      final top = _topOf(_keys[s.id]!);
      if (top != null && top <= _stickTop + 60) active = s.id;
    }
    // Keep the desktop contents pinned while the row is on screen.
    var shift = 0.0;
    final rowTop = _topOf(_rowKey);
    final rowBox = _rowKey.currentContext?.findRenderObject() as RenderBox?;
    final listBox =
        _contentsKey.currentContext?.findRenderObject() as RenderBox?;
    if (rowTop != null &&
        rowBox != null &&
        rowBox.hasSize &&
        listBox != null &&
        listBox.hasSize) {
      final maxShift = math.max(0.0, rowBox.size.height - listBox.size.height);
      shift = (_stickTop - rowTop).clamp(0.0, maxShift);
    }
    if (active != _active || (shift - _shift).abs() > 0.5) {
      setState(() {
        _active = active;
        _shift = shift;
      });
    }
  }

  Future<void> _jumpTo(String id) async {
    final top = _topOf(_keys[id]!);
    final position = _position;
    if (top == null || position == null) return;
    final target = (position.pixels + top - _stickTop + 8).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    await position.animateTo(
      target,
      duration: reduceMotion(context)
          ? Duration.zero
          : const Duration(milliseconds: 700),
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWide = context.isDesktop;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Reveal(
          child: Text(
            widget.intro,
            style: context.text.bodyLarge?.copyWith(
              fontSize: context.isMobile ? 15.5 : 17,
              height: 1.7,
            ),
          ),
        ),
        if (!isWide) ...[
          const SizedBox(height: AppSpacing.xl),
          Reveal(
            child: _FoldingContents(sections: widget.sections, onTap: _jumpTo),
          ),
        ],
        for (final (i, s) in widget.sections.indexed) ...[
          SizedBox(height: context.isMobile ? AppSpacing.xxl : AppSpacing.xxxl),
          Reveal(
            key: _keys[s.id],
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InfoHeading(title: s.title, number: i + 1),
                const SizedBox(height: AppSpacing.lg),
                InfoBlocks(blocks: s.blocks),
              ],
            ),
          ),
        ],
      ],
    );

    if (!isWide) return content;
    return Row(
      key: _rowKey,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 260,
          child: Transform.translate(
            offset: Offset(0, _shift),
            child: Reveal(
              offset: const Offset(-24, 0),
              child: _ContentsList(
                key: _contentsKey,
                sections: widget.sections,
                active: _active,
                onTap: _jumpTo,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.huge),
        Expanded(
          child: Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: content,
            ),
          ),
        ),
      ],
    );
  }
}

/// Desktop contents: a rail that lights the current section.
class _ContentsList extends StatelessWidget {
  const _ContentsList({
    super.key,
    required this.sections,
    required this.active,
    required this.onTap,
  });

  final List<InfoSection> sections;
  final String? active;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'ON THIS PAGE',
          style: AppTextStyles.overline.copyWith(
            color: context.tokens.textSecondary,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        for (final s in sections)
          _ContentsLink(
            label: s.title,
            active: s.id == active,
            onTap: () => onTap(s.id),
          ),
      ],
    );
  }
}

class _ContentsLink extends StatefulWidget {
  const _ContentsLink({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  State<_ContentsLink> createState() => _ContentsLinkState();
}

class _ContentsLinkState extends State<_ContentsLink> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final on = widget.active;
    final color = on
        ? context.colors.primary
        : (_hover ? context.tokens.textPrimary : context.tokens.textSecondary);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Row(
          children: [
            AnimatedContainer(
              duration: AppDurations.medium,
              curve: Curves.easeOutCubic,
              width: 2,
              height: on ? 28 : 20,
              color: on ? context.colors.primary : context.tokens.border,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: AnimatedDefaultTextStyle(
                  duration: AppDurations.medium,
                  style: (context.text.bodyMedium ?? const TextStyle())
                      .copyWith(
                        color: color,
                        fontWeight: on ? FontWeight.w600 : FontWeight.w400,
                      ),
                  child: Text(widget.label),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Phone/tablet contents: a card that opens to list every section.
class _FoldingContents extends StatefulWidget {
  const _FoldingContents({required this.sections, required this.onTap});

  final List<InfoSection> sections;
  final ValueChanged<String> onTap;

  @override
  State<_FoldingContents> createState() => _FoldingContentsState();
}

class _FoldingContentsState extends State<_FoldingContents> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final still = reduceMotion(context);
    return Material(
      color: context.tokens.subtleSurface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.brLg,
        side: BorderSide(color: context.tokens.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            key: const Key('legal-contents-toggle'),
            onTap: () => setState(() => _open = !_open),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                children: [
                  Icon(
                    Icons.toc_rounded,
                    size: 20,
                    color: context.colors.primary,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text('On this page', style: context.text.titleSmall),
                  ),
                  Text(
                    '${widget.sections.length} sections',
                    style: context.text.bodySmall,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  AnimatedRotation(
                    turns: _open ? 0.5 : 0,
                    duration: AppDurations.medium,
                    child: const Icon(Icons.expand_more_rounded),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: still ? Duration.zero : AppDurations.slow,
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: !_open
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.sm,
                      0,
                      AppSpacing.sm,
                      AppSpacing.sm,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (i, s) in widget.sections.indexed)
                          InkWell(
                            borderRadius: AppRadius.brSm,
                            onTap: () {
                              setState(() => _open = false);
                              widget.onTap(s.id);
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm,
                                vertical: AppSpacing.sm + 2,
                              ),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 32,
                                    child: Text(
                                      (i + 1).toString().padLeft(2, '0'),
                                      style: AppTextStyles.overline.copyWith(
                                        color: context.tokens.accent,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      s.title,
                                      style: context.text.bodyMedium?.copyWith(
                                        color: context.tokens.textPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// A question that opens smoothly to show its answer.
class FaqTile extends StatefulWidget {
  const FaqTile({
    super.key,
    required this.question,
    required this.answer,
    this.initiallyOpen = false,
  });

  final String question;
  final String answer;
  final bool initiallyOpen;

  @override
  State<FaqTile> createState() => _FaqTileState();
}

class _FaqTileState extends State<FaqTile> {
  late bool _open = widget.initiallyOpen;

  @override
  Widget build(BuildContext context) {
    final still = reduceMotion(context);
    return AnimatedContainer(
      duration: AppDurations.medium,
      curve: Curves.easeOutCubic,
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      decoration: BoxDecoration(
        color: _open ? context.colors.surface : context.tokens.subtleSurface,
        borderRadius: AppRadius.brLg,
        border: Border.all(
          color: _open
              ? context.colors.primary.withValues(alpha: 0.45)
              : context.tokens.border,
        ),
        boxShadow: _open ? AppShadows.md : const [],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              borderRadius: AppRadius.brLg,
              onTap: () => setState(() => _open = !_open),
              child: Semantics(
                expanded: _open,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg + 2,
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.question,
                          style: context.text.titleSmall?.copyWith(
                            fontSize: 15,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      AnimatedContainer(
                        duration: AppDurations.medium,
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _open
                              ? context.colors.primary
                              : context.colors.primary.withValues(alpha: 0.08),
                        ),
                        child: AnimatedRotation(
                          turns: _open ? 0.125 : 0,
                          duration: AppDurations.medium,
                          curve: Curves.easeOutCubic,
                          child: Icon(
                            Icons.add_rounded,
                            size: 18,
                            color: _open
                                ? context.colors.onPrimary
                                : context.colors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            ClipRect(
              child: AnimatedSize(
                duration: still ? Duration.zero : AppDurations.slow,
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: AnimatedOpacity(
                  opacity: _open ? 1 : 0,
                  duration: AppDurations.slow,
                  child: _open
                      ? Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.lg + 2,
                            0,
                            AppSpacing.xxl + 8,
                            AppSpacing.lg + 2,
                          ),
                          child: Text(
                            widget.answer,
                            style: context.text.bodyMedium?.copyWith(
                              height: 1.65,
                            ),
                          ),
                        )
                      : const SizedBox(width: double.infinity),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// An icon in a soft rounded tile.
class InfoIconTile extends StatelessWidget {
  const InfoIconTile({
    super.key,
    required this.icon,
    this.size = 48,
    this.color,
  });

  final IconData icon;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.colors.primary;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(icon, color: c, size: size * 0.48),
    );
  }
}

/// A bordered card that lifts on hover; [onTap] makes it a link.
class InfoCard extends StatelessWidget {
  const InfoCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(AppSpacing.xl),
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return HoverLift(
      onTap: onTap,
      borderRadius: AppRadius.brLg,
      lift: onTap == null ? 2 : 4,
      restShadow: const [],
      hoverShadow: AppShadows.md,
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: AppRadius.brLg,
          border: Border.all(color: context.tokens.border),
        ),
        child: child,
      ),
    );
  }
}

/// Lays [children] out in as many columns as fit, each at least
/// [minTileWidth] wide, revealing them in turn.
class InfoGrid extends StatelessWidget {
  const InfoGrid({
    super.key,
    required this.children,
    this.minTileWidth = 260,
    this.maxColumns = 3,
    this.spacing = AppSpacing.lg,
  });

  final List<Widget> children;
  final double minTileWidth;
  final int maxColumns;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final cols = gridColumnsForWidth(
          c.maxWidth,
          minTileWidth: minTileWidth,
        ).clamp(1, maxColumns);
        final w = (c.maxWidth - spacing * (cols - 1)) / cols;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final (i, child) in children.indexed)
              SizedBox(
                width: w,
                child: Reveal(
                  delay: Duration(
                    milliseconds: 80 * (i % cols) + 40 * (i ~/ cols),
                  ),
                  child: child,
                ),
              ),
          ],
        );
      },
    );
  }
}

/// "More from Landora": cards linking to the other info pages.
class RelatedInfoPages extends StatelessWidget {
  const RelatedInfoPages({super.key, required this.current});
  final InfoPage current;

  @override
  Widget build(BuildContext context) {
    final pages = InfoPage.values.where((p) => p != current).toList();
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.tokens.subtleSurface,
        border: Border(top: BorderSide(color: context.tokens.border)),
      ),
      child: ContentContainer(
        verticalPadding: context.isMobile ? AppSpacing.xxl : AppSpacing.huge,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Reveal(child: InfoHeading(title: 'More from Landora')),
            const SizedBox(height: AppSpacing.xl),
            InfoGrid(
              minTileWidth: 220,
              maxColumns: 5,
              spacing: AppSpacing.md,
              children: [
                for (final p in pages)
                  InfoCard(
                    key: Key('related-${p.name}'),
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    onTap: () => context.pushReplacementNamed(p.routeName),
                    child: Row(
                      children: [
                        InfoIconTile(icon: p.icon, size: 40),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(p.label, style: context.text.titleSmall),
                              const SizedBox(height: 2),
                              Text(
                                p.blurb,
                                style: context.text.bodySmall,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 18,
                          color: context.tokens.textSecondary,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The dark closing banner with a headline and actions.
class InfoCtaBand extends StatelessWidget {
  const InfoCtaBand({
    super.key,
    required this.title,
    required this.message,
    required this.actions,
  });

  final String title;
  final String message;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final isMobile = context.isMobile;
    return Reveal(
      scale: 0.96,
      duration: const Duration(milliseconds: 700),
      child: ClipRRect(
        borderRadius: AppRadius.brXl,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.bottomLeft,
              end: Alignment.topRight,
              colors: [AppColors.primaryDeep, AppColors.primary],
            ),
          ),
          child: Stack(
            children: [
              const Positioned.fill(
                child: _HeroRings(icon: Icons.home_work_outlined),
              ),
              Padding(
                padding: EdgeInsets.all(
                  isMobile ? AppSpacing.xl : AppSpacing.huge,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: Text(
                        title,
                        style:
                            (isMobile
                                    ? AppTextStyles.headlineMedium
                                    : AppTextStyles.headlineLarge)
                                .copyWith(color: AppColors.surface),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: Text(
                        message,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.surface.withValues(alpha: 0.8),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Wrap(
                      spacing: AppSpacing.md,
                      runSpacing: AppSpacing.md,
                      children: actions,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Gold primary button for dark banners.
class GoldButton extends StatelessWidget {
  const GoldButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final style = FilledButton.styleFrom(
      backgroundColor: AppColors.accentGold,
      foregroundColor: AppColors.primaryDeep,
      minimumSize: const Size(0, AppDimensions.buttonHeight),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
    );
    return PressScale(
      child: icon == null
          ? FilledButton(onPressed: onPressed, style: style, child: Text(label))
          : FilledButton.icon(
              onPressed: onPressed,
              style: style,
              icon: Icon(icon, size: 18),
              label: Text(label),
            ),
    );
  }
}

/// Outlined white button for dark banners.
class GhostButton extends StatelessWidget {
  const GhostButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final style = OutlinedButton.styleFrom(
      foregroundColor: AppColors.surface,
      side: BorderSide(color: AppColors.surface.withValues(alpha: 0.6)),
      minimumSize: const Size(0, AppDimensions.buttonHeight),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
    );
    return PressScale(
      child: icon == null
          ? OutlinedButton(
              onPressed: onPressed,
              style: style,
              child: Text(label),
            )
          : OutlinedButton.icon(
              onPressed: onPressed,
              style: style,
              icon: Icon(icon, size: 18),
              label: Text(label),
            ),
    );
  }
}
