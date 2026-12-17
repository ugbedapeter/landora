import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_names.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/confirm_sign_out.dart';
import '../../../core/widgets/count_badge.dart';
import '../../../core/widgets/landora_logo.dart';
import '../../../core/widgets/theme_selector.dart';
import '../../../shared/extensions/context_extensions.dart';
import '../../authentication/providers/auth_providers.dart';
import '../domain/admin_entities.dart';
import '../providers/admin_providers.dart';

class AdminSection {
  const AdminSection(this.label, this.icon, this.routeName, this.path);
  final String label;
  final IconData icon;
  final String routeName;
  final String path;
}

const adminSections = [
  AdminSection(
    'Overview',
    Icons.space_dashboard_outlined,
    RouteNames.adminDashboard,
    RoutePaths.adminDashboard,
  ),
  AdminSection(
    'Users',
    Icons.people_outline_rounded,
    RouteNames.adminUsers,
    RoutePaths.adminUsers,
  ),
  AdminSection(
    'Agents',
    Icons.badge_outlined,
    RouteNames.adminAgents,
    RoutePaths.adminAgents,
  ),
  AdminSection(
    'Properties',
    Icons.home_work_outlined,
    RouteNames.adminProperties,
    RoutePaths.adminProperties,
  ),
  AdminSection(
    'Verification',
    Icons.verified_user_outlined,
    RouteNames.adminVerification,
    RoutePaths.adminVerification,
  ),
  AdminSection(
    'Subscriptions',
    Icons.workspace_premium_outlined,
    RouteNames.adminSubscriptions,
    RoutePaths.adminSubscriptions,
  ),
  AdminSection(
    'Advertisements',
    Icons.campaign_outlined,
    RouteNames.adminAds,
    RoutePaths.adminAds,
  ),
  AdminSection(
    'Announcements',
    Icons.notifications_active_outlined,
    RouteNames.adminAnnouncements,
    RoutePaths.adminAnnouncements,
  ),
  AdminSection(
    'Paid requests',
    Icons.payments_outlined,
    RouteNames.adminPaidRequests,
    RoutePaths.adminPaidRequests,
  ),
  AdminSection(
    'User reports',
    Icons.flag_outlined,
    RouteNames.adminContentReports,
    RoutePaths.adminContentReports,
  ),
  AdminSection(
    'Reports',
    Icons.insights_outlined,
    RouteNames.adminReports,
    RoutePaths.adminReports,
  ),
  AdminSection(
    'Settings',
    Icons.tune_rounded,
    RouteNames.adminSettings,
    RoutePaths.adminSettings,
  ),
];

/// How many items wait in a section's review queue.
int adminSectionCount(AdminTaskCounts? counts, String routeName) =>
    switch (routeName) {
      RouteNames.adminProperties => counts?.listingsToReview ?? 0,
      RouteNames.adminVerification => counts?.applicationsToReview ?? 0,
      RouteNames.adminPaidRequests => counts?.paidRequestsToReview ?? 0,
      RouteNames.adminContentReports => counts?.reportsToReview ?? 0,
      _ => 0,
    };

int adminSectionIndex(String path) {
  for (var i = adminSections.length - 1; i > 0; i--) {
    if (path.startsWith(adminSections[i].path)) return i;
  }
  return 0;
}

/// Admin console frame: sidebar on desktop, rail on tablets, drawer on
/// narrow windows.
class AdminShell extends ConsumerWidget {
  const AdminShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = adminSectionIndex(location);
    final counts = ref.watch(adminTaskCountsProvider).value;
    void select(int i) => context.goNamed(adminSections[i].routeName);
    Future<void> signOut() async {
      if (!await confirmSignOut(context)) return;
      await ref.read(authRepositoryProvider).signOut();
    }

