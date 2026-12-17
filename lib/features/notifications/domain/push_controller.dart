import 'dart:async';

import '../../../core/services/app_logger.dart';
import 'notification_repository.dart';
import 'push_messaging.dart';

/// Connects this device to push notifications for whoever is signed in:
///
/// * on sign-in, asks to show notifications (once per device) and links
///   the device's token to the account, again whenever Firebase replaces
///   the token;
/// * before sign-out ([forgetDevice]), unlinks the token and invalidates
///   it, so the next person on this phone doesn't get the last one's
///   pushes;
/// * opens the screen a tapped notification points to, and hands pushes
///   that arrive with the app open to [onForeground].
///
/// Every step is best effort: push problems never block signing in or out.
class PushController {
  PushController({
    required this._messaging,
    required this._tokens,
    required this.onOpen,
    required this.onForeground,
    required this._permissionAsked,
    required this._markPermissionAsked,
  });

  final PushMessaging _messaging;
  final DeviceTokenRepository _tokens;

  /// Opens an in-app path (already checked to be a relative path).
  final void Function(String route) onOpen;

  /// A push that arrived while the app was open.
  final void Function(PushMessage message) onForeground;

  final bool Function() _permissionAsked;
  final Future<void> Function() _markPermissionAsked;

  final _subscriptions = <StreamSubscription<Object?>>[];
  bool _started = false;
  String? _userId;

  /// The token linked to the signed-in account, if any.
  String? _token;

  /// For tests.
  String? get linkedToken => _token;

  void _start() {
    if (_started) return;
    _started = true;
    _subscriptions
      ..add(_messaging.onMessageOpenedApp.listen(_opened))
      ..add(_messaging.onForegroundMessage.listen(onForeground))
      ..add(
        _messaging.onTokenRefresh.listen((token) {
          if (_userId != null) unawaited(_link(token));
        }),
      );
    unawaited(
      _messaging.getInitialMessage().then(
        (m) {
          if (m != null) _opened(m);
        },
        onError: (Object e) =>
            AppLogger.warning('Could not read the launch notification', e),
      ),
    );
  }

  void _opened(PushMessage message) {
    final route = safeNotificationRoute(message.route);
    if (route != null) onOpen(route);
  }

  /// Call with the signed-in user's id whenever it changes (null when
  /// signed out).
  Future<void> userChanged(String? userId) async {
    _start();
    final previous = _userId;
    _userId = userId;
    if (userId != null && userId != previous) {
      await _enable();
    } else if (userId == null && previous != null && _token != null) {
      // Signed out without forgetDevice (e.g. the session expired). The
      // account can no longer unlink the token, so make it invalid; the
      // backend drops it the next time it tries to send.
      _token = null;
      await _quietly(_messaging.deleteToken, 'invalidate the push token');
    }
  }

  Future<void> _enable() async {
    try {
      final bool allowed;
      if (_permissionAsked()) {
        allowed = await _messaging.hasPermission();
      } else {
        allowed = await _messaging.requestPermission();
        await _markPermissionAsked();
      }
      if (!allowed) return;
      final token = await _messaging.getToken();
      if (token != null && _userId != null) await _link(token);
    } catch (e) {
      AppLogger.warning('Push notifications could not be turned on', e);
    }
  }

  Future<void> _link(String token) async {
    try {
      await _tokens.register(token);
      _token = token;
    } catch (e) {
      AppLogger.warning('Could not register this device for pushes', e);
    }
  }

  /// Call before signing out, while the account can still unlink the
  /// device. Gives up after a few seconds rather than delay sign-out.
  Future<void> forgetDevice() async {
    final token = _token;
    _token = null;
    if (token == null) return;
    await _quietly(() => _tokens.unregister(token), 'unregister this device');
    await _quietly(_messaging.deleteToken, 'invalidate the push token');
  }

  Future<void> _quietly(Future<void> Function() task, String what) async {
    try {
      await task().timeout(const Duration(seconds: 3));
    } catch (e) {
      AppLogger.warning('Could not $what', e);
    }
  }

  void dispose() {
    for (final s in _subscriptions) {
      unawaited(s.cancel());
    }
    _subscriptions.clear();
  }
}
