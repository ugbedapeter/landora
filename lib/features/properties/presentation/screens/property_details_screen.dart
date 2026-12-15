import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/utils/share_links.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/feedback_widgets.dart';
import '../../../../core/widgets/landora_logo.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../core/widgets/responsive_layout.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../shared/enums/listing_status.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/models/agent_profile.dart';
import '../../../../shared/models/property.dart';
import '../../../../shared/widgets/verified_badge.dart';
import '../../../agent/presentation/widgets/agent_card.dart';
import '../../../agent/providers/agent_providers.dart';
import '../../../authentication/presentation/widgets/sign_in_prompt.dart';
import '../../../favourites/presentation/widgets/favourite_button.dart';
import '../../../inspections/presentation/widgets/schedule_inspection_sheet.dart';
import '../../../messaging/presentation/widgets/contact_agent_sheet.dart';
import '../../../reports/presentation/widgets/report_sheet.dart';
import '../../../views/providers/view_providers.dart';
import '../../providers/property_providers.dart';
import '../widgets/property_card.dart';
import '../widgets/property_gallery.dart';
import '../widgets/property_sections.dart';

/// Public listing page, opened above the tab shell.
class PropertyDetailsScreen extends ConsumerWidget {
  const PropertyDetailsScreen({super.key, required this.propertyId});

  final String propertyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(propertyDetailsProvider(propertyId));
    final property = async.value;
    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 450),
        switchInCurve: Curves.easeOutCubic,
        child: async.when(
          loading: () => const _DetailsSkeleton(key: ValueKey('loading')),
          error: (e, _) => SafeArea(
            key: const ValueKey('error'),
            child: EmptyState(
              icon: Icons.home_work_outlined,
              title: 'Listing unavailable',
              message: e is NotFoundFailure
                  ? 'This listing may have been sold, rented or taken down.'
                  : describeError(e),
              actionLabel: 'Browse properties',
              onAction: () => context.goNamed(RouteNames.properties),
            ),
          ),
          data: (p) => _CountsView(
            key: ValueKey(p.id),
            property: p,
            child: PropertyDetailsView(key: ValueKey(p.id), property: p),
          ),
        ),
      ),
      bottomNavigationBar: property != null && context.isMobile
          ? _MobileActionBar(property: property)
          : null,
    );
  }
}

/// Counts a visit to the listing's page (once a day per viewer; the
/// agent's own visits and their listing preview don't count).
class _CountsView extends ConsumerStatefulWidget {
  const _CountsView({super.key, required this.property, required this.child});

  final Property property;
  final Widget child;

  @override
  ConsumerState<_CountsView> createState() => _CountsViewState();
}

class _CountsViewState extends ConsumerState<_CountsView> {
  @override
  void initState() {
    super.initState();
    ref.read(viewTrackerProvider).listing(widget.property);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

void _leave(BuildContext context) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.goNamed(RouteNames.properties);
  }
}

/// Contact, inspection and sharing actions, shared by every layout.
class _Actions {
  const _Actions(this.context, this.ref, this.property);
  final BuildContext context;
  final WidgetRef ref;
  final Property property;

  bool _isOwnListing(String userId) => userId == property.agentId;

  void contact() {
    final user = requireSignIn(context, ref, 'Sign in to contact the agent.');
    if (user == null) return;
    if (_isOwnListing(user.id)) {
      context.showSnack('This is your listing.');
      return;
    }
    final agent = ref.read(agentByIdProvider(property.agentId)).value;
    showContactAgentSheet(
      context,
      property: property,
      agent: agent,
      user: user,
    );
  }

  void inspect() {
    final user = requireSignIn(
      context,
      ref,
      'Sign in to schedule an inspection.',
    );
    if (user == null) return;
    if (_isOwnListing(user.id)) {
      context.showSnack('This is your listing.');
      return;
    }
    showScheduleInspectionSheet(context, property: property, user: user);
  }

  ShareLinks get _links => ref.read(shareLinksProvider);

  /// Copies a link to the listing that anyone can open. Without a website
  /// to link to (an app built without `PUBLIC_SITE_URL`), copies a short
  /// summary instead.
  Future<void> share() async {
    final p = property;
    final link = _links.property(p.id);
    final price = p.price > 0 ? Formatters.naira(p.price) : '';
    final text =
        link ?? '${p.title} · $price · ${p.locationLabel} — on Landora';
    final copied = await copyToClipboard(text);
    if (!context.mounted) return;
    if (!copied) {
      context.showSnack(
        'Couldn’t copy on this browser. Copy the address bar instead.',
        isError: true,
      );
      return;
    }
    context.showSnack(
      link != null
          ? 'Link copied. Share it anywhere.'
          : 'Listing details copied.',
    );
  }

