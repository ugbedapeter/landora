import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

/// Thin logging facade. Swap the body for Sentry/Crashlytics later without
/// touching call sites.
abstract final class AppLogger {
  static void info(String message) => developer.log(message, name: 'landora');

  static void warning(String message, [Object? error]) =>
      developer.log(message, name: 'landora', level: 900, error: error);

  static void error(String message, Object error, [StackTrace? stack]) {
    developer.log(
      message,
      name: 'landora',
      level: 1000,
      error: error,
      stackTrace: stack,
    );
    if (kDebugMode) {
      debugPrint('[landora] $message: $error');
    }
  }
}
