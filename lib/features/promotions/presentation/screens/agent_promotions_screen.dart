import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/adaptive_sheet.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/feedback_widgets.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../shared/enums/listing_status.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/models/paid_placement.dart';
import '../../../../shared/models/property.dart';
import '../../../agent/presentation/agent_shell.dart';
import '../../../listings/providers/listing_providers.dart';
import '../../providers/promotions_providers.dart';
import '../widgets/paid_request_list.dart';
import '../widgets/promote_listing_sheet.dart';

/// Agent: featured / promoted listing requests, payment and live status.
class AgentPromotionsScreen extends ConsumerWidget {
  const AgentPromotionsScreen({super.key});

  Future<void> _boost(BuildContext context, WidgetRef ref) async {
    final listings = await ref.read(myListingsProvider.future);
    final live = listings
        .where((p) => p.status == ListingStatus.published)
        .toList();
    if (!context.mounted) return;
    if (live.isEmpty) {
      context.showSnack('Publish a listing first, then you can boost it.');
      return;
    }
    final property = await showAdaptiveSheet<Property>(
      context,
      builder: (_) => _ListingPicker(listings: live),
    );
    if (property != null && context.mounted) {
      await showPromoteListingSheet(context, property);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final promotions = ref.watch(myPromotionsProvider);
    final pricing = ref.watch(placementPricingProvider).value;
    return AgentPage(
      title: 'Promotions',
      subtitle:
          'Feature or promote live listings. Requests are reviewed first; '
          'you pay only after approval.',
      actions: [
        PressScale(
          child: FilledButton.icon(
            key: const Key('boost-listing'),
            onPressed: () => _boost(context, ref),
            icon: const Icon(Icons.rocket_launch_rounded, size: 18),
            label: const Text('Boost a listing'),
          ),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Reveal(
            child: Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.md,
              children: [
                for (final kind in PromotionKind.values)
                  _KindExplainer(
                    kind: kind,
                    perWeek: pricing?.promotion(kind, 1),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          promotions.when(
            loading: () => const SkeletonBox(height: 200),
            error: (e, _) => InlineRetry(
              message: describeError(e),
              onRetry: () => ref.invalidate(myPromotionsProvider),
            ),
            data: (items) => items.isEmpty
                ? EmptyState(
                    icon: Icons.rocket_launch_outlined,
                    title: 'No promotions yet',
                    message: 'Boost a live listing to reach more buyers and renters.',
                    actionLabel: 'Boost a listing',
                    onAction: () => _boost(context, ref),
                  )
                : PaidRequestList(
                    items: items,
                    icon: Icons.home_work_outlined,
                    imageOf: (r) => (r as ListingPromotion).propertyImageUrl,
                    subtitleOf: (r) {
                      final p = r as ListingPromotion;
                      return '${p.kind.label} · ${p.weeks} week'
                          '${p.weeks == 1 ? '' : 's'} · requested '
                          '${Formatters.date(p.createdAt)}';
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _KindExplainer extends StatelessWidget {
  const _KindExplainer({required this.kind, required this.perWeek});

  final PromotionKind kind;
  final double? perWeek;

  @override
  Widget build(BuildContext context) {
    final gold = kind == PromotionKind.promoted;
    final tint = gold ? AppColors.accentGold : context.colors.primary;
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 240, maxWidth: 420),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          borderRadius: AppRadius.brLg,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              tint.withValues(alpha: 0.14),
              tint.withValues(alpha: 0.03),
            ],
          ),
          border: Border.all(color: tint.withValues(alpha: 0.25)),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: tint.withValues(alpha: 0.18),
                borderRadius: AppRadius.brMd,
              ),
              child: Icon(kind.icon, color: tint),
            ),
            const SizedBox(width: AppSpacing.md),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(kind.label, style: context.text.titleSmall),
                  Text(kind.description, style: context.text.bodySmall),
                  if (perWeek != null)
                    Text(
                      'From ${Formatters.naira(perWeek!)} / week',
                      style: context.text.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ListingPicker extends StatelessWidget {
  const _ListingPicker({required this.listings});

  final List<Property> listings;

  @override
  Widget build(BuildContext context) {
    return SheetScaffold(
      title: 'Choose a listing',
      subtitle: 'Only live listings can be boosted.',
      child: Column(
        children: [
          for (final (i, p) in listings.indexed)
            Reveal(
              delay: Duration(milliseconds: 50 * i.clamp(0, 8)),
              offset: const Offset(0, 10),
              child: ListTile(
                key: Key('pick-listing-${p.id}'),
                contentPadding: EdgeInsets.zero,
                shape: const RoundedRectangleBorder(
                  borderRadius: AppRadius.brMd,
                ),
                leading: ClipRRect(
                  borderRadius: AppRadius.brSm,
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: p.coverImage.isEmpty
                        ? ColoredBox(color: context.tokens.imagePlaceholder)
                        : AppNetworkImage(p.coverImage),
                  ),
                ),
                title: Text(
                  p.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  [
                    if (p.isPromotedNow) 'Promoted',
                    if (p.isFeaturedNow) 'Featured',
                    Formatters.naira(p.price),
                  ].join(' · '),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context).pop(p),
              ),
            ),
        ],
      ),
    );
  }
}