  /// Label for [share]: what it actually does.
  String get shareLabel => _links.canLink ? 'Copy link' : 'Copy details';

  void report() => reportListing(context, ref, property);

  /// Phone numbers are shown to signed-in visitors only.
  bool canRevealPhone() =>
      requireSignIn(context, ref, 'Sign in to see the agent’s number.') != null;

  Future<void> call(String phone) async {
    final ok = await launchUrl(Uri(scheme: 'tel', path: phone));
    if (!ok && context.mounted) {
      context.showSnack('Couldn’t start a call on this device.');
    }
  }
}

/// The listing page content. With [preview], interactive actions and
/// related listings are hidden (used by the agent's listing preview).
class PropertyDetailsView extends ConsumerWidget {
  const PropertyDetailsView({
    super.key,
    required this.property,
    this.preview = false,
  });

  final Property property;
  final bool preview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = property;
    final agent = ref.watch(agentByIdProvider(p.agentId)).value;
    final isWide = context.isDesktop;
    final isMobile = context.isMobile;
    final actions = _Actions(context, ref, p);

    final gallery = PropertyGallery(
      images: p.imageUrls,
      title: p.title,
      topLeft: isMobile && !preview
          ? GalleryIconButton(
              icon: Icons.arrow_back_rounded,
              tooltip: 'Back',
              onPressed: () => _leave(context),
            )
          : null,
      topRight: isMobile && !preview
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                GalleryIconButton(
                  key: const Key('gallery-copy-link'),
                  icon: Icons.link_rounded,
                  tooltip: actions.shareLabel,
                  onPressed: actions.share,
                ),
                const SizedBox(width: AppSpacing.sm),
                FavouriteButton(propertyId: p.id, size: 44),
              ],
            )
          : null,
    );

    final details = DetailsTable(rows: propertyDetailRows(p));
    var step = 0;
    Widget staged(Widget child) => Reveal(
      delay: Duration(milliseconds: 90 * step++),
      child: child,
    );

    final agentPanel = _AgentPanel(
      property: p,
      agent: agent,
      actions: actions,
      preview: preview,
      showSaveShare: isWide,
    );

    final main = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        staged(_Summary(property: p, actions: actions, preview: preview)),
        const SizedBox(height: AppSpacing.xl),
        if (!isMobile) ...[
          KeyStats(property: p),
          const SizedBox(height: AppSpacing.xxl),
        ],
        staged(
          DetailsCard(
            title: 'About this property',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (p.description.isEmpty)
                  Text(
                    'No description provided.',
                    style: context.text.bodyMedium,
                  )
                else
                  ExpandableText(p.description),
                if (isWide) ...[
                  const SizedBox(height: AppSpacing.xl),
                  Divider(height: 1, color: context.tokens.border),
                  const SizedBox(height: AppSpacing.xs),
                  details,
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Reveal(
          child: DetailsCard(
            title: 'Amenities',
            child: AmenitiesGrid(amenityIds: p.amenities),
          ),
        ),
        if (!isWide) ...[
          const SizedBox(height: AppSpacing.xl),
          Reveal(
            child: DetailsCard(title: 'Property details', child: details),
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        Reveal(
          child: DetailsCard(
            title: isMobile ? 'Approximate location' : 'Location',
            child: LocationMap(property: p),
          ),
        ),
        if (!isWide) ...[
          const SizedBox(height: AppSpacing.xl),
          Reveal(child: agentPanel),
          const SizedBox(height: AppSpacing.lg),
          Reveal(child: _SafetyCard(onReport: preview ? null : actions.report)),
        ],
      ],
    );

    return CustomScrollView(
      slivers: [
        if (!isMobile && !preview)
          SliverToBoxAdapter(
            child: SafeArea(
              bottom: false,
              child: _WideTopBar(property: p, actions: actions),
            ),
          ),
        SliverToBoxAdapter(
          child: SafeArea(
            bottom: false,
            top: isMobile && !preview,
            child: ContentContainer(
              verticalPadding: isMobile ? AppSpacing.sm : AppSpacing.xs,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!isMobile && !preview) ...[
                    _Breadcrumbs(property: p),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  Reveal(
                    offset: const Offset(0, 16),
                    duration: const Duration(milliseconds: 800),
                    child: gallery,
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: ContentContainer(
            verticalPadding: isMobile ? AppSpacing.lg : AppSpacing.xxl,
            child: isWide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: main),
                      const SizedBox(width: AppSpacing.xxl + 8),
                      SizedBox(
                        width: 400,
                        child: Reveal(
                          delay: const Duration(milliseconds: 220),
                          offset: const Offset(32, 0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              agentPanel,
                              const SizedBox(height: AppSpacing.lg),
                              _SafetyCard(
                                onReport: preview ? null : actions.report,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  )
                : main,
          ),
        ),
        if (!preview) _SimilarSliver(property: p),
        const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.huge)),
      ],
    );
  }
}

class _WideTopBar extends StatelessWidget {
  const _WideTopBar({required this.property, required this.actions});
  final Property property;
  final _Actions actions;

  @override
  Widget build(BuildContext context) {
    return ContentContainer(
      verticalPadding: AppSpacing.md,
      child: Row(
        children: [
          TextButton.icon(
            onPressed: () => _leave(context),
            icon: const Icon(Icons.arrow_back_rounded, size: 18),
            label: const Text('Back'),
          ),
          const SizedBox(width: AppSpacing.lg),
          Flexible(
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: () => context.goNamed(RouteNames.home),
                child: const SizedBox(height: 28, child: LandoraLogo()),
              ),
            ),
          ),
          const Spacer(),
          IconButton(
            tooltip: 'Report listing',
            onPressed: actions.report,
            icon: const Icon(Icons.flag_outlined, size: 20),
          ),
          IconButton(
            tooltip: actions.shareLabel,
            onPressed: actions.share,
            icon: const Icon(Icons.link_rounded, size: 20),
          ),
          const SizedBox(width: AppSpacing.xs),
          FavouriteButton(propertyId: property.id, size: 40),
        ],
      ),
    );
  }
}

class _Breadcrumbs extends StatelessWidget {
  const _Breadcrumbs({required this.property});
  final Property property;

  @override
  Widget build(BuildContext context) {
    final muted = context.text.bodySmall;
    Widget link(String label, VoidCallback onTap) => MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Text(label, style: muted),
      ),
    );
    Widget sep() => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Icon(
        Icons.chevron_right_rounded,
        size: 16,
        color: context.tokens.textSecondary,
      ),
    );
    return Row(
      children: [
        link('Home', () => context.goNamed(RouteNames.home)),
        sep(),
        link(
          property.transactionType.label,
          () => context.goNamed(RouteNames.properties),
        ),
        sep(),
        Flexible(
          child: Text(
            property.title,
            style: muted?.copyWith(
              color: context.tokens.textPrimary,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

String _priceCaption(TransactionType t) => switch (t) {
  TransactionType.sale => 'Asking price',
  TransactionType.rent || TransactionType.lease => 'Per year',
  TransactionType.shortlet => 'Per night',
};

class _Summary extends StatelessWidget {
  const _Summary({
    required this.property,
    required this.actions,
    required this.preview,
  });

  final Property property;
  final _Actions actions;
  final bool preview;

  @override
  Widget build(BuildContext context) {
    final p = property;
    final isMobile = context.isMobile;

    final tags = Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _Tag(label: p.transactionType.label.toUpperCase(), filled: true),
        if (isMobile) _Tag(label: p.category.label, icon: p.category.icon),
        if (p.negotiable)
          const _Tag(label: 'Negotiable', icon: Icons.handshake_outlined),
        if (p.isFeaturedNow)
          const _Tag(label: 'Featured', icon: Icons.auto_awesome_outlined),
      ],
    );

    final title = Text(
      p.title,
      style: context
          .responsive(
            mobile: AppTextStyles.headlineMedium,
            tablet: AppTextStyles.headlineLarge,
            desktop: AppTextStyles.displaySmall,
          )
          .copyWith(color: context.tokens.textPrimary),
    );

    final location = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(
            Icons.location_on_outlined,
            size: 18,
            color: context.tokens.textSecondary,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            p.fullAddress,
            style: context.text.bodyLarge?.copyWith(
              color: context.tokens.textSecondary,
            ),
          ),
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final sideBySide = constraints.maxWidth >= 640;
        final price = _PriceBlock(property: p, alignEnd: sideBySide);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            tags,
            const SizedBox(height: AppSpacing.lg),
            if (sideBySide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        title,
                        const SizedBox(height: AppSpacing.sm + 2),
                        location,
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xl),
                  price,
                ],
              )
            else ...[
              title,
              const SizedBox(height: AppSpacing.sm),
              location,
              const SizedBox(height: AppSpacing.lg),
              price,
            ],
            if (isMobile) ...[
              const SizedBox(height: AppSpacing.lg),
              KeyStats(property: p),
              if (p.agentVerified) ...[
                const SizedBox(height: AppSpacing.md),
                const VerifiedBadge(label: 'Verified agent'),
              ],
              if (!preview) ...[
                const SizedBox(height: AppSpacing.sm),
                _InlineActions(property: p, actions: actions),
              ],
            ],
          ],
        );
      },
    );
  }
}

