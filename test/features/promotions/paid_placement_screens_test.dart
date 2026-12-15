import 'package:flutter_test/flutter_test.dart';
import 'package:landora/features/promotions/data/paid_placement_repositories.dart';
import 'package:landora/shared/data/demo/demo_seed.dart';
import 'package:landora/shared/data/demo/demo_store.dart';
import 'package:landora/shared/enums/ad_placement.dart';
import 'package:landora/shared/enums/user_role.dart';
import 'package:landora/shared/models/app_user.dart';
import 'package:landora/shared/models/paid_placement.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/test_app.dart';

const _admin = AppUser(
  id: 'adm-1',
  email: adminEmail,
  fullName: 'Admin',
  role: UserRole.admin,
);

const listingId = 'ib-012';

Future<void> tapAndSettle(WidgetTester tester, Finder f) async {
  // Let scrolls started by text entry finish; a scrolling list ignores taps.
  await settle(tester, const Duration(milliseconds: 400));
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
  await settle(tester);
}

void main() {
  for (final (name, size) in [('phone', phone), ('desktop', desktop)]) {
    testWidgets('agent boosts a listing, then pays once approved ($name)', (
      tester,
    ) async {
      final store = DemoStore(latency: Duration.zero);
      await openAt(
        tester,
        '/agent/listings',
        size: size,
        signedInAs: agentEmail,
        store: store,
      );

      await tapAndSettle(tester, find.byKey(const Key('promote-$listingId')));
      expect(find.text('Boost this listing'), findsOneWidget);
      await tapAndSettle(
        tester,
        find.byKey(const Key('promotion-kind-promoted')),
      );
      await tapAndSettle(tester, find.byKey(const Key('weeks-2')));
      await tapAndSettle(tester, find.byKey(const Key('submit-promotion')));
      expect(find.text('We’re reviewing your request'), findsOneWidget);
      await tapAndSettle(tester, find.text('Done'));
      // The card now shows the request is in review.
      expect(find.text('Promoted request in review'), findsOneWidget);
      expect(tester.takeException(), isNull);

      final promo = store.promotions.single;
      expect(promo.kind, PromotionKind.promoted);
      expect(promo.weeks, 2);
      expect(promo.amount, store.settings.promotedPricePerWeek * 2);

      // An admin approves it.
      await tester.runAsync(
        () => DemoPaidPlacementRepository(
          store,
          actor: () => _admin,
        ).review(promo.purpose, promo.id, approve: true),
      );

      await openAt(
        tester,
        '/agent/promotions',
        size: size,
        signedInAs: agentEmail,
        store: store,
      );
      expect(find.text('Awaiting payment'), findsWidgets);
      await tapAndSettle(tester, find.byKey(Key('pay-request-${promo.id}')));
      expect(find.text('Checkout'), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const Key('confirm-payment')));
      await settle(tester, const Duration(seconds: 1));
      expect(find.text('You’re live'), findsOneWidget);
      await tapAndSettle(tester, find.text('Done'));

      expect(store.properties[listingId]!.isPromotedNow, isTrue);
      expect(find.text('Live'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a user applies for an advert from Account', (tester) async {
    final store = DemoStore(latency: Duration.zero);
    await openAt(
      tester,
      '/account/adverts',
      signedInAs: customerEmail,
      store: store,
    );
    expect(find.text('Advertise on Landora'), findsOneWidget);

    await tapAndSettle(tester, find.byKey(const Key('apply-advert')));
    await tester.enterText(
      find.byKey(const Key('advert-title')),
      'Home surveys in Lagos',
    );
    await tester.enterText(
      find.byKey(const Key('advert-link')),
      'http://not-secure.example',
    );
    await tapAndSettle(tester, find.byKey(const Key('placement-explore_top')));
    await tapAndSettle(tester, find.byKey(const Key('submit-advert')));
    // The link must be https, so nothing is sent.
    expect(find.text('Use a full https:// link'), findsOneWidget);
    expect(store.adApplications, isEmpty);

    await tester.enterText(
      find.byKey(const Key('advert-link')),
      'https://example.com',
    );
    await tapAndSettle(tester, find.byKey(const Key('submit-advert')));
    expect(find.text('We’re reviewing your advert'), findsOneWidget);

    final app = store.adApplications.single;
    expect(app.placement, AdPlacement.exploreTop);
    expect(app.targetUrl, 'https://example.com');
    expect(app.status, PaidRequestStatus.pendingReview);

    await tapAndSettle(tester, find.text('Done'));
    expect(find.text('Home surveys in Lagos'), findsOneWidget);
    expect(find.text('In review'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('admins approve paid requests from the console', (tester) async {
    final store = DemoStore(latency: Duration.zero);
    final promo = await tester.runAsync(
      () => DemoPaidPlacementRepository(store, actor: () => null)
          .requestPromotion(
            agentId: DemoSeed.demoAgentId,
            propertyId: listingId,
            kind: PromotionKind.featured,
            weeks: 1,
          ),
    );
    await openAdminAt(tester, '/admin/paid-requests', store: store);
    expect(find.byKey(Key('admin-paid-${promo!.id}')), findsOneWidget);

    await tapAndSettle(tester, find.byKey(Key('approve-${promo.id}')));
    await tapAndSettle(
      tester,
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Approve'),
      ),
    );
    expect(store.promotions.single.status, PaidRequestStatus.approved);
    // Approval alone never makes it live.
    expect(store.properties[listingId]!.isFeaturedNow, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('admins can open the listing behind a boost request', (
    tester,
  ) async {
    final store = DemoStore(latency: Duration.zero);
    final promo = await tester.runAsync(
      () => DemoPaidPlacementRepository(store, actor: () => null)
          .requestPromotion(
            agentId: DemoSeed.demoAgentId,
            propertyId: listingId,
            kind: PromotionKind.promoted,
            weeks: 2,
          ),
    );
    await openAdminAt(tester, '/admin/paid-requests', store: store);

    await tapAndSettle(tester, find.byKey(Key('view-${promo!.id}')));
    final details = find.byKey(const Key('admin-property-details'));
    expect(details, findsOneWidget);
    final listing = store.properties[listingId]!;
    expect(
      find.descendant(of: details, matching: find.text(listing.title)),
      findsOneWidget,
    );
    expect(find.textContaining('Listing ID $listingId'), findsOneWidget);

    await tapAndSettle(tester, find.byKey(const Key('close-property-details')));
    expect(details, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('admins preview an advert as it will appear', (tester) async {
    final store = DemoStore(latency: Duration.zero);
    final ad = await tester.runAsync(
      () =>
          DemoPaidPlacementRepository(store, actor: () => null).applyForAdvert(
            DemoSeed.demoCustomerId,
            const AdApplicationInput(
              title: 'Home surveys in Lagos',
              body: 'Licensed surveyors, same-week visits.',
              targetUrl: 'https://example.com',
              placement: AdPlacement.homeBanner,
              weeks: 1,
            ),
          ),
    );
    await openAdminAt(tester, '/admin/paid-requests', store: store);
    await tapAndSettle(tester, find.text('Adverts'));

    await tapAndSettle(tester, find.byKey(Key('view-${ad!.id}')));
    final preview = find.byKey(const Key('advert-preview'));
    expect(preview, findsOneWidget);
    expect(
      find.descendant(of: preview, matching: find.text('SPONSORED')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: preview,
        matching: find.text('Licensed surveyors, same-week visits.'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: preview, matching: find.text('https://example.com')),
      findsOneWidget,
    );

    await tapAndSettle(tester, find.byKey(const Key('close-advert-preview')));
    expect(preview, findsNothing);
    expect(tester.takeException(), isNull);
  });
}
