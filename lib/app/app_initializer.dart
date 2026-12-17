import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/services/app_logger.dart';
import '../core/services/local_storage_service.dart';
import '../features/authentication/providers/auth_providers.dart';
import '../features/notifications/providers/push_providers.dart';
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

    final pushReady = await _initPush(config);

    runApp(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(config),
          sharedPreferencesProvider.overrideWithValue(prefs),
          pushReadyProvider.overrideWithValue(pushReady),
        ],
        child: app,
      ),
    );
  }

  /// Starts Firebase for push notifications: Android only, and only when
  /// the Firebase settings are in env.json. A failure leaves the app
  /// working without pushes.
  static Future<bool> _initPush(AppConfig config) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return false;
    }
    if (!config.isPushConfigured) {
      if (!config.isAdmin && config.isSupabaseConfigured) {
        AppLogger.warning(
          'FIREBASE_* settings not set — push notifications are off. '
          'See "Push notifications" in the README.',
        );
      }
      return false;
    }
    try {
      await Firebase.initializeApp(
        options: FirebaseOptions(
          apiKey: config.firebaseApiKey,
          appId: config.firebaseAppId,
          messagingSenderId: config.firebaseSenderId,
          projectId: config.firebaseProjectId,
        ),
      );
      return true;
    } catch (e, s) {
      AppLogger.error('Firebase initialisation failed', e, s);
      return false;
    }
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
