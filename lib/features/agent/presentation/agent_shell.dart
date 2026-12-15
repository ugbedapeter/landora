import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_names.dart';
import '../../../app/shell/app_shell.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/floating_nav_bar.dart';
import '../../../core/widgets/floating_top_bar.dart';
import '../../../core/widgets/landora_logo.dart';
import '../../../core/widgets/motion.dart';
import '../../../shared/extensions/context_extensions.dart';
import '../../authentication/providers/auth_providers.dart';
import '../../../core/widgets/count_badge.dart';
import '../providers/agent_task_providers.dart';
import '../../notifications/presentation/widgets/notification_bell.dart';

class _AgentDestination {
  const _AgentDestination(
    this.label,
    this.icon,
    this.selectedIcon,
    this.routeName,
    this.path,
  );
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final String routeName;
  final String path;
}

const _destinations = [
  _AgentDestination(
    'Overview',
    Icons.space_dashboard_outlined,
    Icons.space_dashboard_rounded,
    RouteNames.agentDashboard,
    RoutePaths.agentDashboard,
  ),
  _AgentDestination(
    'Listings',
    Icons.home_work_outlined,
    Icons.home_work_rounded,
    RouteNames.agentListings,
    RoutePaths.agentListings,
  ),
  _AgentDestination(
    'Messages',
    Icons.forum_outlined,
    Icons.forum_rounded,
    RouteNames.agentMessages,
    RoutePaths.agentMessages,
  ),
  _AgentDestination(
    'Inspections',
    Icons.event_available_outlined,
    Icons.event_available_rounded,
    RouteNames.agentInspections,
    RoutePaths.agentInspections,
  ),
  _AgentDestination(
    'Promotions',
    Icons.rocket_launch_outlined,
    Icons.rocket_launch_rounded,
    RouteNames.agentPromotions,
    RoutePaths.agentPromotions,
  ),
  _AgentDestination(
    'Verification',
    Icons.verified_outlined,
    Icons.verified_rounded,
    RouteNames.agentVerification,
    RoutePaths.agentVerification,
  ),
  _AgentDestination(
    'Profile',
    Icons.badge_outlined,
    Icons.badge_rounded,
    RouteNames.agentProfileEdit,
    RoutePaths.agentProfileEdit,
  ),
];

int _indexFor(String path) {
  for (var i = _destinations.length - 1; i > 0; i--) {
    if (path.startsWith(_destinations[i].path)) return i;
  }
  return 0;
}

/// Navigation chrome for the agent area: sidebar on desktop, rail on
/// tablet, and on phones a header with a drawer plus the marketplace tabs.
class AgentShell extends ConsumerWidget {
  const AgentShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = _indexFor(location);
    final tasks = ref.watch(agentTasksProvider);
    final unread = tasks.messages;
    void select(int i) => context.goNamed(_destinations[i].routeName);

    Widget icon(_AgentDestination d, IconData data) =>
        CountBadge(count: tasks.forRoute(d.routeName), child: Icon(data));

    return switch (context.screenSize) {
      // Phones: shared header, workspace pages in a slide-out drawer, and
      // the same bottom tabs as the marketplace.
      ScreenSize.mobile => Scaffold(
        appBar: const AgentHeader(),
        drawer: _AgentDrawer(
          selectedIndex: index,
          onSelect: select,
          tasks: tasks,
        ),
        body: SwitchFade(trigger: index, child: child),
        bottomNavigationBar: FloatingNavBar(
          // The agent area isn't one of the marketplace tabs.
          selectedIndex: -1,
          onSelected: (i) => context.goNamed(appTabs[i].routeName),
          items: [
            for (final (i, t) in appTabs.indexed)
              FloatingNavItem(
                label: t.label,
                icon: t.icon,
                selectedIcon: t.selectedIcon,
                badgeCount: i == appTabMessagesIndex ? unread : 0,
              ),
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
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                child: IconButton(
                  tooltip: 'Back to marketplace',
                  onPressed: () => context.goNamed(RouteNames.home),
                  icon: const LandoraLogo(size: 36, showWordmark: false),
                ),
              ),
              destinations: [
                for (final d in _destinations)
                  NavigationRailDestination(
                    icon: icon(d, d.icon),
                    selectedIcon: icon(d, d.selectedIcon),
                    label: Text(d.label),
                  ),
              ],
            ),
            VerticalDivider(width: 1, color: context.tokens.border),
            Expanded(child: child),
          ],
        ),
      ),
      ScreenSize.desktop => Scaffold(
        body: Row(
          children: [
            _Sidebar(selectedIndex: index, onSelect: select, tasks: tasks),
            VerticalDivider(width: 1, color: context.tokens.border),
            Expanded(child: child),
          ],
        ),
      ),
    };
  }
}

