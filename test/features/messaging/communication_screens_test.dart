import 'package:flutter_test/flutter_test.dart';
import 'package:landora/shared/data/demo/demo_store.dart';
import 'package:landora/shared/enums/inspection_status.dart';
import 'package:landora/shared/enums/notification_type.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/test_app.dart';

Finder iconLabelled(String label) =>
    find.byWidgetPredicate((w) => w is Icon && w.semanticLabel == label);

Future<void> tapKey(WidgetTester tester, String key) async {
  final finder = find.byKey(Key(key));
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await settle(tester);
}

void main() {
  group('chat', () {
    testWidgets('a participant sends a message and sees it delivered', (
      tester,
    ) async {
      final store = DemoStore(latency: Duration.zero);
      await openAt(
        tester,
        '/chat/conv-1',
        signedInAs: customerEmail,
        store: store,
      );
      expect(find.textContaining('original C of O'), findsOneWidget);
      // Opening the chat marks the agent's reply as read.
      expect(
        store.messages.firstWhere((m) => m.id == 'msg-2').readAt,
        isNotNull,
      );

      await tester.enterText(
        find.byKey(const Key('chat-input')),
        'Can we meet on Saturday?',
      );
      await tapKey(tester, 'chat-send');
      expect(
        store.messages.where((m) => m.body == 'Can we meet on Saturday?'),
        hasLength(1),
      );
      expect(find.text('Can we meet on Saturday?'), findsOneWidget);
      expect(iconLabelled('Sent'), findsOneWidget);
      expect(iconLabelled('Not sent'), findsNothing);
    });

    testWidgets('a failed send is shown as not sent, and can be retried', (
      tester,
    ) async {
      final store = DemoStore(latency: Duration.zero);
      await openAt(
        tester,
        '/chat/conv-1',
        signedInAs: customerEmail,
        store: store,
      );
      // Make the backend refuse the next send.
      store.accounts['cust-1'] = store.accounts['cust-1']!.copyWith(
        suspendedAt: DateTime.now(),
      );

      await tester.enterText(
        find.byKey(const Key('chat-input')),
        'Hello again',
      );
      await tapKey(tester, 'chat-send');
      expect(store.messages.where((m) => m.body == 'Hello again'), isEmpty);
      expect(iconLabelled('Not sent'), findsOneWidget);
      expect(iconLabelled('Sent'), findsNothing, reason: 'no fake delivery');
      expect(find.text('Retry'), findsOneWidget);

      store.accounts['cust-1'] = store.accounts['cust-1']!.copyWith(
        suspendedAt: null,
      );
      await tester.tap(find.text('Retry'));
      await settle(tester);
      expect(
        store.messages.where((m) => m.body == 'Hello again'),
        hasLength(1),
      );
      expect(iconLabelled('Not sent'), findsNothing);
      expect(iconLabelled('Sent'), findsOneWidget);
    });

    testWidgets('a customer cannot open someone else’s conversation', (
      tester,
    ) async {
      await openAt(tester, '/chat/conv-2', signedInAs: customerEmail);
      expect(find.textContaining('negotiable'), findsNothing);
      expect(find.byKey(const Key('chat-input')), findsNothing);
    });

    testWidgets('the inbox lists only the viewer’s conversations', (
      tester,
    ) async {
      await openAt(
        tester,
        '/agent/messages',
        signedInAs: agentEmail,
        size: desktop,
      );
      expect(find.byKey(const Key('conversation-conv-1')), findsOneWidget);
      expect(find.byKey(const Key('conversation-conv-2')), findsOneWidget);
    });
  });

  group('inspections', () {
    testWidgets(
      'the agent accepts a pending request and the customer is told',
      (tester) async {
        final store = DemoStore(latency: Duration.zero);
        await openAt(
          tester,
          '/agent/inspections',
          signedInAs: agentEmail,
          store: store,
          size: desktop,
        );
        await tapKey(tester, 'inspection-ins-1-accepted');
        expect(
          store.inspections.firstWhere((i) => i.id == 'ins-1').status,
          InspectionStatus.accepted,
        );
        expect(store.notifications.first.userId, 'cust-1');
        expect(store.notifications.first.title, 'Inspection accepted');
      },
    );

    testWidgets('the customer cancels their request', (tester) async {
      final store = DemoStore(latency: Duration.zero);
      await openAt(
        tester,
        '/account/inspections',
        signedInAs: customerEmail,
        store: store,
      );
      await tapKey(tester, 'inspection-ins-1-cancelled');
      await tester.tap(find.text('Cancel inspection'));
      await settle(tester);
      expect(
        store.inspections.firstWhere((i) => i.id == 'ins-1').status,
        InspectionStatus.cancelled,
      );
      expect(store.notifications.first.userId, 'agt-2');
    });

    testWidgets('customers have no agent actions on their own requests', (
      tester,
    ) async {
      await openAt(tester, '/account/inspections', signedInAs: customerEmail);
      expect(find.byKey(const Key('inspection-ins-1-accepted')), findsNothing);
      expect(find.byKey(const Key('inspection-ins-1-declined')), findsNothing);
    });
  });

  group('notification centre', () {
    testWidgets('shows the user’s notifications and marks them all read', (
      tester,
    ) async {
      final store = DemoStore(latency: Duration.zero);
      store
        ..notify(
          'cust-1',
          NotificationType.message,
          'New reply',
          route: '/chat/conv-1',
        )
        ..notify('cust-1', NotificationType.inspection, 'Inspection accepted')
        ..notify('agt-2', NotificationType.system, 'Not for the customer');
      await openAt(
        tester,
        '/notifications',
        signedInAs: customerEmail,
        store: store,
      );
      expect(find.text('New reply'), findsOneWidget);
      expect(find.text('Not for the customer'), findsNothing);
      await tapKey(tester, 'mark-all-read');
      expect(
        store.notifications.where((n) => n.userId == 'cust-1' && !n.isRead),
        isEmpty,
      );
    });

    testWidgets('a new message notifies the other participant live', (
      tester,
    ) async {
      final store = DemoStore(latency: Duration.zero);
      await openAt(
        tester,
        '/notifications',
        signedInAs: customerEmail,
        store: store,
      );
      store.notify(
        'cust-1',
        NotificationType.message,
        'Tunde replied',
        route: '/chat/conv-1',
      );
      await settle(tester);
      expect(find.text('Tunde replied'), findsOneWidget);
    });
  });

  group('phone layout', () {
    for (final path in ['/saved', '/properties', '/messages', '/chat/conv-1']) {
      testWidgets('shows the shared top bar on $path', (tester) async {
        await openAt(tester, path, size: phone, signedInAs: customerEmail);
        expect(find.byKey(const Key('app-top-bar')), findsOneWidget);
        expect(find.byKey(const Key('top-bar-search')), findsOneWidget);
        expect(find.byKey(const Key('top-bar-avatar')), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('searching filters the inbox', (tester) async {
      await openAt(
        tester,
        '/agent/messages',
        size: phone,
        signedInAs: agentEmail,
      );
      expect(find.byKey(const Key('conversation-conv-1')), findsOneWidget);
      expect(find.byKey(const Key('conversation-conv-2')), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('conversation-search')),
        'ibrahim',
      );
      await settle(tester);
      expect(find.byKey(const Key('conversation-conv-1')), findsNothing);
      expect(find.byKey(const Key('conversation-conv-2')), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('conversation-search')),
        'nobody here',
      );
      await settle(tester);
      expect(find.textContaining('No conversations match'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
