/// A push notification as the app sees it.
class PushMessage {
  const PushMessage({required this.title, this.body = '', this.route});

  final String title;
  final String body;

  /// In-app path to open when tapped, e.g. `/chat/<id>`. Unchecked: pass
  /// it through `safeNotificationRoute` before navigating.
  final String? route;
}

/// The device side of push notifications (Firebase Cloud Messaging on
/// Android). Kept behind an interface so the app logic can be tested
/// without Firebase.
abstract interface class PushMessaging {
  /// Asks the user to allow notifications (Android 13+ shows a prompt the
  /// first time). True if they are allowed.
  Future<bool> requestPermission();

  /// Whether notifications are allowed, without asking.
  Future<bool> hasPermission();

  /// This device's push token, or null if it can't get one (offline, no
  /// Google Play services).
  Future<String?> getToken();

  /// New tokens, when Firebase replaces the current one.
  Stream<String> get onTokenRefresh;

  /// Pushes that arrive while the app is open (Android shows nothing for
  /// these by itself).
  Stream<PushMessage> get onForegroundMessage;

  /// Notifications the user tapped while the app was in the background.
  Stream<PushMessage> get onMessageOpenedApp;

  /// The notification that launched the app, if it was closed.
  Future<PushMessage?> getInitialMessage();

  /// Invalidates this device's token, so nothing more is delivered to it.
  Future<void> deleteToken();
}

/// Where the backend sends pushes: the signed-in user's devices.
abstract interface class DeviceTokenRepository {
  /// Links [token] to the signed-in user (moving it from anyone else who
  /// used this device).
  Future<void> register(String token);

  /// Unlinks [token] from the signed-in user.
  Future<void> unregister(String token);
}
