import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/floating_nav_bar.dart';
import '../../core/widgets/motion.dart';
import '../../core/widgets/landora_logo.dart';
import '../../features/authentication/providers/auth_providers.dart';
import '../../core/widgets/count_badge.dart';
import '../../features/agent/providers/agent_task_providers.dart';
import '../../features/messaging/providers/messaging_providers.dart';
import '../../features/notifications/presentation/widgets/notification_bell.dart';
import '../../shared/enums/user_role.dart';
import '../../shared/extensions/context_extensions.dart';
import '../router/route_names.dart';
import 'app_top_bar.dart';

/// One customer-app tab. Shared with the agent area so its phone bottom bar
/// matches the marketplace exactly.
class AppTab {
  const AppTab(this.label, this.icon, this.selectedIcon, this.routeName);
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final String routeName;
}

/// Order must match the branches in `appRouterProvider`.
const appTabs = [
  AppTab('Home', Icons.home_outlined, Icons.home_rounded, RouteNames.home),
  AppTab(
    'Explore',
    Icons.search_rounded,
    Icons.search_rounded,
    RouteNames.properties,
  ),
  AppTab(
    'Saved',
    Icons.favorite_border_rounded,
    Icons.favorite_rounded,
    RouteNames.saved,
  ),
  AppTab(
    'Messages',
    Icons.chat_bubble_outline_rounded,
    Icons.chat_bubble_rounded,
    RouteNames.messages,
  ),
  AppTab(
    'Account',
    Icons.person_outline_rounded,
    Icons.person_rounded,
    RouteNames.account,
  ),
];

/// Index of the Messages tab, which carries the unread badge.
const appTabMessagesIndex = 3;

/// Index of the Account tab, which counts an agent's workspace tasks.
const appTabAccountIndex = 4;

/// Adaptive navigation chrome around the tab branches:
/// - mobile: bottom navigation bar
/// - tablet: navigation rail
/// - desktop: top header with inline links and account actions
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onSelect(int index) => navigationShell.goBranch(
    index,
    initialLocation: index == navigationShell.currentIndex,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = navigationShell.currentIndex;
    final unread = ref.watch(unreadMessagesProvider);
    // Agents see what's waiting in their workspace on the Account tab,
    // which leads to the agent dashboard.
    final workspace = ref.watch(agentTasksProvider).workspace;
    int countFor(int i) => switch (i) {
      appTabMessagesIndex => unread,
      appTabAccountIndex => workspace,
      _ => 0,
    };
    Widget icon(int i, IconData data) =>
        CountBadge(count: countFor(i), child: Icon(data));

    final body = SwitchFade(trigger: index, child: navigationShell);
    return switch (context.screenSize) {
      ScreenSize.mobile => Scaffold(
        appBar: const AppTopBar(),
        body: body,
        bottomNavigationBar: FloatingNavBar(
          selectedIndex: index,
          onSelected: _onSelect,
          items: [
            for (final (i, d) in appTabs.indexed)
              FloatingNavItem(
                label: d.label,
                icon: d.icon,
                selectedIcon: d.selectedIcon,
                badgeCount: countFor(i),
              ),
          ],
        ),
      ),
      ScreenSize.tablet => Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: index,
              onDestinationSelected: _onSelect,
              labelType: NavigationRailLabelType.all,
              groupAlignment: -0.9,
              leading: const Padding(
                padding: EdgeInsets.only(
                  top: AppSpacing.lg,
                  bottom: AppSpacing.xl,
                ),
                child: LandoraLogo(size: 40, showWordmark: false),
              ),
              destinations: [
                for (final (i, d) in appTabs.indexed)
                  NavigationRailDestination(
                    icon: icon(i, d.icon),
                    selectedIcon: icon(i, d.selectedIcon),
                    label: Text(d.label),
                  ),
              ],
            ),
            VerticalDivider(width: 1, color: context.tokens.border),
            Expanded(child: body),
          ],
        ),
      ),
      ScreenSize.desktop => Scaffold(
        body: Column(
          children: [
            _DesktopHeader(
              selectedIndex: index,
              onSelect: _onSelect,
              unreadMessages: unread,
            ),
            Expanded(child: body),
          ],
        ),
      ),
    };
  }
}

