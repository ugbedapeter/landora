import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../authentication/providers/auth_providers.dart';
import '../../providers/notification_providers.dart';

/// Bell icon with the unread count. Hidden for guests.
class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(currentUserProvider) == null) return const SizedBox.shrink();
    final unread = ref.watch(unreadNotificationsProvider);
    return IconButton(
      key: const Key('notification-bell'),
      tooltip: unread == 0 ? 'Notifications' : 'Notifications ($unread unread)',
      onPressed: () => context.push(RoutePaths.notifications),
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text(unread > 99 ? '99+' : '$unread'),
        child: const Icon(Icons.notifications_outlined),
      ),
    );
  }
}
