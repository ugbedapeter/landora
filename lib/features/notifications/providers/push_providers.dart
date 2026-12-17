import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/app_router.dart';
import '../../../app/router/route_names.dart';
import '../../../core/services/local_storage_service.dart';
import '../../../shared/data/backend_providers.dart';
import '../../authentication/providers/auth_providers.dart';
import '../data/push_messaging_impl.dart';
import '../domain/notification_repository.dart';
import '../domain/push_controller.dart';
import '../domain/push_messaging.dart';

/// True once Firebase is initialised: set by AppInitializer on Android
/// builds with Firebase configured. Everywhere else push is off.
final pushReadyProvider = Provider<bool>((ref) => false);

final pushMessagingProvider = Provider<PushMessaging?>(
  (ref) => ref.watch(pushReadyProvider) ? FirebasePushMessaging() : null,
);

final deviceTokenRepositoryProvider = Provider<DeviceTokenRepository?>((ref) {
  if (ref.watch(useDemoBackendProvider)) return null;
  return SupabaseDeviceTokenRepository(ref.watch(supabaseClientProvider));
});

/// The app's root messenger, for showing pushes that arrive while the app
/// is open.
final rootMessengerKeyProvider = Provider<GlobalKey<ScaffoldMessengerState>>(
  (ref) => GlobalKey<ScaffoldMessengerState>(debugLabel: 'root-messenger'),
);

/// Push notifications for the signed-in user, or null when this build
/// has none (web, iOS, admin console, demo backend, Firebase not set up).
/// Read once from the app's root so it starts with the app.
final pushControllerProvider = Provider<PushController?>((ref) {
  final messaging = ref.watch(pushMessagingProvider);
  final tokens = ref.watch(deviceTokenRepositoryProvider);
  if (messaging == null || tokens == null) return null;

  final storage = ref.watch(localStorageProvider);
  final router = ref.watch(appRouterProvider);
  final messenger = ref.watch(rootMessengerKeyProvider);

  final controller = PushController(
    messaging: messaging,
    tokens: tokens,
    permissionAsked: () => storage.pushPermissionAsked,
    markPermissionAsked: storage.setPushPermissionAsked,
    onOpen: (route) => openPushRoute(router, route),
    onForeground: (m) => showForegroundPush(router, messenger, m),
  );
  ref
    ..listen(
      currentUserProvider.select((u) => u?.id),
      (_, id) => unawaited(controller.userChanged(id)),
      fireImmediately: true,
    )
    ..onDispose(controller.dispose);
  return controller;
});

String _currentPath(GoRouter router) =>
    router.routerDelegate.currentConfiguration.uri.path;

/// Opens [route] over the current screen. When the app was launched by
/// the tap, waits for the splash screen to pick the first screen, so back
/// leads somewhere sensible.
void openPushRoute(GoRouter router, String route) {
  bool starting() {
    final path = _currentPath(router);
    return path.isEmpty || path == RoutePaths.splash;
  }

  if (!starting()) {
    unawaited(router.push(route));
    return;
  }
  late final VoidCallback listener;
  listener = () {
    if (starting()) return;
    router.routerDelegate.removeListener(listener);
    unawaited(router.push(route));
  };
  router.routerDelegate.addListener(listener);
}

/// Shows a push that arrived while the app is open as a snack bar, unless
/// its screen is already open (e.g. the chat it is about).
void showForegroundPush(
  GoRouter router,
  GlobalKey<ScaffoldMessengerState> messenger,
  PushMessage message,
) {
  final route = safeNotificationRoute(message.route);
  if (route != null && _currentPath(router) == Uri.parse(route).path) return;
  final text = [
    message.title,
    message.body,
  ].where((s) => s.trim().isNotEmpty).join('\n');
  if (text.isEmpty) return;
  messenger.currentState
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text, maxLines: 3, overflow: TextOverflow.ellipsis),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 5),
        action: route == null
            ? null
            : SnackBarAction(
                label: 'View',
                onPressed: () => unawaited(router.push(route)),
              ),
      ),
    );
}
