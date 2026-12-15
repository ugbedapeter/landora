import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/widgets/floating_top_bar.dart';
import '../../core/widgets/landora_logo.dart';
import '../../core/widgets/motion.dart';
import '../../features/authentication/providers/auth_providers.dart';
import '../../features/notifications/presentation/widgets/notification_bell.dart';
import '../../shared/extensions/context_extensions.dart';
import '../router/route_names.dart';

/// Phone header shown above every marketplace page (Home, Explore, Saved,
/// Messages, Account) and full-screen chats: the Landora mark, search,
/// notifications and the account avatar, in a floating rounded bar.
class AppTopBar extends ConsumerWidget implements PreferredSizeWidget {
  const AppTopBar({super.key});

  static const double barHeight = 60;

  @override
  Size get preferredSize =>
      Size.fromHeight(barHeight + FloatingTopBar.margin.vertical);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);

    return FloatingTopBar(
      key: const Key('app-top-bar'),
      barHeight: barHeight,
      child: Row(
        children: [
          Tooltip(
            message: 'Home',
            child: PressScale(
              scale: 0.9,
              child: GestureDetector(
                onTap: () => context.goNamed(RouteNames.home),
                child: const LandoraLogo(size: 40, showWordmark: false),
              ),
            ),
          ),
          const Spacer(),
          _Entrance(
            order: 0,
            child: IconButton(
              key: const Key('top-bar-search'),
              tooltip: 'Search properties',
              onPressed: () => context.goNamed(RouteNames.properties),
              color: context.tokens.textPrimary,
              icon: const Icon(Icons.search_rounded, size: 26),
            ),
          ),
          const _Entrance(order: 1, child: NotificationBell()),
          const SizedBox(width: AppSpacing.xs),
          _Entrance(
            order: 2,
            child: user == null
                ? TextButton(
                    onPressed: () => context.goNamed(RouteNames.login),
                    child: const Text('Sign in'),
                  )
                : Tooltip(
                    message: 'Account',
                    child: PressScale(
                      scale: 0.9,
                      child: Material(
                        color: context.tokens.subtleSurface,
                        shape: const CircleBorder(),
                        child: InkWell(
                          key: const Key('top-bar-avatar'),
                          customBorder: const CircleBorder(),
                          onTap: () => context.goNamed(RouteNames.account),
                          child: SizedBox.square(
                            dimension: 40,
                            child: Center(
                              child: Text(
                                user.initials,
                                style: context.text.titleSmall?.copyWith(
                                  color: context.colors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Actions drop in one after another the first time the bar appears.
class _Entrance extends StatelessWidget {
  const _Entrance({required this.order, required this.child});

  final int order;
  final Widget child;

  @override
  Widget build(BuildContext context) => Reveal(
    delay: Duration(milliseconds: 160 + 70 * order),
    offset: const Offset(0, -8),
    duration: const Duration(milliseconds: 420),
    child: child,
  );
}
