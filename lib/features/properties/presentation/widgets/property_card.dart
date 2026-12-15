import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/models/property.dart';
import '../../../../shared/widgets/verified_badge.dart';
import '../../../favourites/presentation/widgets/favourite_button.dart';

/// Opens the public details page above the current screen, keeping the
/// list (and its scroll position and filters) underneath.
void openProperty(BuildContext context, Property p) =>
    context.pushNamed(RouteNames.propertyDetails, pathParameters: {'id': p.id});

/// Price with its billing period, e.g. "₦18,000,000 / year".
class PriceText extends StatelessWidget {
  const PriceText({super.key, required this.property, this.style});

  final Property property;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final period = property.transactionType.pricePeriod;
    final base = (style ?? AppTextStyles.price).copyWith(
      color: context.tokens.textPrimary,
    );
    if (property.price <= 0) {
      return Text(
        'Price not set',
        style: base.copyWith(color: context.tokens.textSecondary),
      );
    }
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: Formatters.naira(property.price), style: base),
          if (period != null)
            TextSpan(
              text: ' / $period',
              style: context.text.bodySmall?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

/// Key facts with icons: bedrooms and bathrooms where relevant, otherwise
/// the floor or land size.
class PropertyFacts extends StatelessWidget {
  const PropertyFacts({
    super.key,
    required this.property,
    this.dense = false,
    this.showCategory = false,
  });

  final Property property;
  final bool dense;
  final bool showCategory;

  @override
  Widget build(BuildContext context) {
    final p = property;
    final style = context.text.bodySmall?.copyWith(
      color: context.tokens.textSecondary,
      fontWeight: FontWeight.w500,
    );
    final iconColor = context.tokens.textSecondary;
    Widget fact(IconData icon, String text, String semantic) => Semantics(
      label: semantic,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: iconColor),
          const SizedBox(width: 4),
          Text(text, style: style),
        ],
      ),
    );

    String plural(int n, String one) => n == 1 ? '$n $one' : '$n ${one}s';
    final size = p.category.hasFloorArea ? p.sizeSqm : p.landSizeSqm;

    final facts = <Widget>[
      if (showCategory)
        fact(p.category.icon, p.category.label, p.category.label),
      if (p.bedrooms != null)
        fact(
          Icons.bed_outlined,
          dense ? '${p.bedrooms} bd' : plural(p.bedrooms!, 'Bed'),
          plural(p.bedrooms!, 'bedroom'),
        ),
      if (p.bathrooms != null)
        fact(
          Icons.bathtub_outlined,
          dense ? '${p.bathrooms} ba' : plural(p.bathrooms!, 'Bath'),
          plural(p.bathrooms!, 'bathroom'),
        ),
      if (size != null && (p.bedrooms == null || !dense))
        fact(
          Icons.square_foot_rounded,
          '${Formatters.area(size)} m²',
          '${Formatters.area(size)} square metres',
        ),
    ];
    if (facts.isEmpty) return const SizedBox.shrink();
    return Wrap(spacing: dense ? 10 : 14, runSpacing: 6, children: facts);
  }
}

