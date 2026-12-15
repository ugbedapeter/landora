import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../core/widgets/responsive_layout.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../shared/enums/inspection_status.dart';
import '../../../../shared/enums/verification_enums.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/models/property.dart';
import '../../../authentication/providers/auth_providers.dart';
import '../../../inspections/presentation/widgets/inspection_card.dart';
import '../../../inspections/providers/inspection_providers.dart';
import '../../../messaging/providers/messaging_providers.dart';
import '../../../notifications/presentation/widgets/notification_bell.dart';
import '../../../listings/presentation/widgets/listing_status_chip.dart';
import '../../../listings/providers/listing_providers.dart';
import '../../../verification/presentation/widgets/subscription_card.dart';
import '../../../verification/providers/verification_providers.dart';
import '../../providers/agent_providers.dart';
import '../agent_shell.dart';

/// Effective verification state for the signed-in agent: approved agents
/// are verified even if no application record is loaded.
final agentVerificationStatusProvider =
    FutureProvider.autoDispose<VerificationStatus>((ref) async {
      final profile = await ref.watch(myAgentProfileProvider.future);
      if (profile?.isVerified ?? false) return VerificationStatus.approved;
      final application = await ref.watch(myVerificationProvider.future);
      return application?.status ?? VerificationStatus.notStarted;
    });

class AgentDashboardScreen extends ConsumerWidget {
  const AgentDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final listings = ref.watch(myListingsProvider);
    final conversations = ref.watch(conversationsProvider);
    final unreadMessages = ref.watch(unreadMessagesProvider);
    final inspections = ref.watch(agentInspectionsProvider);
    final verification = ref.watch(agentVerificationStatusProvider);

    final counts = listings.whenData(ListingCounts.of);
    final totalViews = listings.value?.fold<int>(0, (n, p) => n + p.viewCount);
    final now = DateTime.now();
    final upcoming = inspections.whenData(
      (items) => items
          .where(
            (i) =>
                i.status == InspectionStatus.accepted &&
                i.scheduledFor.isAfter(now),
          )
          .length,
    );
    final waiting = inspections.whenData(
      (items) =>
          items.where((i) => i.status == InspectionStatus.pending).toList()
            ..sort((a, b) => a.scheduledFor.compareTo(b.scheduledFor)),
    );
    final awaiting = waiting.whenData((l) => l.length);

    Future<void> refresh() async {
      ref
        ..invalidate(myListingsProvider)
        ..invalidate(conversationsProvider)
        ..invalidate(agentInspectionsProvider)
        ..invalidate(myVerificationProvider)
        ..invalidate(mySubscriptionProvider)
        ..invalidate(myAgentProfileProvider);
    }

    final verified = verification.value == VerificationStatus.approved;