/// Price that counts up once on first paint.
class _PriceBlock extends StatelessWidget {
  const _PriceBlock({required this.property, required this.alignEnd});
  final Property property;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final p = property;
    final style = context
        .responsive(
          mobile: AppTextStyles.headlineLarge,
          desktop: AppTextStyles.displaySmall,
        )
        .copyWith(
          color: context.tokens.textPrimary,
          fontWeight: FontWeight.w800,
          fontFeatures: const [FontFeature.tabularFigures()],
        );
    if (p.price <= 0) {
      return Text(
        'Price on request',
        style: style.copyWith(color: context.tokens.textSecondary),
      );
    }
    final period = p.transactionType.pricePeriod;
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(
            begin: reduceMotion(context) ? p.price : 0,
            end: p.price,
          ),
          duration: const Duration(milliseconds: 1100),
          curve: Curves.easeOutExpo,
          builder: (context, v, _) => Text.rich(
            TextSpan(
              children: [
                TextSpan(text: Formatters.naira(v.roundToDouble())),
                if (period != null && !alignEnd)
                  TextSpan(
                    text: ' /$period',
                    style: context.text.bodyLarge?.copyWith(
                      color: context.tokens.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
              ],
            ),
            style: style,
            maxLines: 1,
          ),
        ),
        if (alignEnd) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            _priceCaption(p.transactionType).toUpperCase(),
            style: AppTextStyles.overline.copyWith(
              color: context.tokens.textSecondary,
              fontWeight: FontWeight.w600,
              letterSpacing: 2,
            ),
          ),
        ],
      ],
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label, this.icon, this.filled = false});
  final String label;
  final IconData? icon;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final fg = filled ? context.colors.onPrimary : context.tokens.textPrimary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: filled ? context.colors.primary : context.tokens.subtleSurface,
        borderRadius: AppRadius.brXs,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: context.text.labelSmall?.copyWith(
              color: fg,
              letterSpacing: filled ? 1 : 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

/// Save / Copy link / Report row under the title on phones.
class _InlineActions extends ConsumerWidget {
  const _InlineActions({required this.property, required this.actions});
  final Property property;
  final _Actions actions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = watchIsSaved(ref, property.id);
    Widget item(Widget icon, String label, VoidCallback onTap) => PressScale(
      child: TextButton.icon(
        onPressed: onTap,
        style: TextButton.styleFrom(
          foregroundColor: context.tokens.textPrimary,
          padding: const EdgeInsets.symmetric(horizontal: 10),
        ),
        icon: icon,
        label: Text(label),
      ),
    );
    return Wrap(
      spacing: AppSpacing.xs,
      children: [
        item(
          _HeartIcon(saved: saved),
          saved ? 'Saved' : 'Save',
          () => toggleFavourite(context, ref, property.id),
        ),
        item(
          const Icon(Icons.link_rounded, size: 18),
          actions.shareLabel,
          actions.share,
        ),
        item(
          const Icon(Icons.flag_outlined, size: 18),
          'Report',
          actions.report,
        ),
      ],
    );
  }
}

