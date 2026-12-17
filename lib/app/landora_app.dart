import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/theme_controller.dart';
import '../core/widgets/compact_scale.dart';
import '../features/notifications/providers/push_providers.dart';
import 'router/app_router.dart';

/// Root widget of the customer & agent marketplace app.
class LandoraApp extends ConsumerWidget {
  const LandoraApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Starts push notifications (a no-op in builds without them).
    ref.watch(pushControllerProvider);
    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: ref.watch(rootMessengerKeyProvider),
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeProvider),
      builder: _compact,
      routerConfig: ref.watch(appRouterProvider),
    );
  }
}

/// Root widget of the admin console (separate entry point).
class LandoraAdminApp extends ConsumerWidget {
  const LandoraAdminApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: AppConstants.adminAppName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeProvider),
      builder: _compact,
      routerConfig: ref.watch(adminRouterProvider),
    );
  }
}

/// Draws every screen, dialog and sheet a size smaller on phones.
Widget _compact(BuildContext context, Widget? child) =>
    CompactScale(child: child ?? const SizedBox.shrink());
