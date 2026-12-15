import 'package:flutter_test/flutter_test.dart';
import 'package:landora/features/properties/presentation/screens/property_listing_screen.dart';
import 'package:landora/features/properties/presentation/widgets/property_card.dart';
import 'package:landora/shared/data/demo/demo_store.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/test_app.dart';

void main() {
  group('Property listing screen', () {
    testWidgets('desktop shows a filter sidebar and a results grid', (
      tester,
    ) async {
      await openAt(tester, '/properties', size: desktop);
      expect(find.byType(PropertyListingScreen), findsOneWidget);
      expect(find.text('Verified agents only'), findsOneWidget);
      expect(find.byTooltip('Filters'), findsNothing);
      expect(find.byType(PropertyCard), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('phone opens filters in a bottom sheet', (tester) async {
      await openAt(tester, '/properties');
      expect(find.text('Verified agents only'), findsNothing);
      await tester.tap(find.byTooltip('Filters'));
      await settle(tester);
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.text('Verified agents only'), findsOneWidget);

      await tester.ensureVisible(find.text('Verified agents only'));
      await tester.pump();
      await tester.tap(find.text('Verified agents only'));
      await tester.pump();
      await tester.tap(find.text('Show results'));
      await settle(tester);

      expect(find.byType(BottomSheet), findsNothing);
      // Phones show compact rows by default.
      final rows = tester.widgetList<PropertyListTile>(
        find.byType(PropertyListTile),
      );
      expect(rows, isNotEmpty);
      expect(rows.every((c) => c.property.agentVerified), isTrue);
      expect(
        find.text('Verified agents'),
        findsOneWidget,
        reason: 'active filter chip',
      );
    });

    testWidgets('filters in the URL are applied', (tester) async {
      await openAt(
        tester,
        '/properties?for=rent&type=apartment',
        size: desktop,
      );
      expect(find.text('Apartments for rent'), findsWidgets);
      final cards = tester.widgetList<PropertyCard>(find.byType(PropertyCard));
      expect(cards, isNotEmpty);
      for (final c in cards) {
        expect(c.property.transactionType.name, 'rent');
        expect(c.property.category.name, 'apartment');
      }
    });

    testWidgets('no matches shows an empty state with a way out', (
      tester,
    ) async {
      await openAt(tester, '/properties?q=zzzznotaplace', size: desktop);
      expect(find.byType(PropertyCard), findsNothing);
      expect(find.text('Clear filters'), findsOneWidget);
    });
  });

  group('Property details', () {
    testWidgets('shows the listing, agent and actions', (tester) async {
      final store = DemoStore(latency: Duration.zero);
      final property = store.publishedProperties.first;
      await openAt(
        tester,
        '/property/${property.id}',
        size: desktop,
        store: store,
      );

      expect(find.text(property.title), findsWidgets);
      expect(find.text('About this property'), findsOneWidget);
      expect(find.text('Chat with agent'), findsWidgets);
      expect(find.text('Schedule inspection'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('guests are asked to sign in before contacting an agent', (
      tester,
    ) async {
      final store = DemoStore(latency: Duration.zero);
      final property = store.publishedProperties.first;
      await openAt(tester, '/property/${property.id}', store: store);

      // Phones use the sticky action bar.
      await tester.tap(find.text('Chat'));
      await tester.pump();
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.textContaining('Sign in'), findsWidgets);
    });

    testWidgets('signed-in customers start a conversation with the agent', (
      tester,
    ) async {
      final store = DemoStore(latency: Duration.zero);
      final property = store.publishedProperties.firstWhere(
        (p) => !store.conversations.any(
          (c) => c.propertyId == p.id && c.customerId == 'cust-1',
        ),
      );
      await openAt(
        tester,
        '/property/${property.id}',
        signedInAs: customerEmail,
        store: store,
      );

      await tester.tap(find.text('Chat'));
      await settle(tester);
      final message = find.byKey(const Key('enquiry-message'));
      expect(message, findsOneWidget);

      // Empty messages are refused.
      await tester.enterText(message, '   ');
      await tester.ensureVisible(find.text('Send message'));
      await tester.tap(find.text('Send message'));
      await tester.pump();
      expect(find.text('Write a message'), findsOneWidget);

      await tester.enterText(
        message,
        'Is this still available for viewing this weekend?',
      );
      await tester.tap(find.text('Send message'));
      await settle(tester);

      final conversation = store.conversations.singleWhere(
        (c) => c.propertyId == property.id && c.customerId == 'cust-1',
      );
      expect(conversation.agentId, property.agentId);
      expect(
        store.messages.where((m) => m.conversationId == conversation.id),
        hasLength(1),
      );
      // Opens the conversation, where the stored message shows as sent.
      expect(
        find.text('Is this still available for viewing this weekend?'),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate((w) => w is Icon && w.semanticLabel == 'Sent'),
        findsOneWidget,
      );
      // The agent is notified.
      expect(
        store.notifications.any(
          (n) =>
              n.userId == property.agentId &&
              n.route == '/chat/${conversation.id}',
        ),
        isTrue,
      );
    });

    testWidgets('unpublished listings are not found', (tester) async {
      final store = DemoStore(latency: Duration.zero);
      await openAt(tester, '/property/tb-pending-1', store: store);
      expect(find.text('2 Bedroom Apartment in Gbagada Phase 2'), findsNothing);
    });
  });

  testWidgets('agent public profile shows listings and no ratings', (
    tester,
  ) async {
    final store = DemoStore(latency: Duration.zero);
    final agent = store.agents.values.firstWhere((a) => a.isVerified);
    await openAt(tester, '/agents/${agent.id}', size: desktop, store: store);

    expect(find.text(agent.fullName), findsWidgets);
    expect(find.text('Verified agent'), findsWidgets);
    expect(
      find.textContaining(RegExp('rating|review', caseSensitive: false)),
      findsNothing,
    );
    expect(find.byType(PropertyCard), findsWidgets);
  });
}