    return RefreshIndicator.adaptive(
      onRefresh: refresh,
      child: AgentPage(
        title: '${_greeting(now)}${user == null ? '' : ', ${user.firstName}'}',
        subtitle: _todayLine(awaiting.value, unreadMessages),
        actions: [
          const NotificationBell(),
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
            const SubscriptionReminder(),
            _VerificationBanner(status: verification.value),
            if (!verified && verification.hasValue)
              const SizedBox(height: AppSpacing.xl),
            ResponsiveGrid(
              minTileWidth: 158,
              maxColumns: 4,
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.md,
              children: [
                _MetricCard(
                  index: 0,
                  label: 'Inspection requests',
                  icon: Icons.pending_actions_outlined,
                  value: awaiting,
                  caption: (n) => n == 0 ? 'All answered' : 'Waiting for you',
                  highlight: (awaiting.value ?? 0) > 0,
                  onTap: () => context.goNamed(RouteNames.agentInspections),
                ),
                _MetricCard(
                  index: 1,
                  label: 'Upcoming inspections',
                  icon: Icons.event_available_outlined,
                  value: upcoming,
                  caption: (n) => n == 1 ? 'Booked visit' : 'Booked visits',
                  onTap: () => context.goNamed(RouteNames.agentInspections),
                ),
                _MetricCard(
                  index: 2,
                  label: 'Conversations',
                  icon: Icons.forum_outlined,
                  value: conversations.whenData((c) => c.length),
                  caption: (_) => unreadMessages == 0
                      ? 'You’re all caught up'
                      : '$unreadMessages unread',
                  onTap: () => context.goNamed(RouteNames.agentMessages),
                ),
                _MetricCard(
                  index: 3,
                  label: 'Published',
                  icon: Icons.public_rounded,
                  value: counts.whenData((c) => c.published),
                  caption: (_) => totalViews == null || totalViews == 0
                      ? 'Live on Landora'
                      : '${Formatters.views(totalViews)} in total',
                  onTap: () => context.goNamed(RouteNames.agentListings),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            _TwoColumn(
              left: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Panel(
                    title: 'Needs your reply',
                    action: TextButton(
                      onPressed: () =>
                          context.goNamed(RouteNames.agentInspections),
                      child: const Text('All inspections'),
                    ),
                    child: waiting.when(
                      loading: () => const SkeletonBox(height: 140),
                      error: (e, _) => InlineRetry(
                        message: describeError(e),
                        onRetry: () => ref.invalidate(agentInspectionsProvider),
                      ),
                      data: (items) => items.isEmpty
                          ? const _EmptyPanel(
                              icon: Icons.event_available_outlined,
                              message: 'No requests waiting. New inspection requests show up here first.',
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (final (i, r) in items.take(3).indexed)
                                  Reveal(
                                    delay: Duration(milliseconds: 60 * i),
                                    child: InspectionCard(
                                      request: r,
                                      actor: InspectionActor.agent,
                                    ),
                                  ),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  _Panel(
                    title: 'Your listings',
                    action: TextButton(
                      onPressed: () =>
                          context.goNamed(RouteNames.agentListings),
                      child: const Text('View all'),
                    ),
                    child: listings.when(
                      loading: () => const SkeletonBox(height: 180),
                      error: (e, _) => InlineRetry(
                        message: describeError(e),
                        onRetry: () => ref.invalidate(myListingsProvider),
                      ),
                      data: (items) => items.isEmpty
                          ? _EmptyPanel(
                              icon: Icons.add_home_outlined,
                              message: 'You haven’t created a listing yet.',
                              actionLabel: 'Create your first listing',
                              onAction: () =>
                                  context.goNamed(RouteNames.agentNewListing),
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _Pipeline(counts: ListingCounts.of(items)),
                                const SizedBox(height: AppSpacing.lg),
                                for (final (i, p) in items.take(5).indexed)
                                  Reveal(
                                    key: ValueKey(p.id),
                                    delay: Duration(milliseconds: 60 * i),
                                    child: _RecentListingRow(property: p),
                                  ),
                              ],
                            ),
                    ),
                  ),
                ],
              ),
              right: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (verified) ...[
                    const _VerifiedCard(),
                    const SizedBox(height: AppSpacing.xl),
                  ],
                  const _QuickActions(),
                  const SizedBox(height: AppSpacing.xl),
                  const _Panel(
                    title: 'Recent activity',
                    child: _RecentActivity(),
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

String _greeting(DateTime now) => switch (now.hour) {
  < 12 => 'Good morning',
  < 17 => 'Good afternoon',
  _ => 'Good evening',
};

/// One plain sentence about what needs doing today.
String _todayLine(int? requests, int unread) {
  String plural(int n, String one, String many) => n == 1 ? one : many;
  final parts = [
    if ((requests ?? 0) > 0)
      '$requests ${plural(requests!, 'inspection request', 'inspection requests')}',
    if (unread > 0) '$unread unread ${plural(unread, 'message', 'messages')}',
  ];
  if (parts.isEmpty) {
    return 'Nothing is waiting on you. Here’s how your listings are doing.';
  }
  return 'You have ${parts.join(' and ')} waiting.';
}

/// A headline number. The first card turns brand green while something is
/// waiting on the agent, so the eye lands on the one thing to do.
class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.index,
    required this.label,
    required this.icon,
    required this.value,
    required this.caption,
    this.highlight = false,
    this.onTap,
  });

  final int index;
  final String label;
  final IconData icon;
  final AsyncValue<int> value;
  final String Function(int) caption;
  final bool highlight;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final fg = highlight ? Colors.white : context.tokens.textPrimary;
    final muted = highlight
        ? Colors.white.withValues(alpha: 0.72)
        : context.tokens.textSecondary;
    return Reveal(
      delay: Duration(milliseconds: 70 * index),
      child: PressScale(
        scale: 0.98,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 360),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: highlight ? context.colors.primary : context.colors.surface,
            borderRadius: AppRadius.brLg,
            border: Border.all(
              color: highlight ? Colors.transparent : context.tokens.border,
            ),
            boxShadow: highlight ? AppShadows.md : const [],
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: AppRadius.brLg,
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            label,
                            style: context.text.labelMedium?.copyWith(
                              color: muted,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Icon(
                          icon,
                          size: 18,
                          color: highlight
                              ? AppColors.accentGold
                              : context.colors.primary,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    value.when(
                      loading: () => const SkeletonBox(
                        height: 34,
                        width: 52,
                        borderRadius: AppRadius.brXs,
                      ),
                      error: (_, _) => Text(
                        '—',
                        style: context.text.headlineMedium?.copyWith(color: fg),
                      ),
                      data: (n) => _CountUp(
                        value: n,
                        style: context.text.headlineMedium?.copyWith(
                          color: fg,
                          fontWeight: FontWeight.w700,
                          height: 1.05,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      value.hasValue ? caption(value.value!) : ' ',
                      style: context.text.bodySmall?.copyWith(color: muted),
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

/// Counts up to [value] the first time, then eases between new values.
class _CountUp extends StatelessWidget {
  const _CountUp({required this.value, this.style});
  final int value;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.toDouble()),
      duration: reduceMotion(context)
          ? Duration.zero
          : const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) =>
          Text('${v.round()}', style: style, maxLines: 1),
    );
  }
}

/// Where every listing sits: one bar split by status, with a legend.
class _Pipeline extends StatelessWidget {
  const _Pipeline({required this.counts});
  final ListingCounts counts;

  @override
  Widget build(BuildContext context) {
    final other =
        counts.total - counts.published - counts.pending - counts.drafts;
    final parts = [
      ('Published', counts.published, context.colors.primary),
      ('Pending review', counts.pending, AppColors.accentGold),
      (
        'Drafts',
        counts.drafts,
        context.tokens.textSecondary.withValues(alpha: 0.45),
      ),
      if (other > 0) ('Other', other, context.tokens.border),
    ];
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: context.tokens.subtleSurface,
        borderRadius: AppRadius.brMd,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              _CountUp(
                value: counts.total,
                style: context.text.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Total listings',
                  style: context.text.bodyMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: reduceMotion(context)
                ? Duration.zero
                : const Duration(milliseconds: 900),
            curve: Curves.easeOutQuart,
            builder: (context, t, child) => ClipRRect(
              borderRadius: AppRadius.brPill,
              child: Align(
                alignment: Alignment.centerLeft,
                widthFactor: t,
                child: child,
              ),
            ),
            child: SizedBox(
              height: 10,
              child: Row(
                children: [
                  for (final (i, (_, n, color)) in parts.indexed)
                    if (n > 0)
                      Expanded(
                        flex: n,
                        child: Container(
                          margin: EdgeInsets.only(left: i == 0 ? 0 : 2),
                          color: color,
                        ),
                      ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.lg,
            runSpacing: AppSpacing.xs,
            children: [
              for (final (label, n, color) in parts)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(label, style: context.text.bodySmall),
                    const SizedBox(width: 4),
                    Text(
                      '$n',
                      style: context.text.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Shown once the agent is verified: the badge customers see.
class _VerifiedCard extends StatelessWidget {
  const _VerifiedCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: const BoxDecoration(
        borderRadius: AppRadius.brLg,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryDeep],
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.accentGold.withValues(alpha: 0.18),
            ),
            child: const Icon(
              Icons.verified_rounded,
              color: AppColors.accentGold,
              size: 22,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Verified agent',
                  style: context.text.titleMedium?.copyWith(
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Your badge shows on every listing, and you appear in verified-only searches.',
                  style: context.text.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.75),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.accentGold,
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 32),
                  ),
                  onPressed: () => context.goNamed(RouteNames.agentProfileEdit),
                  child: const Text('Edit public profile'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TwoColumn extends StatelessWidget {
  const _TwoColumn({required this.left, required this.right});
  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) {
    if (!context.isDesktop) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          left,
          const SizedBox(height: AppSpacing.xl),
          right,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 3, child: left),
        const SizedBox(width: AppSpacing.xl),
        Expanded(flex: 2, child: right),
      ],
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.title, required this.child, this.action});
  final String title;
  final Widget child;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.brLg,
        side: BorderSide(color: context.tokens.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text(title, style: context.text.titleMedium)),
                ?action,
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            child,
          ],
        ),
      ),
    );
  }
}

class _EmptyPanel extends StatelessWidget {
  const _EmptyPanel({
    required this.message,
    this.icon,
    this.actionLabel,
    this.onAction,
  });
  final String message;
  final IconData? icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: Column(
        children: [
          if (icon != null) ...[
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: context.tokens.subtleSurface,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: context.colors.primary, size: 20),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          Text(
            message,
            style: context.text.bodyMedium,
            textAlign: TextAlign.center,
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: AppSpacing.md),
            AppButton.secondary(
              label: actionLabel!,
              compact: true,
              onPressed: onAction,
            ),
          ],
        ],
      ),
    );
  }
}

class _VerificationBanner extends StatelessWidget {
  const _VerificationBanner({required this.status});
  final VerificationStatus? status;

  @override
  Widget build(BuildContext context) {
    final s = status;
    if (s == null || s == VerificationStatus.approved) {
      return const SizedBox.shrink();
    }
    final (title, message, cta) = switch (s) {
      VerificationStatus.notStarted => (
        'Get verified',
        'Verified agents show a badge on every listing and appear in verified-only searches.',
        'Start verification',
      ),
      VerificationStatus.draft => (
        'Finish your verification',
        'Your application is saved but not yet submitted.',
        'Continue',
      ),
      VerificationStatus.submitted || VerificationStatus.underReview => (
        'Verification under review',
        'The Landora team is reviewing your application. We’ll let you know the outcome.',
        'View status',
      ),
      VerificationStatus.rejected => (
        'Changes requested',
        'Your verification application needs updates before it can be approved.',
        'Review feedback',
      ),
      VerificationStatus.approved => ('', '', ''),
    };
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: context.tokens.subtleSurface,
        borderRadius: AppRadius.brLg,
      ),
      child: Wrap(
        spacing: AppSpacing.lg,
        runSpacing: AppSpacing.md,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.verified_outlined, color: context.colors.primary),
                const SizedBox(width: AppSpacing.md),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: context.text.titleMedium),
                      const SizedBox(height: 2),
                      Text(message, style: context.text.bodyMedium),
                    ],
                  ),
                ),
              ],
            ),
          ),
          AppButton(
            label: cta,
            compact: true,
            onPressed: () => context.goNamed(RouteNames.agentVerification),
          ),
        ],
      ),
    );
  }
}