    return switch (context.screenSize) {
      ScreenSize.desktop => Scaffold(
        body: Row(
          children: [
            SizedBox(
              width: 260,
              child: _Sidebar(
                selected: index,
                onSelect: select,
                onSignOut: signOut,
              ),
            ),
            VerticalDivider(width: 1, color: context.tokens.border),
            Expanded(child: child),
          ],
        ),
      ),
      ScreenSize.tablet => Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: index,
              onDestinationSelected: select,
              labelType: NavigationRailLabelType.all,
              leading: const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
                child: LandoraLogo(size: 32, showWordmark: false),
              ),
              trailing: Padding(
                padding: const EdgeInsets.only(top: AppSpacing.lg),
                child: Column(
                  children: [
                    const ThemeModeMenuButton(),
                    IconButton(
                      tooltip: 'Sign out',
                      onPressed: signOut,
                      icon: const Icon(Icons.logout_rounded),
                    ),
                  ],
                ),
              ),
              destinations: [
                for (final s in adminSections)
                  NavigationRailDestination(
                    icon: CountBadge(
                      count: adminSectionCount(counts, s.routeName),
                      child: Icon(s.icon),
                    ),
                    label: Text(s.label),
                  ),
              ],
            ),
            VerticalDivider(width: 1, color: context.tokens.border),
            Expanded(child: child),
          ],
        ),
      ),
      ScreenSize.mobile => Scaffold(
        appBar: AppBar(
          title: Text(adminSections[index].label),
          leading: Builder(
            builder: (c) => IconButton(
              tooltip: 'Open menu',
              onPressed: () => Scaffold.of(c).openDrawer(),
              icon: CountBadge(
                key: const Key('admin-menu-badge'),
                count: counts?.total ?? 0,
                child: const Icon(Icons.menu_rounded),
              ),
            ),
          ),
        ),
        drawer: Builder(
          builder: (drawerContext) => Drawer(
            child: _Sidebar(
              selected: index,
              onSelect: (i) {
                Navigator.of(drawerContext).pop();
                select(i);
              },
              onSignOut: signOut,
            ),
          ),
        ),
        body: child,
      ),
    };
  }
}

class _Sidebar extends ConsumerWidget {
  const _Sidebar({
    required this.selected,
    required this.onSelect,
    required this.onSignOut,
  });

  final int selected;
  final ValueChanged<int> onSelect;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final counts = ref.watch(adminTaskCountsProvider).value;
    return Material(
      color: context.colors.surface,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.sm,
                  AppSpacing.sm,
                  0,
                  AppSpacing.xl,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    children: [
                      LandoraLogo(size: 30),
                      SizedBox(width: 8),
                      AdminTag(),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  children: [
                    for (var i = 0; i < adminSections.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: ListTile(
                          key: Key('admin-nav-${adminSections[i].routeName}'),
                          selected: i == selected,
                          selectedTileColor: context.tokens.subtleSurface,
                          selectedColor: context.colors.primary,
                          iconColor: context.tokens.textSecondary,
                          shape: const RoundedRectangleBorder(
                            borderRadius: AppRadius.brMd,
                          ),
                          leading: Icon(adminSections[i].icon, size: 22),
                          title: Text(
                            adminSections[i].label,
                            style: context.text.labelLarge?.copyWith(
                              color: i == selected
                                  ? context.colors.primary
                                  : null,
                            ),
                          ),
                          trailing: CountPill(
                            key: Key(
                              'admin-nav-badge-${adminSections[i].routeName}',
                            ),
                            count: adminSectionCount(
                              counts,
                              adminSections[i].routeName,
                            ),
                          ),
                          onTap: () => onSelect(i),
                        ),
                      ),
                  ],
                ),
              ),
              Divider(color: context.tokens.border),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                ),
                title: Text(
                  user?.fullName ?? '',
                  style: context.text.titleSmall,
                ),
                subtitle: Text(
                  user?.email ?? '',
                  style: context.text.bodySmall,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const ThemeModeMenuButton(),
                    IconButton(
                      tooltip: 'Sign out',
                      icon: const Icon(Icons.logout_rounded),
                      onPressed: onSignOut,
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

class AdminTag extends StatelessWidget {
  const AdminTag({super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: context.colors.secondaryContainer,
      borderRadius: AppRadius.brPill,
    ),
    child: Text(
      'ADMIN',
      style: context.text.labelSmall?.copyWith(
        color: context.colors.onSecondaryContainer,
      ),
    ),
  );
}
