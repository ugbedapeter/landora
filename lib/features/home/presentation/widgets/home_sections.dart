import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/constants/app_images.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../core/widgets/responsive_layout.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../shared/enums/property_category.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/models/location_area.dart';
import '../../../../shared/models/property.dart';
import '../../../agent/presentation/widgets/agent_card.dart';
import '../../../agent/providers/agent_providers.dart';
import '../../../locations/data/repositories/location_repository.dart';
import '../../../locations/presentation/widgets/location_tile.dart';
import '../../../properties/domain/entities/property_search_query.dart';
import '../../../properties/presentation/widgets/property_card.dart';
import '../../../properties/providers/property_providers.dart';

void _goSearch(BuildContext context, PropertySearchQuery query) => context
    .goNamed(RouteNames.properties, queryParameters: query.toQueryParameters());

/// Items in a section arrive one after another as the section scrolls in.
Widget _stagger(int i, Widget child, {double scale = 1}) => Reveal(
  delay: Duration(milliseconds: 90 + 70 * (i % 8)),
  scale: scale,
  child: child,
);

/// Section headings settle in just ahead of their content.
Widget _heading(Widget child) =>
    Reveal(offset: const Offset(0, 14), child: child);

/// Horizontal scroller on phones; children keep their natural height so
/// card content can never overflow a fixed-height list.
class _Carousel extends StatelessWidget {
  const _Carousel({required this.children, this.itemWidth = 290});
  final List<Widget> children;
  final double itemWidth;

  @override
  Widget build(BuildContext context) {
    // Full width, so a short row starts at the left instead of being
    // centred by the section's column.
    return SizedBox(
      width: double.infinity,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: context.pageGutter),
        clipBehavior: Clip.none,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const SizedBox(width: AppSpacing.lg),
              SizedBox(width: itemWidth, child: children[i]),
            ],
          ],
        ),
      ),
    );
  }
}

/// Renders an async list of properties as a carousel (phones) or grid.
class _PropertyCollection extends ConsumerWidget {
  const _PropertyCollection({
    required this.provider,
    this.maxColumns = 4,
    this.featuredBadges = false,
    this.mobileAsList = false,
  });

  final FutureProvider<List<Property>> provider;
  final int maxColumns;
  final bool featuredBadges;
  final bool mobileAsList;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(provider);
    final isMobile = context.isMobile;

    return async.when(
      loading: () => isMobile
          ? _Carousel(
              children: List.generate(2, (_) => const PropertyCardSkeleton()),
            )
          : ContentContainer(
              child: ResponsiveGrid(
                maxColumns: maxColumns,
                children: List.generate(
                  maxColumns,
                  (_) => const PropertyCardSkeleton(),
                ),
              ),
            ),
      error: (e, _) => ContentContainer(
        child: InlineRetry(
          message: describeError(e),
          onRetry: () => ref.invalidate(provider),
        ),
      ),
      data: (items) {
        if (isMobile && mobileAsList) {
          return ContentContainer(
            child: Column(
              children: [
                for (final (i, p) in items.take(5).indexed) ...[
                  _stagger(i, PropertyListTile(property: p)),
                  const SizedBox(height: AppSpacing.md),
                ],
              ],
            ),
          );
        }
        if (isMobile) {
          return _Carousel(
            children: [
              for (final (i, p) in items.indexed)
                _stagger(
                  i,
                  PropertyCard(property: p, showFeaturedBadge: featuredBadges),
                ),
            ],
          );
        }
        return ContentContainer(
          child: ResponsiveGrid(
            maxColumns: maxColumns,
            minTileWidth: 270,
            children: [
              for (final (i, p) in items.indexed)
                _stagger(
                  i,
                  PropertyCard(property: p, showFeaturedBadge: featuredBadges),
                ),
            ],
          ),
        );
      },
    );
  }
}

class FeaturedPropertiesSection extends StatelessWidget {
  const FeaturedPropertiesSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ContentContainer(
          child: _heading(
            SectionHeader(
              title: 'Featured properties',
              subtitle: context.isMobile
                  ? null
                  : 'Premium homes and spaces from verified agents.',
              actionLabel: 'View all',
              onAction: () => _goSearch(context, const PropertySearchQuery()),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        _PropertyCollection(
          provider: featuredPropertiesProvider,
          maxColumns: 3,
          featuredBadges: true,
        ),
      ],
    );
  }
}