class _RecentListingRow extends StatelessWidget {
  const _RecentListingRow({required this.property});
  final Property property;

  @override
  Widget build(BuildContext context) {
    final p = property;
    return InkWell(
      borderRadius: AppRadius.brMd,
      onTap: p.status.isEditableByAgent
          ? () => context.go(RoutePaths.editListing(p.id))
          : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            SizedBox(
              width: 64,
              height: 52,
              child: AppNetworkImage(
                p.coverImage,
                borderRadius: AppRadius.brSm,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.title,
                    style: context.text.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    p.price > 0 ? Formatters.naira(p.price) : 'Price not set',
                    style: context.text.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width * 0.32,
              ),
              child: ListingStatusChip(status: p.status),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    Widget action(IconData icon, String label, VoidCallback onTap) => Material(
      color: context.colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.brMd,
        side: BorderSide(color: context.tokens.border),
      ),
      child: InkWell(
        borderRadius: AppRadius.brMd,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Icon(icon, color: context.colors.primary, size: 20),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  label,
                  style: context.text.labelLarge,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Quick actions', style: context.text.titleMedium),
        const SizedBox(height: AppSpacing.md),
        ResponsiveGrid(
          minTileWidth: 170,
          maxColumns: 2,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            action(
              Icons.add_home_outlined,
              'Add listing',
              () => context.goNamed(RouteNames.agentNewListing),
            ),
            action(
              Icons.list_alt_rounded,
              'Manage listings',
              () => context.goNamed(RouteNames.agentListings),
            ),
            action(
              Icons.forum_outlined,
              'Messages',
              () => context.goNamed(RouteNames.agentMessages),
            ),
            action(
              Icons.event_available_outlined,
              'Inspections',
              () => context.goNamed(RouteNames.agentInspections),
            ),
            action(
              Icons.badge_outlined,
              'Edit profile',
              () => context.goNamed(RouteNames.agentProfileEdit),
            ),
          ],
        ),
      ],
    );
  }
}