/// Small pill used over photos.
class PropertyBadge extends StatelessWidget {
  const PropertyBadge(this.label, {super.key, this.gold = false, this.icon});
  final String label;
  final bool gold;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final fg = gold ? AppColors.primaryDeep : AppColors.textPrimary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: gold ? AppColors.accentGold : AppColors.surface,
        borderRadius: AppRadius.brPill,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: AppTextStyles.labelSmall.copyWith(
              color: fg,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

/// Vertical card for grids and carousels (tablet and desktop, and home
/// carousels on mobile).
class PropertyCard extends StatefulWidget {
  const PropertyCard({
    super.key,
    required this.property,
    this.showFeaturedBadge = false,
    this.showFavourite = true,
    this.onTap,
  });

  final Property property;
  final bool showFeaturedBadge;
  final bool showFavourite;

  /// Overrides the default navigation to the details page.
  final VoidCallback? onTap;

  @override
  State<PropertyCard> createState() => _PropertyCardState();
}

class _PropertyCardState extends State<PropertyCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.property;
    return PressScale(
      scale: 0.98,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(0, _hovered ? -4 : 0, 0),
          decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: AppRadius.brLg,
            border: Border.all(color: context.tokens.border),
            boxShadow: _hovered ? AppShadows.lg : AppShadows.sm,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: AppRadius.brLg,
              onTap: widget.onTap ?? () => openProperty(context, p),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AspectRatio(
                      aspectRatio: 4 / 3,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          ClipRRect(
                            borderRadius: AppRadius.brMd,
                            child: AnimatedScale(
                              scale: _hovered && !reduceMotion(context)
                                  ? 1.05
                                  : 1,
                              duration: const Duration(milliseconds: 700),
                              curve: Curves.easeOutCubic,
                              child: AppNetworkImage(
                                p.coverImage,
                                semanticLabel: p.title,
                              ),
                            ),
                          ),
                          Positioned(
                            left: 10,
                            top: 10,
                            right: widget.showFavourite ? 56 : 10,
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                PropertyBadge(p.transactionType.label),
                                if (p.isPromotedNow)
                                  const PropertyBadge(
                                    'Promoted',
                                    gold: true,
                                    icon: Icons.rocket_launch_rounded,
                                    key: Key('promoted-badge'),
                                  ),
                                if (widget.showFeaturedBadge && p.isFeaturedNow)
                                  const PropertyBadge('Featured', gold: true),
                              ],
                            ),
                          ),
                          if (widget.showFavourite)
                            Positioned(
                              right: 10,
                              top: 10,
                              child: FavouriteButton(propertyId: p.id),
                            ),
                          Positioned(
                            left: 10,
                            bottom: 10,
                            child: PropertyBadge(
                              p.category.label,
                              icon: p.category.icon,
                            ),
                          ),
                          if (p.agentVerified)
                            Positioned(
                              right: 10,
                              bottom: 10,
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 140,
                                ),
                                child: const VerifiedBadge(
                                  key: Key('verified-agent-badge'),
                                  onImage: true,
                                  label: 'Verified agent',
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.sm,
                        AppSpacing.md,
                        AppSpacing.sm,
                        AppSpacing.sm,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          PriceText(property: p),
                          if (p.negotiable)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                'Negotiable',
                                style: context.text.labelSmall?.copyWith(
                                  color: context.colors.primary,
                                ),
                              ),
                            ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            p.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.titleSmall,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          _LocationLine(property: p),
                          const SizedBox(height: AppSpacing.md),
                          Divider(color: context.tokens.border, height: 1),
                          const SizedBox(height: AppSpacing.md),
                          PropertyFacts(property: p),
                        ],
                      ),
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

class _LocationLine extends StatelessWidget {
  const _LocationLine({required this.property});
  final Property property;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          Icons.location_on_outlined,
          size: 15,
          color: context.tokens.textSecondary,
        ),
        const SizedBox(width: 3),
        Expanded(
          child: Text(
            property.locationLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.bodySmall,
          ),
        ),
      ],
    );
  }
}

/// Horizontal card for lists on phones: denser, so more results fit on
/// screen while scanning.
class PropertyListTile extends StatelessWidget {
  const PropertyListTile({
    super.key,
    required this.property,
    this.showFavourite = true,
    this.onTap,
    this.trailing,
  });

  final Property property;
  final bool showFavourite;
  final VoidCallback? onTap;

  /// Optional widget under the facts (e.g. a status chip in agent lists).
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = property;
    return PressScale(
      scale: 0.98,
      child: Material(
        color: context.colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.brLg,
          side: BorderSide(color: context.tokens.border),
        ),
        child: InkWell(
          borderRadius: AppRadius.brLg,
          onTap: onTap ?? () => openProperty(context, p),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 112,
                  height: 112,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      AppNetworkImage(
                        p.coverImage,
                        borderRadius: AppRadius.brMd,
                        semanticLabel: p.title,
                      ),
                      if (p.isPromotedNow)
                        const Positioned(
                          left: 6,
                          bottom: 6,
                          child: PropertyBadge(
                            'Promoted',
                            gold: true,
                            key: Key('promoted-badge'),
                          ),
                        ),
                      if (showFavourite)
                        Positioned(
                          right: 6,
                          top: 6,
                          child: FavouriteButton(propertyId: p.id, size: 30),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            '${p.transactionType.label} · ${p.category.label}'
                                .toUpperCase(),
                            style: AppTextStyles.overline.copyWith(
                              fontSize: 10.5,
                              color: context.colors.primary,
                            ),
                          ),
                          if (p.agentVerified)
                            const VerifiedBadge(
                              key: Key('verified-agent-badge'),
                              label: 'Verified agent',
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        p.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.titleSmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        p.locationLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.bodySmall,
                      ),
                      const SizedBox(height: 6),
                      PriceText(
                        property: p,
                        style: AppTextStyles.titleMedium.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      PropertyFacts(property: p, dense: true),
                      ?trailing,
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