class _DesktopHeader extends ConsumerWidget {
  const _DesktopHeader({
    required this.selectedIndex,
    required this.onSelect,
    required this.unreadMessages,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final int unreadMessages;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);

    return Material(
      color: context.colors.surface,
      child: Container(
        height: AppDimensions.desktopHeaderHeight,
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: context.tokens.border)),
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: AppDimensions.maxContentWidth + context.pageGutter * 2,
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: context.pageGutter),
              child: Row(
                children: [
                  InkWell(
                    onTap: () => onSelect(0),
                    borderRadius: BorderRadius.circular(8),
                    child: const LandoraLogo(size: 34),
                  ),
                  const SizedBox(width: AppSpacing.xxl),
                  // Links take the remaining width; on very narrow desktop
                  // windows they scroll rather than overflow.
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          // Account lives behind the avatar, so links stop at Messages.
                          for (var i = 0; i < 4; i++)
                            _HeaderLink(
                              label:
                                  i == appTabMessagesIndex && unreadMessages > 0
                                  ? '${appTabs[i].label} ($unreadMessages)'
                                  : appTabs[i].label,
                              selected: selectedIndex == i,
                              onTap: () => onSelect(i),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  if (user == null) ...[
                    if (context.screenWidth >= 1200)
                      TextButton(
                        onPressed: () => context.goNamed(
                          RouteNames.register,
                          queryParameters: {'role': UserRole.agent.name},
                        ),
                        child: const Text('List your property'),
                      ),
                    const SizedBox(width: AppSpacing.sm),
                    OutlinedButton(
                      onPressed: () => context.goNamed(RouteNames.login),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(
                          0,
                          AppDimensions.buttonHeightSmall + 4,
                        ),
                      ),
                      child: const Text('Sign in'),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    FilledButton(
                      onPressed: () => context.goNamed(RouteNames.register),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(
                          0,
                          AppDimensions.buttonHeightSmall + 4,
                        ),
                      ),
                      child: const Text('Create account'),
                    ),
                  ] else ...[
                    const NotificationBell(),
                    const SizedBox(width: AppSpacing.sm),
                    if (user.isAgent) ...[
                      CountBadge(
                        key: const Key('agent-dashboard-badge'),
                        count: ref.watch(agentTasksProvider).workspace,
                        child: OutlinedButton.icon(
                          onPressed: () =>
                              context.goNamed(RouteNames.agentDashboard),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(
                              0,
                              AppDimensions.buttonHeightSmall + 4,
                            ),
                          ),
                          icon: const Icon(
                            Icons.space_dashboard_outlined,
                            size: 18,
                          ),
                          label: const Text('Agent dashboard'),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                    ],
                    Tooltip(
                      message: 'Account',
                      child: InkWell(
                        onTap: () => onSelect(4),
                        customBorder: const CircleBorder(),
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: CircleAvatar(
                            radius: 20,
                            backgroundColor: context.tokens.subtleSurface,
                            foregroundColor: context.colors.primary,
                            child: Text(
                              user.initials,
                              style: context.text.labelLarge?.copyWith(
                                color: context.colors.primary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderLink extends StatelessWidget {
  const _HeaderLink({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? context.colors.primary
        : context.tokens.textSecondary;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: context.text.labelLarge?.copyWith(color: color),
              ),
              const SizedBox(height: 6),
              AnimatedContainer(
                duration: AppDurations.medium,
                height: 2,
                width: selected ? 20 : 0,
                decoration: BoxDecoration(
                  color: context.colors.primary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
