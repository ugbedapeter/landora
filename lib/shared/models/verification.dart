import 'package:freezed_annotation/freezed_annotation.dart';

import '../enums/currency.dart';
import '../enums/verification_enums.dart';

part 'verification.freezed.dart';
part 'verification.g.dart';

/// An agent subscription plan (`subscription_plans` table).
///
/// Plans are configuration, not code: names, prices and descriptions come
/// from the backend. [description] stays null until Landora publishes the
/// plan's benefits — the app never invents them.
///
/// One payment of [monthlyPrice] covers [periodMonths] months: despite the
/// column's name it is the price of the whole period.
@freezed
abstract class SubscriptionPlan with _$SubscriptionPlan {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory SubscriptionPlan({
    required String id,
    required String name,
    required double monthlyPrice,
    @Default(1) int periodMonths,
    @Default(Currency.ngn) Currency currency,
    String? description,
    @Default(true) bool isActive,
    @Default(0) int sortOrder,
  }) = _SubscriptionPlan;

  factory SubscriptionPlan.fromJson(Map<String, dynamic> json) =>
      _$SubscriptionPlanFromJson(json);
}

/// An agent’s subscription (`subscriptions`). Becomes [SubscriptionStatus.active]
/// only once the backend has recorded a verified payment — never from a
/// client, and not from the admin console either.
@freezed
abstract class AgentSubscription with _$AgentSubscription {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory AgentSubscription({
    required String id,
    required String agentId,
    required String planId,
    @Default(SubscriptionStatus.none) SubscriptionStatus status,
    DateTime? currentPeriodStart,
    DateTime? currentPeriodEnd,
    DateTime? createdAt,
  }) = _AgentSubscription;

  factory AgentSubscription.fromJson(Map<String, dynamic> json) =>
      _$AgentSubscriptionFromJson(json);
}

/// An uploaded verification document. Stored in the private
/// `verification-documents` bucket; only the owner and admins can read it.
@freezed
abstract class VerificationDocument with _$VerificationDocument {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory VerificationDocument({
    required String id,
    required VerificationDocumentType type,
    required String fileName,
    required String storagePath,
    required DateTime uploadedAt,
  }) = _VerificationDocument;

  factory VerificationDocument.fromJson(Map<String, dynamic> json) =>
      _$VerificationDocumentFromJson(json);
}

@freezed
abstract class VerificationApplication with _$VerificationApplication {
  const VerificationApplication._();

  @JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
  const factory VerificationApplication({
    required String id,
    required String agentId,
    @Default(VerificationStatus.draft) VerificationStatus status,
    String? planId,
    @Default('') String legalName,
    String? businessName,
    String? cacNumber,
    IdDocumentKind? idKind,
    @Default('') String idNumber,
    @Default('') String phone,
    @Default('') String officeAddress,
    String? state,
    String? city,
    @Default(<VerificationDocument>[]) List<VerificationDocument> documents,
    DateTime? submittedAt,
    DateTime? reviewedAt,
    String? reviewNote,
  }) = _VerificationApplication;

  factory VerificationApplication.fromJson(Map<String, dynamic> json) =>
      _$VerificationApplicationFromJson(json);

  VerificationDocument? documentOf(VerificationDocumentType type) =>
      documents.where((d) => d.type == type).firstOrNull;

  bool get hasRequiredDocuments => VerificationDocumentType.values
      .where((t) => t.required)
      .every((t) => documentOf(t) != null);
}

/// How long one payment on a plan lasts, in words.
extension PlanPeriod on SubscriptionPlan {
  /// Months one payment covers (at least one).
  int get months => periodMonths < 1 ? 1 : periodMonths;

  /// "month" or "3 months" — reads after "/ " or "another".
  String get periodLabel => months == 1 ? 'month' : '$months months';

  /// "1 month" or "3 months".
  String get coversLabel => months == 1 ? '1 month' : '$months months';

  /// When a period that starts at [start] ends (mirrors
  /// `activate_subscription_payment`).
  DateTime periodEnd(DateTime start) => DateTime(
    start.year,
    start.month + months,
    start.day,
    start.hour,
    start.minute,
    start.second,
  );
}

/// How long an agent can pay ahead (mirrors the `payments` function).
const subscriptionMaxPaidAhead = Duration(days: 35);

/// A subscription's state as the agent should see it.
extension SubscriptionTerms on AgentSubscription {
  /// An active plan whose paid month has run out counts as expired, even
  /// before the hourly expiry job has caught up.
  SubscriptionStatus effectiveStatus(DateTime now) =>
      status == SubscriptionStatus.active &&
          currentPeriodEnd != null &&
          !currentPeriodEnd!.isAfter(now)
      ? SubscriptionStatus.expired
      : status;

  /// Whole days left in the paid period (active plans only).
  int? daysLeft(DateTime now) {
    if (effectiveStatus(now) != SubscriptionStatus.active) return null;
    final end = currentPeriodEnd;
    if (end == null) return null;
    return (end.difference(now).inHours / 24).ceil();
  }

  /// Active, with a week or less to go.
  bool endsSoon(DateTime now) {
    final left = daysLeft(now);
    return left != null && left <= 7;
  }

  /// The agent can pay now: to activate, to come back after expiry, or to
  /// add another period before the current one runs out.
  bool canPay(DateTime now) => switch (effectiveStatus(now)) {
    SubscriptionStatus.pendingPayment || SubscriptionStatus.expired => true,
    SubscriptionStatus.active =>
      currentPeriodEnd == null ||
          currentPeriodEnd!.difference(now) <= subscriptionMaxPaidAhead,
    _ => false,
  };

  /// Something the agent should act on.
  bool needsAttention(DateTime now) => switch (effectiveStatus(now)) {
    SubscriptionStatus.pendingPayment || SubscriptionStatus.expired => true,
    SubscriptionStatus.active => endsSoon(now),
    _ => false,
  };
}
