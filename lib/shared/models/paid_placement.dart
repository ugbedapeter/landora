import 'package:material_ui/material_ui.dart';

import '../enums/ad_placement.dart';

/// What a payment is for (`payment_purpose` in the database).
enum PaymentPurpose {
  listingPromotion('listing_promotion'),
  advertisement('advertisement'),

  /// One month of an agent's verification plan.
  subscription('subscription');

  const PaymentPurpose(this.dbValue);
  final String dbValue;
}

/// Paid placements an agent can request for a live listing.
enum PromotionKind {
  featured(
    'Featured',
    'Shown in Featured properties on the home page.',
    Icons.star_rounded,
  ),
  promoted(
    'Promoted',
    'Shown first in Explore search results that match it.',
    Icons.rocket_launch_rounded,
  );

  const PromotionKind(this.label, this.description, this.icon);
  final String label;
  final String description;
  final IconData icon;

  static PromotionKind fromDb(String? v) =>
      values.firstWhere((k) => k.name == v, orElse: () => featured);
}

/// Lifecycle of a paid request. Every request is reviewed before payment;
/// only a verified payment makes it [active].
enum PaidRequestStatus {
  pendingReview('pending_review', 'In review'),
  approved('approved', 'Awaiting payment'),
  rejected('rejected', 'Not approved'),
  active('active', 'Live'),
  cancelled('cancelled', 'Cancelled');

  const PaidRequestStatus(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static PaidRequestStatus fromDb(String? v) =>
      values.firstWhere((s) => s.dbValue == v, orElse: () => pendingReview);

  bool get isOpen => this == pendingReview || this == approved;
}

/// Durations offered for paid placements.
const placementWeekOptions = [1, 2, 4];

/// Weekly prices (₦), set by admins in platform settings.
class PlacementPricing {
  const PlacementPricing({
    required this.featuredPerWeek,
    required this.promotedPerWeek,
    required this.adPerWeek,
  });

  final double featuredPerWeek;
  final double promotedPerWeek;
  final double adPerWeek;

  double promotion(PromotionKind kind, int weeks) =>
      (kind == PromotionKind.featured ? featuredPerWeek : promotedPerWeek) *
      weeks;

  double advert(int weeks) => adPerWeek * weeks;
}

DateTime? _date(Object? v) =>
    v == null ? null : DateTime.parse(v as String).toLocal();

/// Shared shape of promotion requests and advert applications, so the
/// status card, timeline and payment flow work for both.
sealed class PaidRequest {
  const PaidRequest({
    required this.id,
    required this.weeks,
    required this.amount,
    required this.status,
    required this.createdAt,
    this.reviewNote,
    this.reviewedAt,
    this.paidAt,
    this.startsAt,
    this.endsAt,
  });

  final String id;
  final int weeks;
  final double amount;
  final PaidRequestStatus status;
  final DateTime createdAt;
  final String? reviewNote;
  final DateTime? reviewedAt;
  final DateTime? paidAt;
  final DateTime? startsAt;
  final DateTime? endsAt;

  PaymentPurpose get purpose;

  /// What the request is for, for headings.
  String get title;

  /// Running now.
  bool isLiveAt(DateTime now) =>
      status == PaidRequestStatus.active &&
      endsAt != null &&
      now.isBefore(endsAt!);

  /// Paid and finished.
  bool hasEndedAt(DateTime now) =>
      status == PaidRequestStatus.active &&
      endsAt != null &&
      !now.isBefore(endsAt!);

  String statusLabel(DateTime now) => hasEndedAt(now) ? 'Ended' : status.label;

  bool get canPay => status == PaidRequestStatus.approved;
  bool get canCancel => status.isOpen;

  /// Share of the paid window used so far (0–1), for progress bars.
  double progressAt(DateTime now) {
    final s = startsAt, e = endsAt;
    if (s == null || e == null || !e.isAfter(s)) return 0;
    final f = now.difference(s).inSeconds / e.difference(s).inSeconds;
    return f.clamp(0.0, 1.0);
  }
}

/// An agent's request to feature or promote one of their live listings.
class ListingPromotion extends PaidRequest {
  const ListingPromotion({
    required super.id,
    required this.propertyId,
    required this.agentId,
    required this.kind,
    required super.weeks,
    required super.amount,
    required super.status,
    required super.createdAt,
    this.propertyTitle = '',
    this.propertyImageUrl,
    this.agentName = '',
    super.reviewNote,
    super.reviewedAt,
    super.paidAt,
    super.startsAt,
    super.endsAt,
  });

  final String propertyId;
  final String agentId;
  final PromotionKind kind;
  final String propertyTitle;
  final String? propertyImageUrl;
  final String agentName;

  @override
  PaymentPurpose get purpose => PaymentPurpose.listingPromotion;

  @override
  String get title => propertyTitle.isEmpty ? 'Listing' : propertyTitle;

  factory ListingPromotion.fromJson(Map<String, dynamic> j) => ListingPromotion(
    id: j['id'] as String,
    propertyId: j['property_id'] as String,
    agentId: j['agent_id'] as String,
    kind: PromotionKind.fromDb(j['kind'] as String?),
    weeks: (j['weeks'] as num).toInt(),
    amount: (j['amount'] as num).toDouble(),
    status: PaidRequestStatus.fromDb(j['status'] as String?),
    createdAt: _date(j['created_at'])!,
    propertyTitle: j['property_title'] as String? ?? '',
    propertyImageUrl: j['property_image_url'] as String?,
    agentName: j['agent_name'] as String? ?? '',
    reviewNote: j['review_note'] as String?,
    reviewedAt: _date(j['reviewed_at']),
    paidAt: _date(j['paid_at']),
    startsAt: _date(j['starts_at']),
    endsAt: _date(j['ends_at']),
  );

