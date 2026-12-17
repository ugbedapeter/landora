import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Overridden in `AppInitializer` with a real instance before `runApp`.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError(
    'sharedPreferencesProvider must be overridden at startup.',
  ),
);

final localStorageProvider = Provider<LocalStorageService>(
  (ref) => LocalStorageService(ref.watch(sharedPreferencesProvider)),
);

/// Small typed wrapper over [SharedPreferences] for app-level flags.
class LocalStorageService {
  LocalStorageService(this._prefs);

  final SharedPreferences _prefs;

  static const _onboardingSeenKey = 'onboarding_seen';
  static const _themeModeKey = 'theme_mode';
  static const _deviceKeyKey = 'device_key';
  static const _pushPermissionAskedKey = 'push_permission_asked';

  bool get onboardingSeen => _prefs.getBool(_onboardingSeenKey) ?? false;
  Future<void> setOnboardingSeen() => _prefs.setBool(_onboardingSeenKey, true);

  String? get themeMode => _prefs.getString(_themeModeKey);
  Future<void> setThemeMode(String value) =>
      _prefs.setString(_themeModeKey, value);

  /// Whether the app has asked to show notifications on this device, so
  /// it asks once rather than at every launch.
  bool get pushPermissionAsked =>
      _prefs.getBool(_pushPermissionAskedKey) ?? false;
  Future<void> setPushPermissionAsked() =>
      _prefs.setBool(_pushPermissionAskedKey, true);

  /// A random id for this install, made on first use. Lets signed-out
  /// views be counted once a day without identifying anyone.
  String deviceKey() {
    final saved = _prefs.getString(_deviceKeyKey);
    if (saved != null && saved.length >= 16) return saved;
    final random = Random.secure();
    final key = List.generate(
      32,
      (_) => random.nextInt(16).toRadixString(16),
    ).join();
    unawaited(_prefs.setString(_deviceKeyKey, key));
    return key;
  }
}