class _Sidebar extends ConsumerWidget {
  const _Sidebar({
    required this.selectedIndex,
    required this.onSelect,
    required this.tasks,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final AgentTasks tasks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    return Material(
      color: context.colors.surface,
      child: SizedBox(
        width: 260,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.sm,
                    AppSpacing.sm,
                    0,
                    AppSpacing.xs,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: InkWell(
                      onTap: () => context.goNamed(RouteNames.home),
                      child: const LandoraLogo(size: 32),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(
                    left: AppSpacing.sm,
                    bottom: AppSpacing.xl,
                  ),
                  child: Text('Agent workspace', style: context.text.bodySmall),
                ),
                FilledButton.icon(
                  onPressed: () => context.goNamed(RouteNames.agentNewListing),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add listing'),
                ),
                const SizedBox(height: AppSpacing.lg),
                for (var i = 0; i < _destinations.length; i++)
                  _SidebarItem(
                    destination: _destinations[i],
                    selected: i == selectedIndex,
                    onTap: () => onSelect(i),
                    badge: tasks.forRoute(_destinations[i].routeName),
                  ),
                const Spacer(),
                Divider(color: context.tokens.border),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                  ),
                  leading: const Icon(Icons.storefront_outlined),
                  title: const Text('Back to marketplace'),
                  onTap: () => context.goNamed(RouteNames.home),
                ),
                if (user != null)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                    leading: CircleAvatar(
                      radius: 16,
                      backgroundColor: context.tokens.subtleSurface,
                      child: Text(
                        user.initials,
                        style: context.text.labelSmall?.copyWith(
                          color: context.colors.primary,
                        ),
                      ),
                    ),
                    title: Text(
                      user.fullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      user.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () => context.goNamed(RouteNames.account),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.destination,
    required this.selected,
    required this.onTap,
    this.badge = 0,
  });

  final _AgentDestination destination;
  final bool selected;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? context.colors.primary
        : context.tokens.textSecondary;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: selected ? context.tokens.subtleSurface : Colors.transparent,
          borderRadius: AppRadius.brMd,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: AppRadius.brMd,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: AppDurations.slow,
                    // No overshoot: width and margin can't go negative.
                    curve: Curves.easeOutCubic,
                    width: selected ? 4 : 0,
                    height: 18,
                    margin: EdgeInsets.only(
                      right: selected ? AppSpacing.sm : 0,
                    ),
                    decoration: BoxDecoration(
                      color: context.colors.primary,
                      borderRadius: AppRadius.brPill,
                    ),
                  ),
                  AnimatedScale(
                    scale: selected ? 1.1 : 1,
                    duration: AppDurations.medium,
                    curve: Curves.easeOutBack,
                    child: Icon(
                      selected ? destination.selectedIcon : destination.icon,
                      color: color,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      destination.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.labelLarge?.copyWith(
                        color: selected
                            ? context.colors.primary
                            : context.tokens.textPrimary,
                      ),
                    ),
                  ),
                  CountPill(
                    key: Key('agent-nav-badge-${destination.routeName}'),
                    count: badge,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Header shared by every agent page on phones: menu button, Landora
/// wordmark with an "Agent" badge, and notifications.
class AgentHeader extends ConsumerWidget implements PreferredSizeWidget {
  const AgentHeader({super.key});

  static const double barHeight = 60;

  @override
  Size get preferredSize =>
      Size.fromHeight(barHeight + FloatingTopBar.margin.vertical);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Messages already show on the bottom bar; the menu counts the rest.
    final waiting = ref.watch(agentTasksProvider).workspace;
    return FloatingTopBar(
      barHeight: barHeight,
      padding: const EdgeInsets.fromLTRB(8, 0, 4, 0),
      child: Row(
        children: [
          CountBadge(
            key: const Key('agent-menu-badge'),
            count: waiting,
            semanticLabel: '$waiting waiting',
            child: _MenuButton(onTap: () => Scaffold.of(context).openDrawer()),
          ),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Reveal(
              delay: const Duration(milliseconds: 120),
              offset: const Offset(-12, 0),
              duration: const Duration(milliseconds: 480),
              child: GestureDetector(
                onTap: () => context.goNamed(RouteNames.home),
                child: const LandoraLogo(size: 32),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          const Reveal(
            delay: Duration(milliseconds: 220),
            offset: Offset(-8, 0),
            scale: 0.85,
            duration: Duration(milliseconds: 480),
            child: _RoleBadge(),
          ),
          const Spacer(),
          const NotificationBell(),
        ],
      ),
    );
  }
}

class _MenuButton extends StatelessWidget {
  const _MenuButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Open workspace menu',
      child: PressScale(
        scale: 0.88,
        child: Material(
          color: context.tokens.subtleSurface,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox.square(
              dimension: 42,
              child: Icon(
                Icons.menu_rounded,
                size: 24,
                color: context.tokens.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small "AGENT" pill next to the wordmark.
class _RoleBadge extends StatelessWidget {
  const _RoleBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: context.tokens.subtleSurface,
        borderRadius: AppRadius.brPill,
      ),
      child: Text(
        'AGENT',
        style: context.text.labelSmall?.copyWith(
          color: context.colors.primary,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.6,
        ),
      ),
    );
  }
}

/// Phone drawer holding the agent workspace pages. Its contents slide in
/// one after another each time it opens.
class _AgentDrawer extends ConsumerStatefulWidget {
  const _AgentDrawer({
    required this.selectedIndex,
    required this.onSelect,
    required this.tasks,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final AgentTasks tasks;

  @override
  ConsumerState<_AgentDrawer> createState() => _AgentDrawerState();
}

class _AgentDrawerState extends ConsumerState<_AgentDrawer>
    with SingleTickerProviderStateMixin {
  // The drawer is built fresh on every open, so this replays each time.
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 720),
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _stagger(int order, Widget child) {
    if (reduceMotion(context)) return child;
    final start = (order * 0.055).clamp(0.0, 0.6);
    final curve = Interval(start, start + 0.4, curve: Curves.easeOutCubic);
    return AnimatedBuilder(
      animation: _controller,
      child: child,
      builder: (_, child) {
        final t = curve.transform(_controller.value);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(-28 * (1 - t), 0),
            child: child,
          ),
        );
      },
    );
  }

  void _close() => Scaffold.of(context).closeDrawer();

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final width = context.screenWidth * 0.86;
    var order = 0;

    return Drawer(
      width: width > 330 ? 330 : width,
      backgroundColor: context.colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(28)),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  const Flexible(child: LandoraLogo(size: 30)),
                  const SizedBox(width: AppSpacing.sm),
                  const _RoleBadge(),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Close menu',
                    onPressed: _close,
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                children: [
                  if (user != null)
                    _stagger(
                      order++,
                      Material(
                        color: context.tokens.subtleSurface,
                        borderRadius: AppRadius.brLg,
                        child: InkWell(
                          borderRadius: AppRadius.brLg,
                          onTap: () {
                            _close();
                            context.goNamed(RouteNames.account);
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 22,
                                  backgroundColor: context.colors.primary,
                                  child: Text(
                                    user.initials,
                                    style: context.text.labelLarge?.copyWith(
                                      color: context.colors.onPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        user.fullName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: context.text.titleSmall,
                                      ),
                                      Text(
                                        user.email,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: context.text.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  color: context.tokens.textSecondary,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: AppSpacing.lg),
                  _stagger(
                    order++,
                    FilledButton.icon(
                      onPressed: () {
                        _close();
                        context.goNamed(RouteNames.agentNewListing);
                      },
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add listing'),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  _stagger(
                    order++,
                    Padding(
                      padding: const EdgeInsets.only(
                        left: AppSpacing.md,
                        bottom: AppSpacing.sm,
                      ),
                      child: Text(
                        'WORKSPACE',
                        style: context.text.labelSmall?.copyWith(
                          color: context.tokens.textSecondary,
                          letterSpacing: 1.4,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  for (var i = 0; i < _destinations.length; i++)
                    _stagger(
                      order++,
                      _SidebarItem(
                        destination: _destinations[i],
                        selected: i == widget.selectedIndex,
                        onTap: () {
                          _close();
                          widget.onSelect(i);
                        },
                        badge: widget.tasks.forRoute(
                          _destinations[i].routeName,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Divider(height: 1, color: context.tokens.border),
            _stagger(
              order++,
              ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xl,
                  vertical: AppSpacing.xs,
                ),
                leading: const Icon(Icons.storefront_outlined),
                title: const Text('Back to marketplace'),
                onTap: () {
                  _close();
                  context.goNamed(RouteNames.home);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Standard page frame inside the agent area: title, optional actions,
/// scrollable constrained content.
class AgentPage extends StatelessWidget {
  const AgentPage({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.actions = const [],
    this.scrollable = true,
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final Widget child;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final gutter = context.pageGutter;
    final header = Padding(
      padding: EdgeInsets.fromLTRB(
        gutter,
        AppSpacing.xl,
        gutter,
        AppSpacing.lg,
      ),
      child: Wrap(
        spacing: AppSpacing.lg,
        runSpacing: AppSpacing.md,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: context.responsive(
                  mobile: context.text.headlineSmall,
                  desktop: context.text.headlineMedium,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(subtitle!, style: context.text.bodyMedium),
              ],
            ],
          ),
          if (actions.isNotEmpty)
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: actions,
            ),
        ],
      ),
    );
    final body = Padding(
      padding: EdgeInsets.fromLTRB(gutter, 0, gutter, AppSpacing.huge),
      child: child,
    );
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: scrollable
                ? SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [header, body],
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      header,
                      Expanded(child: body),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
