import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/services/app_logger.dart';
import '../core/services/local_storage_service.dart';
import '../features/authentication/providers/auth_providers.dart';
import 'app_config.dart';

/// Boots the app: bindings, global error handling, local storage and
/// (when configured) Supabase. Shared by the customer and admin entry points.
abstract final class AppInitializer {
  static Future<void> run({
    required AppConfig config,
    required Widget app,
  }) async {
    // Clean web URLs (/property/lek-001 instead of /#/property/lek-001) so
    // listing and search links are shareable. No-op on mobile.
    usePathUrlStrategy();
    WidgetsFlutterBinding.ensureInitialized();
    _installErrorHandlers();

    final prefs = await SharedPreferences.getInstance();

    if (config.isSupabaseConfigured) {
      try {
        await Supabase.initialize(
          url: config.supabaseUrl,
          publishableKey: config.supabaseAnonKey,
          debug: kDebugMode,
        );
      } catch (e, s) {
        AppLogger.error('Supabase initialisation failed', e, s);
        rethrow;
      }
    } else {
      AppLogger.warning(
        'SUPABASE_URL / SUPABASE_ANON_KEY not set — running with the in-memory '
        'demo backend. Run with --dart-define-from-file=env.json to connect.',
      );
    }

    runApp(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(config),
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: app,
      ),
    );
  }

  static void _installErrorHandlers() {
    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      AppLogger.error(
        'Flutter framework error',
        details.exception,
        details.stack,
      );
    };

    PlatformDispatcher.instance.onError = (error, stack) {
      AppLogger.error('Uncaught async error', error, stack);
      return true;
    };

    if (kReleaseMode) {
      // Never show the red error screen to users.
      ErrorWidget.builder = (_) => const Material(
        color: Colors.transparent,
        child: Center(
          child: Icon(Icons.error_outline_rounded, color: Colors.grey),
        ),
      );
    }
  }
}
