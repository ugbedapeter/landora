import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:landora/core/errors/failure.dart';
import 'package:landora/core/services/file_picker_service.dart';
import 'package:landora/features/promotions/data/paid_placement_repositories.dart';
import 'package:landora/features/promotions/domain/paid_placement_repository.dart';
import 'package:landora/features/properties/data/repositories/demo_property_repository.dart';
import 'package:landora/features/properties/domain/entities/property_search_query.dart';
import 'package:landora/shared/data/demo/demo_seed.dart';
import 'package:landora/shared/data/demo/demo_store.dart';
import 'package:landora/shared/enums/ad_placement.dart';
import 'package:landora/shared/enums/user_role.dart';
import 'package:landora/shared/models/app_user.dart';
import 'package:landora/shared/models/paid_placement.dart';

const admin = AppUser(
  id: 'adm-1',
  email: 'admin@landora.ng',
  fullName: 'Admin',
  role: UserRole.admin,
);
const agent = AppUser(
  id: DemoSeed.demoAgentId,
  email: 'agent@landora.ng',
  fullName: 'Agent',
  role: UserRole.agent,
);
const customer = AppUser(
  id: 'cust-1',
  email: 'customer@landora.ng',
  fullName: 'Customer',
);

/// A published Ibadan listing owned by the demo agent.
const listingId = 'ib-012';

