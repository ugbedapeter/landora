import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:landora/core/utils/upload_names.dart';

import '../../../core/errors/failure.dart';
import '../../../core/errors/supabase_errors.dart';
import '../../../core/services/app_logger.dart';
import '../../../core/services/file_picker_service.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/services/image_validator.dart';
import '../../../core/services/memory_image_store.dart';
import '../../../core/services/realtime.dart';
import '../../../shared/data/demo/demo_store.dart';
import '../../../shared/data/demo/demo_subscriptions.dart';
import '../../../shared/enums/listing_status.dart';
import '../../../shared/enums/notification_type.dart';
import '../../../shared/models/advertisement.dart';
import '../../../shared/models/app_user.dart';
import '../../../shared/models/paid_placement.dart';
import '../domain/paid_placement_repository.dart';

const _openLimit = 3;

ImageFormat _requireImage(PickedFile image) {
  final error = ImageValidator.validate(image.name, image.bytes);
  if (error != null) throw ValidationFailure(error);
  return ImageValidator.sniff(image.bytes)!;
}

void _checkWeeks(int weeks) {
  if (!placementWeekOptions.contains(weeks)) {
    throw const ValidationFailure('Choose 1, 2 or 4 weeks.');
  }
}

void _checkAdvert(AdApplicationInput input) {
  final error =
      AdApplicationValidator.title(input.title) ??
      AdApplicationValidator.body(input.body) ??
      AdApplicationValidator.link(input.targetUrl);
  if (error != null) throw ValidationFailure(error);
  _checkWeeks(input.weeks);
}

PlacementPricing _pricingOf(DemoStore store) => PlacementPricing(
  featuredPerWeek: store.settings.featuredPricePerWeek,
  promotedPerWeek: store.settings.promotedPricePerWeek,
  adPerWeek: store.settings.adPricePerWeek,
);

/// Starts the paid window once a payment has been confirmed. Mirrors
/// `activate_paid_request` in the database: only an approved request is
/// activated, so calling it twice is harmless.
void activateDemoPaidRequest(
  DemoStore store,
  PaymentPurpose purpose,
  String id, {
  DateTime? now,
  String? planId,
}) {
  final at = now ?? DateTime.now();
  switch (purpose) {
    case PaymentPurpose.listingPromotion:
      final i = store.promotions.indexWhere((p) => p.id == id);
      if (i < 0 || store.promotions[i].status != PaidRequestStatus.approved) {
        return;
      }
      final promo = store.promotions[i];
      final span = Duration(days: promo.weeks * 7);
      store.promotions[i] = promo.copyWith(
        status: PaidRequestStatus.active,
        paidAt: at,
        startsAt: at,
        endsAt: at.add(span),
      );
      final p = store.properties[promo.propertyId];
      if (p != null) {
        DateTime extend(DateTime? until) =>
            (until != null && until.isAfter(at) ? until : at).add(span);
        store.properties[p.id] = promo.kind == PromotionKind.featured
            ? p.copyWith(
                isFeatured: true,
                featuredUntil: extend(p.featuredUntil),
              )
            : p.copyWith(promotedUntil: extend(p.promotedUntil));
        store.emit(DemoTable.properties);
      }
      store.emit(DemoTable.paidRequests);
      store.notify(
        promo.agentId,
        NotificationType.listing,
        '“${promo.title}” is now ${promo.kind.label.toLowerCase()}',
        body:
            'Payment received. It stays ${promo.kind.label.toLowerCase()} '
            'for ${promo.weeks} week(s).',
        route: '/agent/promotions',
      );
    case PaymentPurpose.advertisement:
      final i = store.adApplications.indexWhere((a) => a.id == id);
      if (i < 0 ||
          store.adApplications[i].status != PaidRequestStatus.approved) {
        return;
      }
      final app = store.adApplications[i];
      final ad = Advertisement(
        id: store.newId('ad'),
        title: app.adTitle,
        body: app.body,
        imageUrl: app.imageUrl,
        targetUrl: app.targetUrl,
        placement: app.placement,
        startsAt: at,
        endsAt: at.add(Duration(days: app.weeks * 7)),
        isActive: true,
        createdAt: at,
      );
      store.advertisements.add(ad);
      store.adApplications[i] = app.copyWith(
        status: PaidRequestStatus.active,
        paidAt: at,
        startsAt: ad.startsAt,
        endsAt: ad.endsAt,
        advertisementId: ad.id,
      );
      store.emit(DemoTable.advertisements);
      store.emit(DemoTable.paidRequests);
      store.notify(
        app.applicantId,
        NotificationType.system,
        'Your advert “${app.adTitle}” is live',
        body: 'Payment received. It runs for ${app.weeks} week(s).',
        route: '/account/adverts',
      );
    case PaymentPurpose.subscription:
      final agentId = store.subscriptions.entries
          .where((e) => e.value.id == id)
          .firstOrNull
          ?.key;
      if (agentId != null) {
        activateDemoSubscription(store, agentId, id, now: at, planId: planId);
      }
  }
}

