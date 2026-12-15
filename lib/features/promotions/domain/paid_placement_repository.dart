import '../../../core/services/file_picker_service.dart';
import '../../../shared/models/paid_placement.dart';

/// Paid placements: listing promotions (agents) and advert applications
/// (anyone). Every request is reviewed by an admin before it can be paid
/// for, and nothing goes live without a verified payment.
///
/// Prices always come from the backend's settings; a client can't set the
/// amount it pays.
abstract interface class PaidPlacementRepository {
  Future<PlacementPricing> pricing();

  /// The agent's promotion requests, newest first.
  Future<List<ListingPromotion>> myPromotions(String agentId);

  /// [myPromotions], re-emitted whenever a request changes (e.g. an admin
  /// approves it or a payment activates it).
  Stream<List<ListingPromotion>> watchMyPromotions(String agentId);

  /// Asks to feature or promote one of the agent's live listings.
  Future<ListingPromotion> requestPromotion({
    required String agentId,
    required String propertyId,
    required PromotionKind kind,
    required int weeks,
  });

  /// The user's advert applications, newest first.
  Future<List<AdApplication>> myAdApplications(String userId);

  /// [myAdApplications], live.
  Stream<List<AdApplication>> watchMyAdApplications(String userId);

  /// Uploads an advert image (JPG, PNG or WebP, checked by content) and
  /// returns its public URL.
  Future<String> uploadAdImage(String userId, PickedFile image);

  Future<AdApplication> applyForAdvert(String userId, AdApplicationInput input);

  /// Withdraws a request that hasn't been paid for yet.
  Future<void> cancel(String userId, PaymentPurpose purpose, String id);

  // Admins ------------------------------------------------------------------

  Future<List<ListingPromotion>> allPromotions({PaidRequestStatus? status});

  Future<List<AdApplication>> allAdApplications({PaidRequestStatus? status});

  /// Approves (the requester can then pay) or rejects with a [note].
  Future<void> review(
    PaymentPurpose purpose,
    String id, {
    required bool approve,
    String? note,
  });
}

/// A checkout opened for an approved request.
class PaymentCheckout {
  const PaymentCheckout({
    required this.reference,
    required this.amount,
    this.authorizationUrl,
  });

  final String reference;
  final double amount;

  /// Paystack's hosted payment page. Null for the demo checkout.
  final Uri? authorizationUrl;
}

enum PaymentOutcome { succeeded, pending, failed }

/// Card payments through Paystack. The secret key lives only in the
/// `payments` Edge Function, which also verifies each charge with Paystack
/// before recording it; the app never marks anything as paid itself.
abstract interface class PaymentGateway {
  /// True for the in-memory demo, where no real money moves.
  bool get isDemo;

  /// Opens a checkout for an approved request. The amount is set by the
  /// backend from the request, never by the app.
  ///
  /// For a subscription, [planId] picks which active plan the month is
  /// paid on (the agent can switch plans when renewing); it defaults to
  /// the subscription's current plan.
  Future<PaymentCheckout> startCheckout(
    PaymentPurpose purpose,
    String id, {
    String? planId,
  });

  /// Asks the backend to verify the payment with Paystack.
  Future<PaymentOutcome> confirm(String reference);
}