class _HeartIcon extends StatelessWidget {
  const _HeartIcon({required this.saved});
  final bool saved;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
      transitionBuilder: (child, a) => ScaleTransition(
        scale: CurvedAnimation(parent: a, curve: Curves.elasticOut),
        child: child,
      ),
      child: Icon(
        saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
        key: ValueKey(saved),
        size: 18,
        color: saved ? const Color(0xFFD64545) : null,
      ),
    );
  }
}

/// Agent identity plus every way to act on the listing.
class _AgentPanel extends ConsumerWidget {
  const _AgentPanel({
    required this.property,
    required this.agent,
    required this.actions,
    required this.preview,
    required this.showSaveShare,
  });

  final Property property;
  final AgentProfile? agent;
  final _Actions actions;
  final bool preview;
  final bool showSaveShare;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = agent;
    final phone = a?.phone;
    final saved = watchIsSaved(ref, property.id);
    final pad = context.isMobile ? AppSpacing.lg + 2 : AppSpacing.xl + 4;

    return Container(
      padding: EdgeInsets.all(pad),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: AppRadius.brLg,
        border: Border.all(color: context.tokens.border),
        boxShadow: AppShadows.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (a == null)
            const Row(
              children: [
                SkeletonBox(
                  width: 64,
                  height: 64,
                  borderRadius: AppRadius.brPill,
                ),
                SizedBox(width: AppSpacing.md),
                Expanded(
                  child: SkeletonBox(
                    height: 16,
                    width: 140,
                    borderRadius: AppRadius.brXs,
                  ),
                ),
              ],
            )
          else
            _AgentHeader(agent: a),
          if (a != null) ...[
            const SizedBox(height: AppSpacing.lg),
            _VerificationNote(isVerified: a.isVerified),
          ],
          const SizedBox(height: AppSpacing.xl),
          AppButton(
            label: 'Chat with agent',
            icon: Icons.chat_bubble_outline_rounded,
            expand: true,
            onPressed: preview ? null : actions.contact,
          ),
          const SizedBox(height: AppSpacing.md),
          AppButton.secondary(
            label: 'Schedule inspection',
            icon: Icons.event_available_outlined,
            expand: true,
            onPressed: preview ? null : actions.inspect,
          ),
          if (showSaveShare) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: PressScale(
                    child: OutlinedButton.icon(
                      onPressed: preview
                          ? null
                          : () => toggleFavourite(context, ref, property.id),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                      ),
                      icon: _HeartIcon(saved: saved),
                      label: Text(saved ? 'Saved' : 'Save'),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: PressScale(
                    child: OutlinedButton.icon(
                      onPressed: preview ? null : actions.share,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                      ),
                      icon: const Icon(Icons.link_rounded, size: 18),
                      label: Text(actions.shareLabel),
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (phone != null && phone.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            _PhoneReveal(phone: phone, actions: actions, enabled: !preview),
          ],
          const SizedBox(height: AppSpacing.xl),
          Divider(height: 1, color: context.tokens.border),
          const SizedBox(height: AppSpacing.lg),
          _MetaRow(
            label: 'Listed',
            child: Text(
              Formatters.date(property.listedAt).split(', ').last,
              style: context.text.titleSmall,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _MetaRow(
            label: 'Status',
            child: _StatusChip(status: property.status),
          ),
          if (a != null && !preview) ...[
            const SizedBox(height: AppSpacing.md),
            TextButton(
              onPressed: () => openAgentProfile(context, a.id),
              child: const Text('View agent profile'),
            ),
          ],
        ],
      ),
    );
  }
}

class _AgentHeader extends StatelessWidget {
  const _AgentHeader({required this.agent});
  final AgentProfile agent;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: context.tokens.border),
          ),
          child: AgentAvatar(agent: agent, size: 60),
        ),
        const SizedBox(width: AppSpacing.md + 2),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      agent.fullName,
                      style: context.text.titleMedium?.copyWith(fontSize: 18),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (agent.isVerified) ...[
                    const SizedBox(width: 6),
                    Tooltip(
                      message: 'Verified agent',
                      child: Icon(
                        Icons.verified_outlined,
                        size: 18,
                        color: context.tokens.accent,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 2),
              Text(
                agent.agencyName?.isNotEmpty == true
                    ? agent.agencyName!
                    : 'Independent agent',
                style: context.text.bodyMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _VerificationNote extends StatelessWidget {
  const _VerificationNote({required this.isVerified});
  final bool isVerified;

  /// What Landora checked before showing the badge. The badge only stays
  /// on while the agent's plan is paid.
  static const _checks = [
    (Icons.face_retouching_natural_outlined, 'Passport photo matched to ID'),
    (Icons.badge_outlined, 'Government ID checked'),
    (Icons.home_work_outlined, 'Office address confirmed'),
    (Icons.workspace_premium_outlined, 'Active Landora membership'),
  ];

  @override
  Widget build(BuildContext context) {
    final color = isVerified
        ? context.colors.primary
        : context.tokens.textSecondary;
    return Container(
      key: Key(isVerified ? 'trust-checks' : 'trust-unverified'),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: isVerified
            ? context.tokens.subtleSurface
            : context.tokens.imagePlaceholder,
        borderRadius: AppRadius.brSm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                isVerified ? Icons.verified_user_outlined : Icons.info_outline,
                size: 18,
                color: color,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  isVerified
                      ? 'Verified by Landora. Verification confirms the '
                            'agent, not every detail of a listing.'
                      : 'This agent hasn’t completed Landora verification '
                            'yet. Take extra care, and never pay before you '
                            'inspect.',
                  style: context.text.bodySmall?.copyWith(
                    color: context.tokens.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          if (isVerified) ...[
            const SizedBox(height: AppSpacing.sm),
            for (final (i, (icon, label)) in _checks.indexed)
              Reveal(
                delay: Duration(milliseconds: 80 * i),
                offset: const Offset(-8, 0),
                child: Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: Row(
                    children: [
                      Icon(Icons.check_circle_rounded, size: 16, color: color),
                      const SizedBox(width: AppSpacing.sm),
                      Icon(icon, size: 16, color: context.tokens.textSecondary),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(label, style: context.text.bodySmall),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// "Show phone number" that expands into the number with a call action.
class _PhoneReveal extends StatefulWidget {
  const _PhoneReveal({
    required this.phone,
    required this.actions,
    required this.enabled,
  });

  final String phone;
  final _Actions actions;
  final bool enabled;

  @override
  State<_PhoneReveal> createState() => _PhoneRevealState();
}

class _PhoneRevealState extends State<_PhoneReveal> {
  bool _shown = false;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      child: OutlinedButton(
        onPressed: !widget.enabled
            ? null
            : () {
                if (_shown) {
                  widget.actions.call(widget.phone);
                } else if (widget.actions.canRevealPhone()) {
                  setState(() => _shown = true);
                }
              },
        style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 320),
          transitionBuilder: (child, a) => FadeTransition(
            opacity: a,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(0, 0.4),
                end: Offset.zero,
              ).animate(a),
              child: child,
            ),
          ),
          child: Row(
            key: ValueKey(_shown),
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(_shown ? Icons.call_rounded : Icons.call_outlined, size: 18),
              const SizedBox(width: AppSpacing.sm),
              Text(_shown ? widget.phone : 'Show phone number'),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label, style: context.text.bodyMedium)),
        child,
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});
  final ListingStatus status;

  @override
  Widget build(BuildContext context) {
    final live = status == ListingStatus.published;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: live
            ? context.tokens.subtleSurface
            : context.tokens.imagePlaceholder,
        borderRadius: AppRadius.brPill,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (live) ...[
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: context.tokens.success,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
          ],
          Text(
            availabilityLabel(status),
            style: context.text.labelSmall?.copyWith(
              color: live ? context.colors.primary : null,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _SafetyCard extends StatelessWidget {
  const _SafetyCard({this.onReport});

  /// Shown as "Report this listing" when set.
  final VoidCallback? onReport;

  static const _tips = [
    'Inspect the property in person, or send someone you trust.',
    'Confirm the title documents with a lawyer before paying.',
    'Never send money to an agent before a verified inspection.',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg + 4),
      decoration: BoxDecoration(
        color: context.tokens.accent.withValues(alpha: 0.08),
        borderRadius: AppRadius.brLg,
        border: Border.all(
          color: context.tokens.accent.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.shield_outlined,
                size: 20,
                color: context.tokens.accent,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Before you pay anything',
                  style: context.text.titleSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          for (final tip in _tips)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs + 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 7, right: 8),
                    child: Container(
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                        color: context.tokens.textSecondary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  Expanded(child: Text(tip, style: context.text.bodySmall)),
                ],
              ),
            ),
          if (onReport != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              children: [
                TextButton.icon(
                  key: const Key('safety-tips-link'),
                  onPressed: () => context.pushNamed(RouteNames.safetyTips),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                  ),
                  icon: const Icon(Icons.shield_outlined, size: 18),
                  label: const Text('Read our safety tips'),
                ),
                TextButton.icon(
                  key: const Key('report-listing'),
                  onPressed: onReport,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                    foregroundColor: context.colors.error,
                  ),
                  icon: const Icon(Icons.flag_outlined, size: 18),
                  label: const Text('Report this listing'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _MobileActionBar extends ConsumerWidget {
  const _MobileActionBar({required this.property});
  final Property property;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actions = _Actions(context, ref, property);
    final period = property.transactionType.pricePeriod;
    final bar = Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border(top: BorderSide(color: context.tokens.border)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14101814),
            blurRadius: 24,
            offset: Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg + 4,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PriceText(
                      property: property,
                      style: AppTextStyles.titleLarge.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (period == null)
                      Text(
                        _priceCaption(property.transactionType),
                        style: context.text.bodySmall,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              PressScale(
                child: IconButton.outlined(
                  tooltip: 'Schedule inspection',
                  onPressed: actions.inspect,
                  icon: const Icon(Icons.event_available_outlined),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              AppButton(
                label: 'Chat',
                icon: Icons.chat_bubble_outline_rounded,
                compact: true,
                onPressed: actions.contact,
              ),
            ],
          ),
        ),
      ),
    );
    if (reduceMotion(context)) return bar;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 1, end: 0),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      child: bar,
      builder: (context, v, child) =>
          FractionalTranslation(translation: Offset(0, v), child: child),
    );
  }
}

class _SimilarSliver extends ConsumerWidget {
  const _SimilarSliver({required this.property});
  final Property property;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final similar = ref.watch(similarPropertiesProvider(property));
    final items = similar.value ?? const <Property>[];
    if (items.isEmpty) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }
    final place = property.city.isNotEmpty ? property.city : property.state;
    return SliverToBoxAdapter(
      child: ContentContainer(
        verticalPadding: AppSpacing.xl,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Reveal(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'More in $place',
                          style: context.text.headlineSmall,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Similar listings from agents across Landora.',
                          style: context.text.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => context.goNamed(RouteNames.properties),
                    iconAlignment: IconAlignment.end,
                    icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                    label: const Text('View all'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (context.isMobile)
              SizedBox(
                height: 380,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  itemCount: items.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppSpacing.lg),
                  itemBuilder: (_, i) => SizedBox(
                    width: AppDimensions.carouselCardWidth,
                    child: Reveal(
                      delay: Duration(milliseconds: 80 * i),
                      offset: const Offset(24, 0),
                      child: PropertyCard(property: items[i]),
                    ),
                  ),
                ),
              )
            else
              ResponsiveGrid(
                minTileWidth: 260,
                maxColumns: 4,
                children: [
                  for (var i = 0; i < items.length; i++)
                    Reveal(
                      delay: Duration(milliseconds: 80 * (i % 4)),
                      child: PropertyCard(property: items[i]),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _DetailsSkeleton extends StatelessWidget {
  const _DetailsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final isWide = context.isDesktop;
    final mainColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SkeletonBox(height: 22, width: 90),
        const SizedBox(height: AppSpacing.lg),
        const SkeletonBox(height: 34, width: 420),
        const SizedBox(height: AppSpacing.md),
        const SkeletonBox(height: 16, width: 240),
        const SizedBox(height: AppSpacing.xl),
        Row(
          children: [
            for (var i = 0; i < 4; i++) ...[
              if (i > 0) const SizedBox(width: AppSpacing.md),
              const Expanded(
                child: SkeletonBox(height: 96, borderRadius: AppRadius.brLg),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        const SkeletonBox(height: 200, borderRadius: AppRadius.brLg),
      ],
    );
    return SafeArea(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: ContentContainer(
          verticalPadding: AppSpacing.lg,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox(
                height: context.responsive(
                  mobile: 280.0,
                  tablet: 420.0,
                  desktop: 520.0,
                ),
                borderRadius: AppRadius.brXl,
              ),
              const SizedBox(height: AppSpacing.xxl),
              if (isWide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: mainColumn),
                    const SizedBox(width: AppSpacing.xxl + 8),
                    const SizedBox(
                      width: 400,
                      child: SkeletonBox(
                        height: 420,
                        borderRadius: AppRadius.brLg,
                      ),
                    ),
                  ],
                )
              else
                mainColumn,
            ],
          ),
        ),
      ),
    );
  }
}