class RecentPropertiesSection extends StatelessWidget {
  const RecentPropertiesSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ContentContainer(
          child: _heading(
            SectionHeader(
              title: 'Recently listed',
              subtitle: context.isMobile
                  ? null
                  : 'Fresh on the market this week.',
              actionLabel: 'See more',
              onAction: () => _goSearch(context, const PropertySearchQuery()),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        _PropertyCollection(
          provider: recentPropertiesProvider,
          maxColumns: 4,
          mobileAsList: true,
        ),
      ],
    );
  }
}

class CategoriesSection extends StatelessWidget {
  const CategoriesSection({super.key});

  @override
  Widget build(BuildContext context) {
    return ContentContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _heading(const SectionHeader(title: 'Explore by category')),
          const SizedBox(height: AppSpacing.xl),
          ResponsiveGrid(
            minTileWidth: context.isMobile ? 100 : 170,
            maxColumns: 6,
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.md,
            children: [
              for (final (i, type) in PropertyCategory.values.indexed)
                _stagger(
                  i,
                  scale: 0.92,
                  _CategoryTile(
                    type: type,
                    onTap: () =>
                        _goSearch(context, PropertySearchQuery(category: type)),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CategoryTile extends StatefulWidget {
  const _CategoryTile({required this.type, required this.onTap});
  final PropertyCategory type;
  final VoidCallback onTap;

  @override
  State<_CategoryTile> createState() => _CategoryTileState();
}

class _CategoryTileState extends State<_CategoryTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final still = reduceMotion(context);
    const duration = Duration(milliseconds: 260);
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: PressScale(
        scale: 0.95,
        child: AnimatedContainer(
          duration: duration,
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(
            0,
            _hovered && !still ? -4 : 0,
            0,
          ),
          decoration: BoxDecoration(
            borderRadius: AppRadius.brLg,
            boxShadow: _hovered ? AppShadows.md : const [],
          ),
          child: Material(
            color: context.colors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: AppRadius.brLg,
              side: BorderSide(
                color: _hovered
                    ? context.colors.primary
                    : context.tokens.border,
              ),
            ),
            child: InkWell(
              onTap: widget.onTap,
              borderRadius: AppRadius.brLg,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  vertical: context.isMobile ? AppSpacing.lg : AppSpacing.xl,
                  horizontal: AppSpacing.sm,
                ),
                child: Column(
                  children: [
                    AnimatedContainer(
                      duration: duration,
                      curve: Curves.easeOutCubic,
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: _hovered
                            ? context.colors.primary
                            : context.tokens.subtleSurface,
                        borderRadius: _hovered
                            ? const BorderRadius.all(Radius.circular(24))
                            : AppRadius.brMd,
                      ),
                      child: AnimatedScale(
                        scale: _hovered && !still ? 1.12 : 1,
                        duration: duration,
                        curve: Curves.easeOutBack,
                        child: Icon(
                          widget.type.icon,
                          color: _hovered
                              ? context.colors.onPrimary
                              : context.colors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      widget.type.pluralLabel,
                      style: context.text.titleSmall,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class LocationsSection extends ConsumerWidget {
  const LocationsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locations = ref.watch(popularLocationsProvider);
    void open(LocationArea area) => _goSearch(
      context,
      PropertySearchQuery(state: area.state, city: area.name),
    );

    final header = ContentContainer(
      child: _heading(
        SectionHeader(
          title: 'Popular locations',
          subtitle: context.isMobile
              ? null
              : 'The neighbourhoods Nigerians are searching most.',
        ),
      ),
    );

    if (locations.isEmpty) {
      return Column(
        children: [
          header,
          const SizedBox(height: AppSpacing.xl),
          const ContentContainer(child: SkeletonBox(height: 220)),
        ],
      );
    }

    if (context.isMobile) {
      return Column(
        children: [
          header,
          const SizedBox(height: AppSpacing.xl),
          _Carousel(
            itemWidth: 180,
            children: [
              for (final (i, l) in locations.indexed)
                _stagger(
                  i,
                  scale: 0.94,
                  SizedBox(
                    height: 230,
                    child: LocationTile(location: l, onTap: () => open(l)),
                  ),
                ),
            ],
          ),
        ],
      );
    }

    // Editorial bento: two large tiles, then four regular ones.
    final large = locations.take(2).toList();
    final rest = locations.skip(2).toList();
    return Column(
      children: [
        header,
        const SizedBox(height: AppSpacing.xl),
        ContentContainer(
          child: Column(
            children: [
              SizedBox(
                height: 300,
                child: Row(
                  children: [
                    for (var i = 0; i < large.length; i++) ...[
                      if (i > 0) const SizedBox(width: AppSpacing.lg),
                      Expanded(
                        flex: i == 0 ? 3 : 2,
                        child: _stagger(
                          i,
                          scale: 0.96,
                          LocationTile(
                            location: large[i],
                            large: true,
                            onTap: () => open(large[i]),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                height: 200,
                child: Row(
                  children: [
                    for (var i = 0; i < rest.length; i++) ...[
                      if (i > 0) const SizedBox(width: AppSpacing.lg),
                      Expanded(
                        child: _stagger(
                          i + 2,
                          scale: 0.96,
                          LocationTile(
                            location: rest[i],
                            onTap: () => open(rest[i]),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class VerifiedAgentsSection extends ConsumerWidget {
  const VerifiedAgentsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(verifiedAgentsProvider);
    final header = ContentContainer(
      child: _heading(
        SectionHeader(
          title: 'Verified agents',
          subtitle: context.isMobile ? null : 'Agents whose identity and business details have been reviewed by Landora.',
        ),
      ),
    );

    final body = async.when(
      loading: () => const ContentContainer(child: SkeletonBox(height: 260)),
      error: (e, _) => ContentContainer(
        child: InlineRetry(
          message: describeError(e),
          onRetry: () => ref.invalidate(verifiedAgentsProvider),
        ),
      ),
      data: (agents) {
        if (agents.isEmpty) {
          return ContentContainer(
            child: Text(
              'Verified agents will appear here once their applications are approved.',
              style: context.text.bodyMedium,
            ),
          );
        }
        final cards = [
          for (final (i, a) in agents.indexed)
            _stagger(i, PressScale(scale: 0.98, child: AgentCard(agent: a))),
        ];
        if (context.isMobile) return _Carousel(itemWidth: 250, children: cards);
        return ContentContainer(
          child: ResponsiveGrid(
            minTileWidth: 230,
            maxColumns: 4,
            children: cards,
          ),
        );
      },
    );

    return Column(
      children: [
        header,
        const SizedBox(height: AppSpacing.xl),
        body,
      ],
    );
  }
}

class PromoCtaSection extends StatelessWidget {
  const PromoCtaSection({super.key});

  @override
  Widget build(BuildContext context) {
    final isWide = !context.isMobile;
    void listProperty() => context.goNamed(
      RouteNames.register,
      queryParameters: {'role': UserRole.agent.name},
    );

    final copy = Padding(
      padding: EdgeInsets.all(isWide ? AppSpacing.huge : AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'For agents and property owners',
            style: AppTextStyles.labelLarge.copyWith(
              color: AppColors.accentGold,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'List your property where serious buyers and tenants are looking.',
            style:
                (isWide
                        ? AppTextStyles.headlineLarge
                        : AppTextStyles.headlineSmall)
                    .copyWith(color: AppColors.surface),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Reach thousands of verified home seekers across Nigeria, manage enquiries in one inbox, '
            'and build trust with a verified agent badge.',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.surface.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.md,
            children: [
              PressScale(
                child: FilledButton(
                  onPressed: listProperty,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.accentGold,
                    foregroundColor: AppColors.primaryDeep,
                  ),
                  child: const Text('List a property'),
                ),
              ),
              PressScale(
                child: OutlinedButton(
                  onPressed: () =>
                      context.goNamed(RouteNames.agentVerification),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.surface),
                  ),
                  child: const Text('Verify as an agent'),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    return ContentContainer(
      child: Reveal(
        scale: 0.95,
        duration: const Duration(milliseconds: 700),
        offset: const Offset(0, 28),
        child: ClipRRect(
          borderRadius: AppRadius.brXl,
          child: ColoredBox(
            color: AppColors.primaryDeep,
            child: isWide
                ? IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(flex: 6, child: copy),
                        Expanded(
                          flex: 4,
                          child: ScrollParallax(
                            child: AppNetworkImage(AppImages.ctaKeys),
                          ),
                        ),
                      ],
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: 160,
                        child: ScrollParallax(
                          child: AppNetworkImage(AppImages.ctaKeys),
                        ),
                      ),
                      copy,
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class HomeFooter extends StatelessWidget {
  const HomeFooter({super.key});

  @override
  Widget build(BuildContext context) {
    void search(PropertySearchQuery q) => _goSearch(context, q);

    final columns = <(String, List<(String, VoidCallback?)>)>[
      (
        'Explore',
        [
          (
            'Buy a home',
            () => search(
              const PropertySearchQuery(transactionType: TransactionType.sale),
            ),
          ),
          (
            'Rent a home',
            () => search(
              const PropertySearchQuery(transactionType: TransactionType.rent),
            ),
          ),
          (
            'Short stays',
            () => search(
              const PropertySearchQuery(
                transactionType: TransactionType.shortlet,
              ),
            ),
          ),
          (
            'Land',
            () => search(
              const PropertySearchQuery(category: PropertyCategory.land),
            ),
          ),
        ],
      ),
      (
        'For agents',
        [
          (
            'List a property',
            () => context.goNamed(
              RouteNames.register,
              queryParameters: {'role': UserRole.agent.name},
            ),
          ),
          (
            'Agent verification',
            () => context.goNamed(RouteNames.agentVerification),
          ),
          ('Agent dashboard', () => context.goNamed(RouteNames.agentDashboard)),
        ],
      ),
      (
        'Company',
        [
          ('About Landora', () => context.pushNamed(RouteNames.about)),
          ('Careers', null),
          ('Contact us', () => context.pushNamed(RouteNames.contact)),
        ],
      ),
      (
        'Support',
        [
          ('Help centre', () => context.pushNamed(RouteNames.helpCentre)),
          ('Safety tips', () => context.pushNamed(RouteNames.safetyTips)),
          ('Terms', () => context.pushNamed(RouteNames.terms)),
          ('Privacy', () => context.pushNamed(RouteNames.privacy)),
        ],
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border(top: BorderSide(color: context.tokens.border)),
      ),
      child: ContentContainer(
        verticalPadding: context.isMobile ? AppSpacing.xxl : AppSpacing.huge,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: AppSpacing.huge,
              runSpacing: AppSpacing.xxl,
              children: [
                SizedBox(
                  width: 280,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Landora', style: context.text.headlineSmall),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'A trusted marketplace for buying, renting and leasing property across Nigeria.',
                        style: context.text.bodyMedium,
                      ),
                    ],
                  ),
                ),
                for (final (i, (title, links)) in columns.indexed)
                  _stagger(
                    i + 1,
                    SizedBox(
                      width: context.isMobile ? 140 : 160,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: context.text.titleSmall),
                          const SizedBox(height: AppSpacing.md),
                          for (final (label, onTap) in links)
                            Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.sm,
                              ),
                              child: _FooterLink(label: label, onTap: onTap),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xxl),
            Divider(color: context.tokens.border),
            const SizedBox(height: AppSpacing.lg),
            Text(
              '© ${DateTime.now().year} Landora. All rights reserved.',
              style: context.text.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

/// A footer link that turns green and nudges right under the pointer.
class _FooterLink extends StatefulWidget {
  const _FooterLink({required this.label, this.onTap});
  final String label;
  final VoidCallback? onTap;

  @override
  State<_FooterLink> createState() => _FooterLinkState();
}

class _FooterLinkState extends State<_FooterLink> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final active = _hovered && widget.onTap != null;
    return Semantics(
      button: widget.onTap != null,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        cursor: widget.onTap == null
            ? MouseCursor.defer
            : SystemMouseCursors.click,
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedSlide(
            offset: Offset(active && !reduceMotion(context) ? 0.04 : 0, 0),
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            child: AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              style: (context.text.bodyMedium ?? const TextStyle()).copyWith(
                color: active ? context.colors.primary : null,
              ),
              child: Text(widget.label),
            ),
          ),
        ),
      ),
    );
  }
}