void main() {
  late DemoStore store;
  AppUser? actor;
  late DemoPaidPlacementRepository repo;
  late DemoPaymentGateway gateway;

  setUp(() {
    store = DemoStore(latency: Duration.zero);
    actor = agent;
    repo = DemoPaidPlacementRepository(store, actor: () => actor);
    gateway = DemoPaymentGateway(store, actor: () => actor);
  });

  Future<ListingPromotion> request(PromotionKind kind, {int weeks = 2}) {
    actor = agent;
    return repo.requestPromotion(
      agentId: agent.id,
      propertyId: listingId,
      kind: kind,
      weeks: weeks,
    );
  }

  Future<void> approve(PaymentPurpose purpose, String id) async {
    actor = admin;
    await repo.review(purpose, id, approve: true);
  }

  Future<PaymentOutcome> pay(AppUser who, PaidRequest r) async {
    actor = who;
    final checkout = await gateway.startCheckout(r.purpose, r.id);
    return gateway.confirm(checkout.reference);
  }

  test('prices come from settings, not the app', () async {
    final promo = await request(PromotionKind.promoted, weeks: 4);
    expect(promo.amount, store.settings.promotedPricePerWeek * 4);
    expect(promo.status, PaidRequestStatus.pendingReview);
  });

  test('a promotion can’t be paid before it is approved', () async {
    final promo = await request(PromotionKind.promoted);
    actor = agent;
    await expectLater(
      gateway.startCheckout(promo.purpose, promo.id),
      throwsA(isA<ValidationFailure>()),
    );
  });

  test('review → payment → promoted listing ranks first in search', () async {
    final promo = await request(PromotionKind.promoted);
    await approve(promo.purpose, promo.id);

    // The agent is told to pay.
    expect(
      store.notifications.first.title,
      'Promotion approved: pay to go live',
    );
    expect(store.notifications.first.route, '/agent/promotions');
    expect(store.properties[listingId]!.isPromotedNow, isFalse);

    expect(await pay(agent, promo), PaymentOutcome.succeeded);

    final live = store.promotions.single;
    expect(live.status, PaidRequestStatus.active);
    expect(live.isLiveAt(DateTime.now()), isTrue);
    expect(live.endsAt!.difference(live.startsAt!).inDays, 14);
    expect(store.properties[listingId]!.isPromotedNow, isTrue);

    final results = await DemoPropertyRepository(store)
        .search(const PropertySearchQuery());
    expect(results.items.first.id, listingId);
  });

  test('a featured boost shows on the home page once paid', () async {
    final promo = await request(PromotionKind.featured, weeks: 1);
    await approve(promo.purpose, promo.id);
    await pay(agent, promo);
    final featured = await DemoPropertyRepository(store).featured(limit: 50);
    expect(featured.map((p) => p.id), contains(listingId));
  });

  test('confirming the same payment twice activates once', () async {
    final promo = await request(PromotionKind.promoted);
    await approve(promo.purpose, promo.id);
    actor = agent;
    final checkout = await gateway.startCheckout(promo.purpose, promo.id);
    await gateway.confirm(checkout.reference);
    final until = store.properties[listingId]!.promotedUntil;
    await gateway.confirm(checkout.reference);
    expect(store.properties[listingId]!.promotedUntil, until);
  });

  test('only one open request per listing and kind', () async {
    await request(PromotionKind.promoted);
    await expectLater(
      request(PromotionKind.promoted),
      throwsA(isA<ValidationFailure>()),
    );
    // A different kind is fine.
    await request(PromotionKind.featured);
  });

  test('agents can’t promote someone else’s listing', () async {
    actor = agent;
    await expectLater(
      repo.requestPromotion(
        agentId: agent.id,
        propertyId: 'lek-001', // agt-1's listing
        kind: PromotionKind.promoted,
        weeks: 1,
      ),
      throwsA(isA<NotFoundFailure>()),
    );
  });

  test('declining needs a reason and notifies the requester', () async {
    final promo = await request(PromotionKind.featured);
    actor = admin;
    await expectLater(
      repo.review(promo.purpose, promo.id, approve: false, note: 'no'),
      throwsA(isA<ValidationFailure>()),
    );
    await repo.review(
      promo.purpose,
      promo.id,
      approve: false,
      note: 'Photos are too dark',
    );
    expect(store.promotions.single.status, PaidRequestStatus.rejected);
    expect(store.notifications.first.body, 'Photos are too dark');
  });

  test('only admins can review or list every request', () async {
    final promo = await request(PromotionKind.promoted);
    actor = agent;
    await expectLater(
      repo.review(promo.purpose, promo.id, approve: true),
      throwsA(isA<AuthFailure>()),
    );
    await expectLater(repo.allPromotions(), throwsA(isA<AuthFailure>()));
  });

  test('cancel works until paid', () async {
    final promo = await request(PromotionKind.promoted);
    await approve(promo.purpose, promo.id);
    actor = agent;
    await repo.cancel(agent.id, promo.purpose, promo.id);
    expect(store.promotions.single.status, PaidRequestStatus.cancelled);
    await expectLater(
      repo.cancel(agent.id, promo.purpose, promo.id),
      throwsA(isA<ValidationFailure>()),
    );
  });

  group('adverts', () {
    const input = AdApplicationInput(
      title: 'Home surveys in Lagos',
      body: 'Verified surveyors, fast turnaround.',
      targetUrl: 'https://example.com',
      placement: AdPlacement.exploreTop,
      weeks: 1,
    );

    test('apply → review → pay → the advert is live', () async {
      actor = customer;
      final app = await repo.applyForAdvert(customer.id, input);
      expect(app.amount, store.settings.adPricePerWeek);
      expect(store.advertisements, isEmpty);

      await approve(app.purpose, app.id);
      expect(store.notifications.first.route, '/account/adverts');

      expect(await pay(customer, app), PaymentOutcome.succeeded);
      final ad = store.advertisements.single;
      expect(ad.title, input.title);
      expect(ad.placement, AdPlacement.exploreTop);
      expect(ad.isLiveAt(DateTime.now()), isTrue);
      expect(store.adApplications.single.advertisementId, ad.id);
    });

    test('links must be https', () async {
      actor = customer;
      await expectLater(
        repo.applyForAdvert(
          customer.id,
          const AdApplicationInput(
            title: 'Hello there',
            targetUrl: 'http://example.com',
            placement: AdPlacement.homeBanner,
            weeks: 1,
          ),
        ),
        throwsA(isA<ValidationFailure>()),
      );
    });

    test('at most three open applications', () async {
      actor = customer;
      for (var i = 0; i < 3; i++) {
        await repo.applyForAdvert(customer.id, input);
      }
      await expectLater(
        repo.applyForAdvert(customer.id, input),
        throwsA(isA<ValidationFailure>()),
      );
    });

    test('other users can’t pay for your advert', () async {
      actor = customer;
      final app = await repo.applyForAdvert(customer.id, input);
      await approve(app.purpose, app.id);
      actor = agent;
      await expectLater(
        gateway.startCheckout(app.purpose, app.id),
        throwsA(isA<NotFoundFailure>()),
      );
    });

    test('advert images are checked by content', () async {
      actor = customer;
      await expectLater(
        repo.uploadAdImage(
          customer.id,
          PickedFile(name: 'ad.png', bytes: Uint8List.fromList([1, 2, 3])),
        ),
        throwsA(isA<ValidationFailure>()),
      );
    });
  });
}
