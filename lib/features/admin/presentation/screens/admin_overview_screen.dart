import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/responsive_layout.dart';
import '../../../../shared/enums/listing_status.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../domain/admin_entities.dart';
import '../../providers/admin_providers.dart';
import '../widgets/admin_widgets.dart';

class AdminOverviewScreen extends ConsumerWidget {
  const AdminOverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(adminStatsProvider);
    return AdminPage(
      title: 'Overview',
      subtitle: 'Platform totals and what needs attention.',
      actions: [
        IconButton(
          tooltip: 'Refresh',
          onPressed: () => ref.invalidate(adminStatsProvider),
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
      child: AdminAsync<AdminStats>(
        value: stats,
        onRetry: () => ref.invalidate(adminStatsProvider),
        builder: (s) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ResponsiveGrid(
              minTileWidth: 210,
              maxColumns: 4,
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.md,
              children: [
                AdminStatTile(
                  label: 'Total users',
                  value: '${s.totalUsers}',
                  icon: Icons.people_outline_rounded,
                  hint: '${s.customers} customers · ${s.agents} agents',
                  onTap: () => context.goNamed(RouteNames.adminUsers),
                ),
                AdminStatTile(
                  label: 'Agents',
                  value: '${s.agents}',
                  icon: Icons.badge_outlined,
                  hint: '${s.verifiedAgents} verified',
                  onTap: () => context.goNamed(RouteNames.adminAgents),
                ),
                AdminStatTile(
                  label: 'Total properties',
                  value: '${s.totalProperties}',
                  icon: Icons.home_work_outlined,
                  onTap: () => context.goNamed(RouteNames.adminProperties),
                ),
                AdminStatTile(
                  label: 'Published properties',
                  value: '${s.publishedProperties}',
                  icon: Icons.public_rounded,
                  onTap: () => context.goNamed(RouteNames.adminProperties),
                ),
                AdminStatTile(
                  key: const Key('stat-pending-properties'),
                  label: 'Properties awaiting review',
                  value: '${s.pendingProperties}',
                  needsAttention: s.pendingProperties > 0,
                  icon: Icons.hourglass_top_rounded,
                  onTap: () => context.goNamed(
                    RouteNames.adminProperties,
                    queryParameters: {
                      'status': ListingStatus.pendingReview.dbValue,
                    },
                  ),
                ),
                AdminStatTile(
                  key: const Key('stat-pending-verifications'),
                  label: 'Verifications awaiting review',
                  value: '${s.pendingVerifications}',
                  needsAttention: s.pendingVerifications > 0,
                  icon: Icons.pending_actions_outlined,
                  onTap: () => context.goNamed(RouteNames.adminVerification),
                ),
                AdminStatTile(
                  label: 'Active subscriptions',
                  value: '${s.activeSubscriptions}',
                  icon: Icons.workspace_premium_outlined,
                  hint: '${s.awaitingPayment} awaiting payment',
                  onTap: () => context.goNamed(RouteNames.adminSubscriptions),
                ),
                AdminStatTile(
                  label: 'Suspended accounts',
                  value: '${s.suspendedUsers}',
                  icon: Icons.block_rounded,
                  onTap: () => context.goNamed(RouteNames.adminUsers),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xxl),
            Text('Recent activity', style: context.text.titleMedium),
            const SizedBox(height: AppSpacing.md),
            if (s.recent.isEmpty)
              const AdminCard(child: Text('No activity yet.'))
            else
              AdminCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.sm,
                ),
                child: Column(
                  children: [
                    for (final a in s.recent)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          backgroundColor: context.tokens.subtleSurface,
                          child: Icon(
                            _icon(a.kind),
                            size: 18,
                            color: context.colors.primary,
                          ),
                        ),
                        title: Text(
                          a.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: a.subtitle.isEmpty
                            ? null
                            : Text(
                                a.subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                        trailing: Text(
                          Formatters.relativeDate(a.at),
                          style: context.text.bodySmall,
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

  static IconData _icon(AdminActivityKind k) => switch (k) {
    AdminActivityKind.signup => Icons.person_add_alt_outlined,
    AdminActivityKind.listingSubmitted => Icons.home_work_outlined,
    AdminActivityKind.verificationSubmitted => Icons.verified_user_outlined,
    AdminActivityKind.subscriptionCreated => Icons.workspace_premium_outlined,
  };
}

class AdminReportsScreen extends ConsumerWidget {
  const AdminReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reports = ref.watch(adminReportsProvider);
    return AdminPage(
      title: 'Reports',
      subtitle: 'Users, listings and agent activity, from live platform data.',
      child: AdminAsync<AdminReports>(
        value: reports,
        onRetry: () => ref.invalidate(adminReportsProvider),
        builder: (r) {
          final maxGrowth = r.growth.fold<int>(
            1,
            (m, g) => [
              m,
              g.customers + g.agents,
              g.listings,
            ].reduce((a, b) => a > b ? a : b),
          );
          final maxStatus = r.listingsByStatus.values.fold<int>(
            1,
            (m, v) => v > m ? v : m,
          );
          final maxState = r.listingsByState.fold<int>(
            1,
            (m, e) => e.$2 > m ? e.$2 : m,
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Section(
                title: 'Platform growth (last 6 months)',
                child: Column(
                  children: [
                    for (final g in r.growth)
                      _BarRow(
                        label:
                            '${Formatters.shortDate(g.month).split(' ').last} ${g.month.year}',
                        bars: [
                          (
                            'Sign-ups',
                            g.customers + g.agents,
                            context.colors.primary,
                          ),
                          ('Listings', g.listings, context.colors.tertiary),
                        ],
                        max: maxGrowth,
                        detail:
                            '${g.customers} customers · ${g.agents} agents · ${g.listings} listings',
                      ),
                  ],
                ),
              ),
              ResponsiveGrid(
                minTileWidth: 380,
                maxColumns: 2,
                spacing: AppSpacing.lg,
                runSpacing: AppSpacing.lg,
                children: [
                  _Section(
                    title: 'Listings by status',
                    child: Column(
                      children: [
                        for (final e in r.listingsByStatus.entries)
                          _BarRow(
                            label: e.key.label,
                            bars: [('', e.value, context.colors.primary)],
                            max: maxStatus,
                            detail: '${e.value}',
                          ),
                      ],
                    ),
                  ),
                  _Section(
                    title: 'Published listings by state',
                    child: r.listingsByState.isEmpty
                        ? const Text('No published listings yet.')
                        : Column(
                            children: [
                              for (final (state, n) in r.listingsByState)
                                _BarRow(
                                  label: state,
                                  bars: [('', n, context.colors.primary)],
                                  max: maxState,
                                  detail: '$n',
                                ),
                            ],
                          ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              _Section(
                title: 'Agent activity',
                trailing: Text(
                  '${r.totalConversations} conversations · ${r.totalInspections} inspection requests',
                  style: context.text.bodySmall,
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('Agent')),
                      DataColumn(label: Text('Listings'), numeric: true),
                      DataColumn(label: Text('Published'), numeric: true),
                      DataColumn(label: Text('Conversations'), numeric: true),
                      DataColumn(label: Text('Inspections'), numeric: true),
                    ],
                    rows: [
                      for (final a in r.topAgents)
                        DataRow(
                          cells: [
                            DataCell(
                              Text('${a.name}${a.isVerified ? ' ✓' : ''}'),
                            ),
                            DataCell(Text('${a.listings}')),
                            DataCell(Text('${a.published}')),
                            DataCell(Text('${a.conversations}')),
                            DataCell(Text('${a.inspections}')),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.trailing});
  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.lg),
    child: AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpacing.md,
            children: [
              Text(title, style: context.text.titleMedium),
              ?trailing,
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    ),
  );
}

class _BarRow extends StatelessWidget {
  const _BarRow({
    required this.label,
    required this.bars,
    required this.max,
    required this.detail,
  });
  final String label;
  final List<(String, int, Color)> bars;
  final int max;
  final String detail;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
    child: Row(
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: context.text.bodySmall,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Expanded(
          child: Column(
            children: [
              for (final (name, v, color) in bars)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 1),
                  child: Tooltip(
                    message: name.isEmpty ? '$v' : '$name: $v',
                    child: LinearProgressIndicator(
                      value: max == 0 ? 0 : v / max,
                      minHeight: 8,
                      color: color,
                      backgroundColor: context.tokens.subtleSurface,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Flexible(
          child: Text(
            detail,
            style: context.text.labelSmall,
            textAlign: TextAlign.end,
          ),
        ),
      ],
    ),
  );
}
