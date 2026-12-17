// The FCM token API is deprecated in firebase_messaging 17 but remains the
// default; see FirebasePushMessaging.
// ignore_for_file: deprecated_member_use

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/supabase_errors.dart';
import '../domain/push_messaging.dart';

PushMessage _toPush(RemoteMessage m) => PushMessage(
  title: m.notification?.title ?? '',
  body: m.notification?.body ?? '',
  route: switch (m.data['route']) {
    final String r when r.isNotEmpty => r,
    _ => null,
  },
);

/// Firebase Cloud Messaging. Only created once Firebase is initialised
/// (see AppInitializer).
///
/// Uses FCM registration tokens, which the `push` Edge Function sends to
/// with the HTTP v1 API. firebase_messaging 17 marks the token calls as
/// deprecated in favour of opt-in installation-ID registration; tokens stay
/// the default and keep working until that opt-in is turned on.
class FirebasePushMessaging implements PushMessaging {
  FirebasePushMessaging([FirebaseMessaging? messaging])
    : _messaging = messaging ?? FirebaseMessaging.instance;

  final FirebaseMessaging _messaging;

  static bool _allowed(NotificationSettings s) =>
      s.authorizationStatus == AuthorizationStatus.authorized ||
      s.authorizationStatus == AuthorizationStatus.provisional;

  @override
  Future<bool> requestPermission() async =>
      _allowed(await _messaging.requestPermission());

  @override
  Future<bool> hasPermission() async =>
      _allowed(await _messaging.getNotificationSettings());

  @override
  Future<String?> getToken() => _messaging.getToken();

  @override
  Stream<String> get onTokenRefresh => _messaging.onTokenRefresh;

  @override
  Stream<PushMessage> get onForegroundMessage =>
      FirebaseMessaging.onMessage.map(_toPush);

  @override
  Stream<PushMessage> get onMessageOpenedApp =>
      FirebaseMessaging.onMessageOpenedApp.map(_toPush);

  @override
  Future<PushMessage?> getInitialMessage() async {
    final m = await _messaging.getInitialMessage();
    return m == null ? null : _toPush(m);
  }

  @override
  Future<void> deleteToken() => _messaging.deleteToken();
}

/// Device tokens in Supabase, through `register_device_token` and
/// `unregister_device_token` (which act on the caller only).
class SupabaseDeviceTokenRepository implements DeviceTokenRepository {
  SupabaseDeviceTokenRepository(this._client, {this.platform = 'android'});

  final SupabaseClient _client;
  final String platform;

  @override
  Future<void> register(String token) => guardSupabase(
    () => _client.rpc<void>(
      'register_device_token',
      params: {'p_token': token, 'p_platform': platform},
    ),
  );

  @override
  Future<void> unregister(String token) => guardSupabase(
    () => _client.rpc<void>(
      'unregister_device_token',
      params: {'p_token': token},
    ),
  );
}
