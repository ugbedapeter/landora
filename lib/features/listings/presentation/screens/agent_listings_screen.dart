import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/feedback_widgets.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../shared/enums/listing_status.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/models/paid_placement.dart';
import '../../../../shared/models/property.dart';
import '../../../agent/presentation/agent_shell.dart';
import '../../../authentication/providers/auth_providers.dart';
import '../../../promotions/presentation/widgets/promote_listing_sheet.dart';
import '../../../promotions/providers/promotions_providers.dart';
import '../../../properties/presentation/widgets/property_card.dart';
import '../../../properties/providers/property_providers.dart';
import '../../domain/listing_status_policy.dart';
import '../../providers/listing_providers.dart';
import '../widgets/listing_status_chip.dart';
import '../../../../core/widgets/adaptive.dart';

/// Agent listing management: filter by status, edit, and apply the status
/// actions the policy allows. Publishing is never offered here.
class AgentListingsScreen extends ConsumerStatefulWidget {
  const AgentListingsScreen({super.key});

  @override
  ConsumerState<AgentListingsScreen> createState() =>
      _AgentListingsScreenState();
}

class _AgentListingsScreenState extends ConsumerState<AgentListingsScreen> {
  ListingStatus? _filter;

  @override
  Widget build(BuildContext context) {
    final listings = ref.watch(myListingsProvider);
    final counts = listings.whenData(ListingCounts.of).value;

    return AgentPage(
      title: 'My listings',
      subtitle: 'Create, edit and track the status of your properties.',
      actions: [
        AppButton(
          label: 'Add listing',
          icon: Icons.add_rounded,
          compact: true,
          onPressed: () => context.goNamed(RouteNames.agentNewListing),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final s in [null, ...ListingStatus.values])
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: ChoiceChip(
                      label: Text(
                        s == null
                            ? 'All${counts == null ? '' : ' (${counts.total})'}'
                            : '${s.label}${counts == null ? '' : ' (${counts.of(s)})'}',
                      ),
                      selected: _filter == s,
                      onSelected: (_) => setState(() => _filter = s),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          listings.when(
            loading: () => Column(
              children: [
                for (var i = 0; i < 3; i++) ...[
                  const SkeletonBox(height: 300),
                  const SizedBox(height: AppSpacing.md),
                ],
              ],
            ),
            error: (e, _) => InlineRetry(
              message: describeError(e),
              onRetry: () => ref.invalidate(myListingsProvider),
            ),
            data: (items) {
              final visible = _filter == null
                  ? items
                  : items.where((p) => p.status == _filter).toList();
              if (items.isEmpty) {
                return EmptyState(
                  icon: Icons.add_home_outlined,
                  title: 'No listings yet',
                  message:
                      'Create a listing, add photos and submit it for review. '
                      'It goes live once the Landora team approves it.',
                  actionLabel: 'Create a listing',
                  onAction: () => context.goNamed(RouteNames.agentNewListing),
                );
              }
              if (visible.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Text(
                    'No ${_filter!.label.toLowerCase()} listings.',
                    style: context.text.bodyMedium,
                  ),
                );
              }
              return SwitchFade(
                trigger: _filter?.name ?? 'all',
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth;
                    final columns = width >= 960
                        ? 3
                        : width >= 600
                        ? 2
                        : 1;
                    const gap = AppSpacing.lg;
                    final itemWidth = (width - gap * (columns - 1)) / columns;
                    return Wrap(
                      spacing: gap,
                      runSpacing: gap,
                      children: [
                        for (final (i, p) in visible.indexed)
                          SizedBox(
                            key: ValueKey(p.id),
                            width: itemWidth,
                            child: Reveal(
                              delay: Duration(milliseconds: 70 * (i % 6)),
                              child: AgentListingTile(property: p),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// One listing with status, details and the allowed actions.
class AgentListingTile extends ConsumerStatefulWidget {
  const AgentListingTile({super.key, required this.property});
  final Property property;

  @override
  ConsumerState<AgentListingTile> createState() => _AgentListingTileState();
}

class _AgentListingTileState extends ConsumerState<AgentListingTile> {
  bool _busy = false;

  static String _actionLabel(ListingStatus from, ListingStatus to) =>
      switch (to) {
        ListingStatus.pendingReview =>
          from == ListingStatus.published
              ? 'Send back for review'
              : 'Submit for review',
        ListingStatus.archived => 'Archive',
        ListingStatus.sold => 'Mark as sold',
        ListingStatus.rented => 'Mark as rented',
        ListingStatus.draft =>
          from == ListingStatus.pendingReview
              ? 'Withdraw to draft'
              : 'Restore as draft',
        _ => to.label,
      };

  static IconData _actionIcon(ListingStatus to) => switch (to) {
    ListingStatus.pendingReview => Icons.send_rounded,
    ListingStatus.archived => Icons.inventory_2_outlined,
    ListingStatus.sold || ListingStatus.rented => Icons.handshake_outlined,
    ListingStatus.draft => Icons.undo_rounded,
    _ => Icons.circle_outlined,
  };

  Future<void> _change(ListingStatus to) async {
    final p = widget.property;
    final confirm =
        to == ListingStatus.pendingReview && p.status != ListingStatus.published
        ? true
        : await showConfirmDialog(
            context,
            title: '${_actionLabel(p.status, to)}?',
            message: switch (to) {
              ListingStatus.archived => 'Archived listings are hidden from customers. You can restore it as a draft later.',
              ListingStatus.sold || ListingStatus.rented =>
                'The listing will be removed from search and shown as ${to.label.toLowerCase()} in your records.',
              ListingStatus.pendingReview => 'The listing will be hidden from customers until the review team approves it again.',
              _ => 'The listing will move to ${to.label.toLowerCase()}.',
            },
            confirmLabel: 'Confirm',
            destructive: to == ListingStatus.archived,
          );
    if (confirm != true || !mounted) return;
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(agentListingRepositoryProvider)
          .changeStatus(user.id, p.id, to);
      ref
        ..invalidate(myListingsProvider)
        ..invalidate(featuredPropertiesProvider)
        ..invalidate(recentPropertiesProvider);
      if (mounted) {
        context.showSnack(
          to == ListingStatus.pendingReview
              ? 'Submitted for review.'
              : 'Listing moved to ${to.label.toLowerCase()}.',
        );
      }
    } catch (e) {
      if (mounted) context.showSnack(describeError(e), isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// The one status action promoted to a button; the rest live in "More".
  ({String label, IconData icon, ListingStatus? to, VoidCallback onPressed})?
  _primary(Property p, List<ListingStatus> actions) {
    ListingStatus? to;
    String? label;
    IconData? icon;
    switch (p.status) {
      case ListingStatus.published:
        return (
          label: 'View',
          icon: Icons.open_in_new_rounded,
          to: null,
          onPressed: () => openProperty(context, p),
        );
      case ListingStatus.draft || ListingStatus.rejected:
        to = ListingStatus.pendingReview;
        label = p.status == ListingStatus.rejected ? 'Resubmit' : 'Submit';
        icon = Icons.send_rounded;
      case ListingStatus.pendingReview:
        to = ListingStatus.draft;
        label = 'Withdraw';
        icon = Icons.undo_rounded;
      case ListingStatus.archived:
        to = ListingStatus.draft;
        label = 'Restore';
        icon = Icons.restore_rounded;
      case ListingStatus.sold || ListingStatus.rented:
        to = ListingStatus.archived;
        label = 'Archive';
        icon = Icons.inventory_2_outlined;
    }
    if (!actions.contains(to)) return null;
    final target = to;
    return (
      label: label,
      icon: icon,
      to: target,
      onPressed: () => _change(target),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.property;
    final actions = ListingStatusPolicy.agentActions(p.status);
    final canEdit = p.status.isEditableByAgent;
    final primary = _primary(p, actions);
    final live = p.status == ListingStatus.published;
    // The listing's open or running boost, if any.
    final now = DateTime.now();
    final boost = live
        ? (ref.watch(myPromotionsProvider).value ?? const <ListingPromotion>[])
              .where(
                (r) =>
                    r.propertyId == p.id &&
                    (r.status.isOpen || r.isLiveAt(now)),
              )
              .firstOrNull
        : null;
    final menuActions = [
      for (final to in actions)
        if (to != primary?.to) to,
    ];

    final more = _busy
        ? const SizedBox.square(
            dimension: 44,
            child: Padding(
              padding: EdgeInsets.all(12),
              child: CircularProgressIndicator.adaptive(strokeWidth: 2),
            ),
          )
        : menuActions.isEmpty
        ? null
        : useCupertino(context)
        // iOS: a native action sheet instead of a dropdown menu.
        ? InkWell(
            key: const Key('listing-more'),
            borderRadius: AppRadius.brPill,
            onTap: () async {
              final to = await showChoiceSheet<ListingStatus>(
                context,
                title: p.title.isEmpty ? 'Untitled listing' : p.title,
                actions: [
                  for (final to in menuActions)
                    SheetAction(
                      label: _actionLabel(p.status, to),
                      value: to,
                      icon: _actionIcon(to),
                      destructive: to == ListingStatus.archived,
                    ),
                ],
              );
              if (to != null) await _change(to);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.md,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.more_horiz_rounded,
                    size: 18,
                    color: context.tokens.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'More',
                    style: context.text.labelLarge?.copyWith(
                      color: context.tokens.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          )
        : PopupMenuButton<ListingStatus>(
            key: const Key('listing-more'),
            tooltip: 'More listing actions',
            onSelected: _change,
            shape: const RoundedRectangleBorder(borderRadius: AppRadius.brMd),
            itemBuilder: (_) => [
              for (final to in menuActions)
                PopupMenuItem(
                  value: to,
                  child: ListTile(
                    leading: Icon(_actionIcon(to)),
                    title: Text(_actionLabel(p.status, to)),
                  ),
                ),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.md,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.more_horiz_rounded,
                    size: 18,
                    color: context.tokens.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'More',
                    style: context.text.labelLarge?.copyWith(
                      color: context.tokens.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );

    final image = ClipRRect(
      borderRadius: AppRadius.brMd,
      child: AspectRatio(
        aspectRatio: 2.6,
        child: Stack(
          fit: StackFit.expand,
          children: [
            AppNetworkImage(p.coverImage),
            Positioned(
              left: 8,
              bottom: 8,
              child: _ImageTag(
                icon: Icons.photo_camera_outlined,
                label: '${p.images.length}',
                semanticsLabel: '${p.images.length} photos',
              ),
            ),
            Positioned(
              right: 8,
              top: 8,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (p.isPromotedNow)
                    const _ImageTag(
                      icon: Icons.rocket_launch_rounded,
                      label: 'Promoted',
                    ),
                  if (p.isPromotedNow && p.isFeaturedNow)
                    const SizedBox(width: 6),
                  if (p.isFeaturedNow)
                    const _ImageTag(
                      icon: Icons.star_rounded,
                      label: 'Featured',
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    return PressScale(
      scale: canEdit ? 0.985 : 1,
      child: Material(
        color: context.colors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.brLg,
          side: BorderSide(color: context.tokens.border),
        ),
        child: InkWell(
          onTap: canEdit
              ? () => context.go(RoutePaths.editListing(p.id))
              : null,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                image,
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        p.title.isEmpty ? 'Untitled listing' : p.title,
                        style: context.text.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(child: ListingStatusChip(status: p.status)),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  p.locationLabel.isEmpty
                      ? 'Location not set'
                      : p.locationLabel,
                  style: context.text.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.sm),
                PriceText(property: p),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.xs,
                  children: [
                    _Stat(
                      icon: Icons.sell_outlined,
                      label: '${p.transactionType.label} · ${p.category.label}',
                    ),
                    _Stat(
                      icon: Icons.schedule_rounded,
                      label:
                          'Updated ${Formatters.relativeDate(p.updatedAt ?? p.createdAt).toLowerCase()}',
                    ),
                    if (p.isPubliclyVisible || p.viewCount > 0)
                      Tooltip(
                        message:
                            'People who opened this listing, '
                            'counted once a day each',
                        child: _Stat(
                          key: Key('listing-views-${p.id}'),
                          icon: Icons.visibility_outlined,
                          label: Formatters.views(p.viewCount),
                        ),
                      ),
                  ],
                ),
                if (p.status == ListingStatus.rejected &&
                    (p.rejectionReason?.isNotEmpty ?? false)) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: context.colors.error.withValues(alpha: 0.08),
                      borderRadius: AppRadius.brSm,
                    ),
                    child: Text(
                      'Reviewer note: ${p.rejectionReason}',
                      style: context.text.bodySmall,
                    ),
                  ),
                ],
                if (p.status == ListingStatus.pendingReview) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Waiting for the Landora review team.',
                    style: context.text.bodySmall?.copyWith(
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
                if (boost != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Reveal(
                    offset: const Offset(0, 8),
                    child: _BoostStatus(promotion: boost, now: now),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (live)
                      _PillButton(
                        key: Key('promote-${p.id}'),
                        label: 'Promote',
                        icon: Icons.rocket_launch_rounded,
                        filled: true,
                        onPressed: _busy
                            ? null
                            : () => showPromoteListingSheet(context, p),
                      ),
                    _PillButton(
                      label: 'Edit',
                      icon: Icons.edit_outlined,
                      onPressed: canEdit && !_busy
                          ? () => context.go(RoutePaths.editListing(p.id))
                          : null,
                    ),
                    if (primary != null)
                      _PillButton(
                        label: primary.label,
                        icon: primary.icon,
                        onPressed: _busy ? null : primary.onPressed,
                      ),
                    ?more,
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Rounded outline action on a listing card.
class _PillButton extends StatelessWidget {
  const _PillButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.filled = false,
  });

  final bool filled;

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    if (filled) {
      return PressScale(
        scale: 0.94,
        child: FilledButton.icon(
          onPressed: onPressed,
          icon: Icon(icon, size: 18),
          label: Text(label),
          style: FilledButton.styleFrom(
            shape: const StadiumBorder(),
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 18),
            textStyle: context.text.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
    }
    return PressScale(
      scale: 0.94,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 18),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          shape: const StadiumBorder(),
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          foregroundColor: context.tokens.textPrimary,
          side: BorderSide(color: context.tokens.border),
          textStyle: context.text.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// Icon + muted text in the card's detail row.
class _Stat extends StatelessWidget {
  const _Stat({super.key, required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final color = context.tokens.textSecondary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.bodySmall?.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}

/// Small dark tag laid over the cover photo.
class _ImageTag extends StatelessWidget {
  const _ImageTag({
    required this.icon,
    required this.label,
    this.semanticsLabel,
  });

  final IconData icon;
  final String label;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        borderRadius: AppRadius.brPill,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: Colors.white),
          const SizedBox(width: 4),
          Text(
            label,
            semanticsLabel: semanticsLabel,
            style: context.text.labelSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Where the listing's boost stands; tapping opens Promotions.
class _BoostStatus extends StatelessWidget {
  const _BoostStatus({required this.promotion, required this.now});

  final ListingPromotion promotion;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final r = promotion;
    final (icon, text, color) = switch (r.status) {
      PaidRequestStatus.pendingReview => (
        Icons.hourglass_top_rounded,
        '${r.kind.label} request in review',
        context.tokens.accent,
      ),
      PaidRequestStatus.approved => (
        Icons.lock_open_rounded,
        '${r.kind.label} approved · pay to go live',
        context.colors.primary,
      ),
      _ => (
        r.kind.icon,
        '${r.kind.label} until ${Formatters.date(r.endsAt ?? now)}',
        context.tokens.success,
      ),
    };
    return Material(
      color: color.withValues(alpha: 0.1),
      borderRadius: AppRadius.brSm,
      child: InkWell(
        key: Key('boost-status-${r.propertyId}'),
        borderRadius: AppRadius.brSm,
        onTap: () => context.goNamed(RouteNames.agentPromotions),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: 6,
          ),
          child: Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.labelMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(Icons.chevron_right_rounded, size: 16, color: color),
            ],
          ),
        ),
      ),
    );
  }
}