/// Latest messages and inspection requests, newest first.
class _RecentActivity extends ConsumerWidget {
  const _RecentActivity();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final conversations = ref.watch(conversationsProvider).value;
    final inspections = ref.watch(agentInspectionsProvider).value;
    if (conversations == null || inspections == null) {
      return const SkeletonBox(height: 120);
    }

    final items = <(DateTime, IconData, String, String, String)>[
      for (final c in conversations)
        if (c.lastMessageAt != null)
          (
            c.lastMessageAt!,
            Icons.chat_bubble_outline_rounded,
            c.lastSenderId == user?.id
                ? 'You replied to ${c.customerName}'
                : '${c.customerName} sent a message',
            c.propertyTitle ?? (c.lastMessage ?? ''),
            RoutePaths.chat(c.id),
          ),
      for (final i in inspections)
        (
          i.updatedAt ?? i.createdAt,
          Icons.event_available_outlined,
          '${i.customerName} · inspection ${i.status.label.toLowerCase()}',
          '${i.propertyTitle ?? ''} · ${Formatters.dateTime(i.displayTime)}',
          RoutePaths.agentInspections,
        ),
    ]..sort((a, b) => b.$1.compareTo(a.$1));

    if (items.isEmpty) {
      return const _EmptyPanel(
        message: 'Messages and inspection requests will appear here.',
      );
    }
    return Column(
      children: [
        for (final (at, icon, title, subtitle, route) in items.take(6))
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              backgroundColor: context.tokens.subtleSurface,
              child: Icon(icon, size: 18, color: context.colors.primary),
            ),
            title: Text(
              title,
              style: context.text.titleSmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: Text(
              Formatters.relativeDate(at),
              style: context.text.bodySmall,
            ),
            onTap: () => route.startsWith('/chat/')
                ? context.push(route)
                : context.go(route),
          ),
      ],
    );
  }
}