  ListingPromotion copyWith({
    PaidRequestStatus? status,
    String? reviewNote,
    DateTime? reviewedAt,
    DateTime? paidAt,
    DateTime? startsAt,
    DateTime? endsAt,
  }) => ListingPromotion(
    id: id,
    propertyId: propertyId,
    agentId: agentId,
    kind: kind,
    weeks: weeks,
    amount: amount,
    status: status ?? this.status,
    createdAt: createdAt,
    propertyTitle: propertyTitle,
    propertyImageUrl: propertyImageUrl,
    agentName: agentName,
    reviewNote: reviewNote ?? this.reviewNote,
    reviewedAt: reviewedAt ?? this.reviewedAt,
    paidAt: paidAt ?? this.paidAt,
    startsAt: startsAt ?? this.startsAt,
    endsAt: endsAt ?? this.endsAt,
  );
}

/// What a user fills in to apply for an advert.
class AdApplicationInput {
  const AdApplicationInput({
    required this.title,
    required this.placement,
    required this.weeks,
    this.body = '',
    this.imageUrl,
    this.targetUrl,
  });

  final String title;
  final String body;
  final String? imageUrl;
  final String? targetUrl;
  final AdPlacement placement;
  final int weeks;
}

/// A user's application to run an advert.
class AdApplication extends PaidRequest {
  const AdApplication({
    required super.id,
    required this.applicantId,
    required this.adTitle,
    required this.placement,
    required super.weeks,
    required super.amount,
    required super.status,
    required super.createdAt,
    this.applicantName = '',
    this.body = '',
    this.imageUrl,
    this.targetUrl,
    this.advertisementId,
    this.viewCount = 0,
    super.reviewNote,
    super.reviewedAt,
    super.paidAt,
    super.startsAt,
    super.endsAt,
  });

  final String applicantId;
  final String applicantName;
  final String adTitle;
  final String body;
  final String? imageUrl;
  final String? targetUrl;
  final AdPlacement placement;
  final String? advertisementId;

  /// People who have seen the advert (one per person or device a day),
  /// from `advert_stats`.
  final int viewCount;

  @override
  PaymentPurpose get purpose => PaymentPurpose.advertisement;

  @override
  String get title => adTitle;

  factory AdApplication.fromJson(Map<String, dynamic> j) => AdApplication(
    id: j['id'] as String,
    applicantId: j['applicant_id'] as String,
    applicantName: j['applicant_name'] as String? ?? '',
    adTitle: j['title'] as String? ?? '',
    body: j['body'] as String? ?? '',
    imageUrl: j['image_url'] as String?,
    targetUrl: j['target_url'] as String?,
    placement: AdPlacement.values.firstWhere(
      (p) => p.dbValue == j['placement'],
      orElse: () => AdPlacement.homeBanner,
    ),
    weeks: (j['weeks'] as num).toInt(),
    amount: (j['amount'] as num).toDouble(),
    status: PaidRequestStatus.fromDb(j['status'] as String?),
    createdAt: _date(j['created_at'])!,
    advertisementId: j['advertisement_id'] as String?,
    viewCount: (j['view_count'] as num?)?.toInt() ?? 0,
    reviewNote: j['review_note'] as String?,
    reviewedAt: _date(j['reviewed_at']),
    paidAt: _date(j['paid_at']),
    startsAt: _date(j['starts_at']),
    endsAt: _date(j['ends_at']),
  );

  AdApplication copyWith({
    PaidRequestStatus? status,
    String? reviewNote,
    DateTime? reviewedAt,
    DateTime? paidAt,
    DateTime? startsAt,
    DateTime? endsAt,
    String? advertisementId,
    int? viewCount,
  }) => AdApplication(
    id: id,
    applicantId: applicantId,
    applicantName: applicantName,
    adTitle: adTitle,
    body: body,
    imageUrl: imageUrl,
    targetUrl: targetUrl,
    placement: placement,
    weeks: weeks,
    amount: amount,
    status: status ?? this.status,
    createdAt: createdAt,
    advertisementId: advertisementId ?? this.advertisementId,
    viewCount: viewCount ?? this.viewCount,
    reviewNote: reviewNote ?? this.reviewNote,
    reviewedAt: reviewedAt ?? this.reviewedAt,
    paidAt: paidAt ?? this.paidAt,
    startsAt: startsAt ?? this.startsAt,
    endsAt: endsAt ?? this.endsAt,
  );
}

/// Field rules for advert applications (mirrors the database checks).
abstract final class AdApplicationValidator {
  static String? title(String? v) {
    final t = v?.trim() ?? '';
    if (t.length < 3) return 'Give your advert a title (at least 3 characters)';
    if (t.length > 80) return 'Keep the title under 80 characters';
    return null;
  }

  static String? body(String? v) =>
      (v?.trim().length ?? 0) > 200 ? 'Keep it under 200 characters' : null;

  static String? link(String? v) {
    final t = v?.trim() ?? '';
    if (t.isEmpty) return null;
    final uri = Uri.tryParse(t);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      return 'Use a full https:// link';
    }
    return t.length > 500 ? 'That link is too long' : null;
  }
}
