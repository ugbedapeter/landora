import 'package:flutter_test/flutter_test.dart';
import 'package:landora/app/router/route_names.dart';
import 'package:landora/features/properties/data/repositories/demo_property_repository.dart';
import 'package:landora/features/properties/domain/entities/property_search_query.dart';
import 'package:landora/shared/data/demo/demo_store.dart';
import 'package:landora/shared/enums/currency.dart';
import 'package:landora/shared/enums/verification_enums.dart';
import 'package:landora/shared/models/verification.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/test_app.dart';

/// The count shown in the badge with [key], or null when there's none.
String? badgeText(WidgetTester tester, Key key) {
  final texts = find.descendant(
    of: find.byKey(key),
    matching: find.byType(Text),
  );
  if (texts.evaluate().isEmpty) return null;
  return tester.widget<Text>(texts.first).data;
}

Key agentNav(String route) => Key('agent-nav-badge-$route');
Key adminNav(String route) => Key('admin-nav-badge-$route');

void main() {
  group('agent badges', () {
    testWidgets('each workspace page counts what is waiting', (tester) async {
      // The demo agent has one inspection request and one listing sent
      // back for changes. Give them a plan that ends in two days, too.
      final store = DemoStore(latency: Duration.zero);
      store.subscriptions['agt-2'] = AgentSubscription(
        id: 'sub-agt-2',
        agentId: 'agt-2',
        planId: 'plan-monthly-15000',
        status: SubscriptionStatus.active,
        currentPeriodStart: DateTime.now().subtract(const Duration(days: 28)),
        currentPeriodEnd: DateTime.now().add(const Duration(days: 2)),
      );
      await openAt(
        tester,
        '/agent',
        size: desktop,
        signedInAs: agentEmail,
        store: store,
      );

      expect(badgeText(tester, agentNav(RouteNames.agentInspections)), '1');
      expect(badgeText(tester, agentNav(RouteNames.agentListings)), '1');
      expect(badgeText(tester, agentNav(RouteNames.agentVerification)), '1');
      expect(badgeText(tester, agentNav(RouteNames.agentPromotions)), isNull);
      // The dashboard prompts a renewal.
      expect(find.byKey(const Key('subscription-reminder')), findsOneWidget);
      expect(find.text('Your plan ends in 2 days'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the phone menu button shows the workspace total', (
      tester,
    ) async {
      await openAt(tester, '/agent', signedInAs: agentEmail);
      // One inspection request and one listing to fix.
      expect(badgeText(tester, const Key('agent-menu-badge')), '2');
      expect(tester.takeException(), isNull);
    });

    testWidgets('agents see waiting work from the marketplace too', (
      tester,
    ) async {
      await openAt(tester, '/account', signedInAs: agentEmail);
      expect(badgeText(tester, const Key('account-agent-badge')), '2');
      expect(find.text('2 things waiting for you'), findsOneWidget);
    });
  });

  group('admin badges', () {
    testWidgets('review queues are counted and clear after review', (
      tester,
    ) async {
      final store = DemoStore(latency: Duration.zero);
      await openAdminAt(tester, '/admin/properties', store: store);

      expect(badgeText(tester, adminNav(RouteNames.adminProperties)), '1');
      expect(badgeText(tester, adminNav(RouteNames.adminVerification)), '1');
      expect(badgeText(tester, adminNav(RouteNames.adminPaidRequests)), isNull);

      final approve = find.byKey(const Key('approve-tb-pending-1'));
      await tester.ensureVisible(approve);
      await settle(tester);
      await tester.tap(approve);
      await settle(tester);
      await tester.tap(find.byKey(const Key('confirm-action')));
      await settle(tester);

      expect(badgeText(tester, adminNav(RouteNames.adminProperties)), isNull);
      expect(tester.takeException(), isNull);
    });
  });

  group('ranking', () {
    test('recommended puts verified agents first, then the newest', () async {
      final store = DemoStore(latency: Duration.zero);
      final page = await DemoPropertyRepository(store)
          .search(const PropertySearchQuery(), pageSize: 100);
      final unpromoted = page.items.where((p) => !p.isPromotedNow).toList();
      final firstUnverified = unpromoted.indexWhere((p) => !p.agentVerified);
      expect(firstUnverified, greaterThan(0));
      expect(
        unpromoted.skip(firstUnverified).every((p) => !p.agentVerified),
        isTrue,
        reason: 'no verified listing ranks below an unverified one',
      );
    });

    test('an explicit sort still wins over verification', () async {
      final store = DemoStore(latency: Duration.zero);
      final page = await DemoPropertyRepository(store).search(
        const PropertySearchQuery(sort: PropertySort.priceLowHigh),
        pageSize: 100,
      );
      final prices = [for (final p in page.items) p.price];
      expect(prices, orderedEquals([...prices]..sort()));
    });

    test('recommended is the default and stays out of the URL', () {
      const q = PropertySearchQuery();
      expect(q.sort, PropertySort.recommended);
      expect(q.toQueryParameters().containsKey('sort'), isFalse);
    });
  });

  testWidgets('listings by verified agents show what was checked', (
    tester,
  ) async {
    final store = DemoStore(latency: Duration.zero);
    final listing = store.publishedProperties.firstWhere(
      (p) => p.agentVerified,
    );
    await openAt(
      tester,
      '/property/${listing.id}',
      size: desktop,
      store: store,
    );
    final checks = find.byKey(const Key('trust-checks'));
    await tester.ensureVisible(checks);
    await settle(tester);
    expect(checks, findsOneWidget);
    expect(find.text('Government ID checked'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
