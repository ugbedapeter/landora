import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:landora/features/notifications/domain/push_controller.dart';
import 'package:landora/features/notifications/domain/push_messaging.dart';

class FakeMessaging implements PushMessaging {
  bool allow = true;
  String? token = 'token-1';
  PushMessage? launchedBy;
  int prompts = 0;
  int deleted = 0;
  final refresh = StreamController<String>.broadcast();
  final foreground = StreamController<PushMessage>.broadcast();
  final opened = StreamController<PushMessage>.broadcast();

  @override
  Future<bool> requestPermission() async {
    prompts++;
    return allow;
  }

  @override
  Future<bool> hasPermission() async => allow;

  @override
  Future<String?> getToken() async => token;

  @override
  Stream<String> get onTokenRefresh => refresh.stream;

  @override
  Stream<PushMessage> get onForegroundMessage => foreground.stream;

  @override
  Stream<PushMessage> get onMessageOpenedApp => opened.stream;

  @override
  Future<PushMessage?> getInitialMessage() async => launchedBy;

  @override
  Future<void> deleteToken() async => deleted++;
}

class FakeTokens implements DeviceTokenRepository {
  final linked = <String>{};
  bool fail = false;

  @override
  Future<void> register(String token) async {
    if (fail) throw Exception('offline');
    linked.add(token);
  }

  @override
  Future<void> unregister(String token) async => linked.remove(token);
}

void main() {
  late FakeMessaging messaging;
  late FakeTokens tokens;
  late List<String> opened;
  late List<PushMessage> shown;
  late bool asked;
  late PushController controller;

  setUp(() {
    messaging = FakeMessaging();
    tokens = FakeTokens();
    opened = [];
    shown = [];
    asked = false;
    controller = PushController(
      messaging: messaging,
      tokens: tokens,
      onOpen: opened.add,
      onForeground: shown.add,
      permissionAsked: () => asked,
      markPermissionAsked: () async => asked = true,
    );
    addTearDown(controller.dispose);
  });

  test('signing in links the device, asking permission only once', () async {
    await controller.userChanged('u1');
    expect(tokens.linked, {'token-1'});
    expect(messaging.prompts, 1);
    expect(asked, isTrue);

    // Next launch: no second prompt.
    await controller.userChanged(null);
    await controller.userChanged('u1');
    expect(messaging.prompts, 1);
    expect(tokens.linked, {'token-1'});
  });

  test('nothing is linked when notifications are not allowed', () async {
    messaging.allow = false;
    await controller.userChanged('u1');
    expect(tokens.linked, isEmpty);
    expect(controller.linkedToken, isNull);
  });

  test('a replaced token is linked while signed in, not after', () async {
    await controller.userChanged('u1');
    messaging.refresh.add('token-2');
    await pumpEventQueue();
    expect(tokens.linked, {'token-1', 'token-2'});

    await controller.forgetDevice();
    await controller.userChanged(null);
    messaging.refresh.add('token-3');
    await pumpEventQueue();
    expect(tokens.linked, isNot(contains('token-3')));
  });

  test('forgetting the device unlinks and invalidates the token', () async {
    await controller.userChanged('u1');
    await controller.forgetDevice();
    expect(tokens.linked, isEmpty);
    expect(messaging.deleted, 1);

    // The sign-out that follows has nothing left to do.
    await controller.userChanged(null);
    expect(messaging.deleted, 1);
  });

  test(
    'a session that ends without forgetDevice invalidates the token',
    () async {
      await controller.userChanged('u1');
      await controller.userChanged(null);
      expect(messaging.deleted, 1);
    },
  );

  test('push problems never throw', () async {
    tokens.fail = true;
    await controller.userChanged('u1');
    expect(controller.linkedToken, isNull);
    await controller.forgetDevice();
  });

  test('taps open in-app routes only', () async {
    await controller.userChanged('u1');
    messaging.opened
      ..add(const PushMessage(title: 'New message', route: '/chat/c1'))
      ..add(const PushMessage(title: 'Bad', route: 'https://evil.example'))
      ..add(const PushMessage(title: 'Bad', route: '//evil.example'))
      ..add(const PushMessage(title: 'No link'));
    await pumpEventQueue();
    expect(opened, ['/chat/c1']);
  });

  test('the notification that launched the app is opened', () async {
    messaging.launchedBy = const PushMessage(
      title: 'Inspection confirmed',
      route: '/account/inspections',
    );
    await controller.userChanged('u1');
    await pumpEventQueue();
    expect(opened, ['/account/inspections']);
  });

  test('pushes that arrive with the app open are handed on', () async {
    await controller.userChanged('u1');
    messaging.foreground.add(const PushMessage(title: 'Hello'));
    await pumpEventQueue();
    expect(shown.single.title, 'Hello');
  });
}