class DemoPaidPlacementRepository implements PaidPlacementRepository {
  DemoPaidPlacementRepository(
    this._store, {
    required AppUser? Function() actor,
    DateTime Function()? clock,
  })
    // ignore: prefer_initializing_formals
    : _actor = actor,
       _clock = clock ?? DateTime.now;

  final DemoStore _store;
  final AppUser? Function() _actor;
  final DateTime Function() _clock;

  void _active(String userId) {
    if (_store.isSuspended(userId)) {
      throw const AuthFailure('Your account is suspended.');
    }
  }

  Future<void> _admin() async {
    await _store.delay();
    final user = _actor();
    if (user == null || !user.isAdmin || _store.isSuspended(user.id)) {
      throw const AuthFailure('Only Landora administrators can do this.');
    }
  }

  @override
  Future<PlacementPricing> pricing() async {
    await _store.delay();
    return _pricingOf(_store);
  }

  @override
  Future<List<ListingPromotion>> myPromotions(String agentId) async {
    await _store.delay();
    return _store.promotions.where((p) => p.agentId == agentId).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Stream<List<ListingPromotion>> watchMyPromotions(String agentId) =>
      _store.watch({DemoTable.paidRequests}, () => myPromotions(agentId));

  @override
  Stream<List<AdApplication>> watchMyAdApplications(String userId) =>
      _store.watch({DemoTable.paidRequests}, () => myAdApplications(userId));

  @override
  Future<ListingPromotion> requestPromotion({
    required String agentId,
    required String propertyId,
    required PromotionKind kind,
    required int weeks,
  }) async {
    await _store.delay();
    _active(agentId);
    _checkWeeks(weeks);
    final p = _store.properties[propertyId];
    if (p == null || p.agentId != agentId) throw const NotFoundFailure();
    if (p.status != ListingStatus.published) {
      throw const ValidationFailure('Only live listings can be promoted.');
    }
    final open = _store.promotions.any(
      (r) => r.propertyId == p.id && r.kind == kind && r.status.isOpen,
    );
    if (open) {
      throw ValidationFailure(
        'This listing already has an open ${kind.label.toLowerCase()} request.',
      );
    }
    final promo = ListingPromotion(
      id: _store.newId('promo'),
      propertyId: p.id,
      agentId: agentId,
      kind: kind,
      weeks: weeks,
      amount: _pricingOf(_store).promotion(kind, weeks),
      status: PaidRequestStatus.pendingReview,
      createdAt: _clock(),
      propertyTitle: p.title,
      propertyImageUrl: p.coverImage.isEmpty ? null : p.coverImage,
      agentName: _store.agents[agentId]?.fullName ?? '',
    );
    _store.promotions.add(promo);
    _store.emit(DemoTable.paidRequests);
    return promo;
  }

  @override
  Future<List<AdApplication>> myAdApplications(String userId) async {
    await _store.delay();
    return _store.adApplications
        .where((a) => a.applicantId == userId)
        .map(_withViews)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  /// With the running advert's view count (`advert_stats`).
  AdApplication _withViews(AdApplication a) => a.advertisementId == null
      ? a
      : a.copyWith(viewCount: _store.views[a.advertisementId] ?? 0);

  @override
  Future<String> uploadAdImage(String userId, PickedFile image) async {
    await _store.delay();
    _active(userId);
    _requireImage(image);
    return MemoryImageStore.put(image.bytes);
  }

  @override
  Future<AdApplication> applyForAdvert(
    String userId,
    AdApplicationInput input,
  ) async {
    await _store.delay();
    _active(userId);
    _checkAdvert(input);
    final open = _store.adApplications
        .where((a) => a.applicantId == userId && a.status.isOpen)
        .length;
    if (open >= _openLimit) {
      throw const ValidationFailure(
        'You have 3 open applications. Wait for a decision or cancel one.',
      );
    }
    final app = AdApplication(
      id: _store.newId('adapp'),
      applicantId: userId,
      applicantName: _store.accounts[userId]?.fullName ?? '',
      adTitle: input.title.trim(),
      body: input.body.trim(),
      imageUrl: input.imageUrl,
      targetUrl: (input.targetUrl?.trim().isEmpty ?? true)
          ? null
          : input.targetUrl!.trim(),
      placement: input.placement,
      weeks: input.weeks,
      amount: _pricingOf(_store).advert(input.weeks),
      status: PaidRequestStatus.pendingReview,
      createdAt: _clock(),
    );
    _store.adApplications.add(app);
    _store.emit(DemoTable.paidRequests);
    return app;
  }

  @override
  Future<void> cancel(String userId, PaymentPurpose purpose, String id) async {
    await _store.delay();
    const done = ValidationFailure('This request can no longer be cancelled.');
    switch (purpose) {
      case PaymentPurpose.listingPromotion:
        final i = _store.promotions.indexWhere(
          (p) => p.id == id && p.agentId == userId,
        );
        if (i < 0 || !_store.promotions[i].canCancel) throw done;
        _store.promotions[i] = _store.promotions[i].copyWith(
          status: PaidRequestStatus.cancelled,
        );
      case PaymentPurpose.advertisement:
        final i = _store.adApplications.indexWhere(
          (a) => a.id == id && a.applicantId == userId,
        );
        if (i < 0 || !_store.adApplications[i].canCancel) throw done;
        _store.adApplications[i] = _store.adApplications[i].copyWith(
          status: PaidRequestStatus.cancelled,
        );
      case PaymentPurpose.subscription:
        throw done;
    }
    _store.emit(DemoTable.paidRequests);
  }

  @override
  Future<List<ListingPromotion>> allPromotions({
    PaidRequestStatus? status,
  }) async {
    await _admin();
    return _store.promotions
        .where((p) => status == null || p.status == status)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<List<AdApplication>> allAdApplications({
    PaidRequestStatus? status,
  }) async {
    await _admin();
    return _store.adApplications
        .where((a) => status == null || a.status == status)
        .map(_withViews)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<void> review(
    PaymentPurpose purpose,
    String id, {
    required bool approve,
    String? note,
  }) async {
    await _admin();
    final reason = note?.trim() ?? '';
    if (!approve && reason.length < 5) {
      throw const ValidationFailure('Give a reason (at least 5 characters).');
    }
    final status = approve
        ? PaidRequestStatus.approved
        : PaidRequestStatus.rejected;
    final at = _clock();
    switch (purpose) {
      case PaymentPurpose.subscription:
        throw const ValidationFailure('Subscriptions aren’t reviewed here.');
      case PaymentPurpose.listingPromotion:
        final i = _store.promotions.indexWhere((p) => p.id == id);
        if (i < 0) throw const NotFoundFailure();
        final promo = _store.promotions[i];
        if (promo.status != PaidRequestStatus.pendingReview) {
          throw const ValidationFailure(
            'This request has already been reviewed.',
          );
        }
        _store.promotions[i] = promo.copyWith(
          status: status,
          reviewNote: reason.isEmpty ? null : reason,
          reviewedAt: at,
        );
        _store.notify(
          promo.agentId,
          NotificationType.listing,
          approve
              ? 'Promotion approved: pay to go live'
              : 'Promotion request not approved',
          body: approve
              ? '“${promo.title}” can be ${promo.kind.label.toLowerCase()} '
                    'for ${promo.weeks} week(s) once you pay '
                    '${Formatters.naira(promo.amount)}.'
              : reason,
          route: '/agent/promotions',
        );
      case PaymentPurpose.advertisement:
        final i = _store.adApplications.indexWhere((a) => a.id == id);
        if (i < 0) throw const NotFoundFailure();
        final app = _store.adApplications[i];
        if (app.status != PaidRequestStatus.pendingReview) {
          throw const ValidationFailure(
            'This application has already been reviewed.',
          );
        }
        _store.adApplications[i] = app.copyWith(
          status: status,
          reviewNote: reason.isEmpty ? null : reason,
          reviewedAt: at,
        );
        _store.notify(
          app.applicantId,
          NotificationType.system,
          approve
              ? 'Advert approved: pay to go live'
              : 'Advert application not approved',
          body: approve
              ? '“${app.adTitle}” runs for ${app.weeks} week(s) once you pay '
                    '${Formatters.naira(app.amount)}.'
              : reason,
          route: '/account/adverts',
        );
    }
    _store.emit(DemoTable.paidRequests);
  }
}

/// Requests go through security-definer RPCs, which take the price from
/// `platform_settings` and enforce ownership, status and limits.
class SupabasePaidPlacementRepository implements PaidPlacementRepository {
  SupabasePaidPlacementRepository(this._client);

  final SupabaseClient _client;

  static const adImagesBucket = 'ad-images';

  static Map<String, dynamic> _row(Object? v) =>
      Map<String, dynamic>.from(v! as Map);

  @override
  Future<PlacementPricing> pricing() => guardSupabase(() async {
    final row = await _client
        .from('platform_settings')
        .select(
          'featured_price_per_week, promoted_price_per_week, '
          'ad_price_per_week',
        )
        .maybeSingle();
    double read(String key, double fallback) =>
        (row?[key] as num?)?.toDouble() ?? fallback;
    return PlacementPricing(
      featuredPerWeek: read('featured_price_per_week', 5000),
      promotedPerWeek: read('promoted_price_per_week', 10000),
      adPerWeek: read('ad_price_per_week', 15000),
    );
  });

  @override
  Future<List<ListingPromotion>> myPromotions(String agentId) =>
      guardSupabase(() async {
        final rows = await _client
            .from('listing_promotions')
            .select()
            .eq('agent_id', agentId)
            .order('created_at', ascending: false);
        return rows.map(ListingPromotion.fromJson).toList();
      });

  @override
  Stream<List<ListingPromotion>> watchMyPromotions(String agentId) =>
      watchQuery(
        _client,
        name: 'listing-promotions',
        sources: [
          (table: 'listing_promotions', column: 'agent_id', value: agentId),
        ],
        load: () => myPromotions(agentId),
      );

  @override
  Stream<List<AdApplication>> watchMyAdApplications(String userId) =>
      watchQuery(
        _client,
        name: 'ad-applications',
        sources: [
          (table: 'ad_applications', column: 'applicant_id', value: userId),
        ],
        load: () => myAdApplications(userId),
      );

  @override
  Future<ListingPromotion> requestPromotion({
    required String agentId,
    required String propertyId,
    required PromotionKind kind,
    required int weeks,
  }) => guardSupabase(() async {
    _checkWeeks(weeks);
    final row = await _client.rpc<Object?>(
      'request_listing_promotion',
      params: {
        'p_property_id': propertyId,
        'p_kind': kind.name,
        'p_weeks': weeks,
      },
    );
    return ListingPromotion.fromJson(_row(row));
  });

  @override
  Future<List<AdApplication>> myAdApplications(String userId) =>
      guardSupabase(() async {
        final rows = await _client
            .from('ad_applications')
            .select()
            .eq('applicant_id', userId)
            .order('created_at', ascending: false);
        return _withViews(rows.map(AdApplication.fromJson).toList());
      });

  /// Adds view counts from `advert_stats` (readable by the applicant and
  /// admins, even after the advert itself ends).
  Future<List<AdApplication>> _withViews(List<AdApplication> apps) async {
    final ids = {for (final a in apps) ?a.advertisementId};
    if (ids.isEmpty) return apps;
    final rows = await _client
        .from('advert_stats')
        .select('advertisement_id, view_count')
        .inFilter('advertisement_id', ids.toList());
    final views = {
      for (final r in rows)
        r['advertisement_id'] as String: (r['view_count'] as num).toInt(),
    };
    return [
      for (final a in apps)
        a.copyWith(viewCount: views[a.advertisementId] ?? a.viewCount),
    ];
  }

  @override
  Future<String> uploadAdImage(String userId, PickedFile image) =>
      guardSupabase(() async {
        final format = _requireImage(image);
        final name = uniqueUploadName();
        final path = '$userId/$name.${format.extension}';
        await _client.storage
            .from(adImagesBucket)
            .uploadBinary(
              path,
              image.bytes,
              fileOptions: FileOptions(contentType: format.contentType),
            );
        return _client.storage.from(adImagesBucket).getPublicUrl(path);
      });

  @override
  Future<AdApplication> applyForAdvert(
    String userId,
    AdApplicationInput input,
  ) => guardSupabase(() async {
    _checkAdvert(input);
    final row = await _client.rpc<Object?>(
      'apply_for_advert',
      params: {
        'p_title': input.title.trim(),
        'p_body': input.body.trim(),
        'p_image_url': input.imageUrl,
        'p_target_url': input.targetUrl?.trim(),
        'p_placement': input.placement.dbValue,
        'p_weeks': input.weeks,
      },
    );
    return AdApplication.fromJson(_row(row));
  });

  @override
  Future<void> cancel(String userId, PaymentPurpose purpose, String id) =>
      guardSupabase(
        () => _client.rpc<void>(
          'cancel_paid_request',
          params: {'p_purpose': purpose.dbValue, 'p_id': id},
        ),
      );

  @override
  Future<List<ListingPromotion>> allPromotions({PaidRequestStatus? status}) =>
      guardSupabase(() async {
        var q = _client.from('listing_promotions').select();
        if (status != null) q = q.eq('status', status.dbValue);
        final rows = await q.order('created_at', ascending: false).limit(200);
        return rows.map(ListingPromotion.fromJson).toList();
      });

  @override
  Future<List<AdApplication>> allAdApplications({PaidRequestStatus? status}) =>
      guardSupabase(() async {
        var q = _client.from('ad_applications').select();
        if (status != null) q = q.eq('status', status.dbValue);
        final rows = await q.order('created_at', ascending: false).limit(200);
        return _withViews(rows.map(AdApplication.fromJson).toList());
      });

  @override
  Future<void> review(
    PaymentPurpose purpose,
    String id, {
    required bool approve,
    String? note,
  }) => guardSupabase(
    () => _client.rpc<void>(
      'admin_review_paid_request',
      params: {
        'p_purpose': purpose.dbValue,
        'p_id': id,
        'p_approve': approve,
        'p_note': note?.trim(),
      },
    ),
  );
}

/// Demo checkout: no card details are collected and no money moves.
/// Confirming a demo payment activates the request, standing in for the
/// verified Paystack charge.
class DemoPaymentGateway implements PaymentGateway {
  DemoPaymentGateway(this._store, {required AppUser? Function() actor})
    // ignore: prefer_initializing_formals
    : _actor = actor;

  final DemoStore _store;
  final AppUser? Function() _actor;

  @override
  bool get isDemo => true;

  @override
  Future<PaymentCheckout> startCheckout(
    PaymentPurpose purpose,
    String id, {
    String? planId,
  }) async {
    await _store.delay();
    final user = _actor();
    if (user == null) throw const AuthFailure('Sign in to pay.');
    if (purpose == PaymentPurpose.subscription) {
      final due = demoSubscriptionDue(_store, user.id, id, planId: planId);
      final reference = _store.newId('demo-pay');
      _store.payments[reference] = DemoPayment(
        reference: reference,
        userId: user.id,
        purpose: purpose,
        requestId: id,
        amount: due.amount,
        planId: due.plan.id,
      );
      return PaymentCheckout(reference: reference, amount: due.amount);
    }
    final PaidRequest? request = switch (purpose) {
      PaymentPurpose.listingPromotion =>
        _store.promotions
            .where((p) => p.id == id && p.agentId == user.id)
            .firstOrNull,
      PaymentPurpose.advertisement =>
        _store.adApplications
            .where((a) => a.id == id && a.applicantId == user.id)
            .firstOrNull,
      PaymentPurpose.subscription => null,
    };
    if (request == null) throw const NotFoundFailure();
    if (!request.canPay) {
      throw const ValidationFailure('This request isn’t awaiting payment.');
    }
    final reference = _store.newId('demo-pay');
    _store.payments[reference] = DemoPayment(
      reference: reference,
      userId: user.id,
      purpose: purpose,
      requestId: id,
      amount: request.amount,
    );
    return PaymentCheckout(reference: reference, amount: request.amount);
  }

  @override
  Future<PaymentOutcome> confirm(String reference) async {
    await _store.delay();
    final payment = _store.payments[reference];
    final user = _actor();
    if (payment == null || user == null || payment.userId != user.id) {
      return PaymentOutcome.failed;
    }
    if (!payment.succeeded) {
      payment.succeeded = true;
      activateDemoPaidRequest(
        _store,
        payment.purpose,
        payment.requestId,
        planId: payment.planId,
      );
    }
    return PaymentOutcome.succeeded;
  }
}

/// Talks to the `payments` Edge Function, which holds the Paystack secret
/// key, sets the amount from the database and verifies each charge.
class SupabasePaymentGateway implements PaymentGateway {
  SupabasePaymentGateway(this._client);

  final SupabaseClient _client;

  @override
  bool get isDemo => false;

  Future<Map<String, dynamic>> _call(Map<String, dynamic> body) async {
    try {
      final res = await _client.functions.invoke('payments', body: body);
      final data = res.data;
      if (data is! Map) throw const UnexpectedFailure();
      return Map<String, dynamic>.from(data);
    } on FunctionException catch (e) {
      final details = e.details;
      // Our function always answers with {"error": "..."}; anything else
      // came from the network, the browser or Supabase's gateway.
      final message = details is Map ? details['error'] as String? : null;
      if (message != null) throw ValidationFailure(message);
      AppLogger.warning('payments function: status ${e.status}, $details');
      throw ValidationFailure(
        e.status == 0
            // No response reached the app: offline, or (on the web) the
            // site isn't in the function's APP_ALLOWED_ORIGINS.
            ? 'We couldn’t reach the payment service. Check your '
                  'connection and try again.'
            : 'The payment service isn’t available right now '
                  '(error ${e.status}). Try again shortly.',
      );
    }
  }

  @override
  Future<PaymentCheckout> startCheckout(
    PaymentPurpose purpose,
    String id, {
    String? planId,
  }) => guardSupabase(() async {
    final data = await _call({
      'action': 'initialize',
      'purpose': purpose.dbValue,
      'request_id': id,
      if (purpose == PaymentPurpose.subscription && planId != null)
        'plan_id': planId,
    });
    final url = Uri.tryParse(data['authorization_url'] as String? ?? '');
    // Only ever open Paystack's own checkout page.
    if (url == null ||
        url.scheme != 'https' ||
        !(url.host == 'paystack.com' || url.host.endsWith('.paystack.com'))) {
      throw const UnexpectedFailure(
        'The payment page couldn’t be opened. Try again.',
      );
    }
    return PaymentCheckout(
      reference: data['reference'] as String,
      amount: (data['amount'] as num).toDouble(),
      authorizationUrl: url,
    );
  });

  @override
  Future<PaymentOutcome> confirm(String reference) => guardSupabase(() async {
    final data = await _call({'action': 'verify', 'reference': reference});
    return switch (data['status']) {
      'succeeded' => PaymentOutcome.succeeded,
      'failed' => PaymentOutcome.failed,
      _ => PaymentOutcome.pending,
    };
  });
}
