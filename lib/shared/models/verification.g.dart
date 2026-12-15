// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'verification.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SubscriptionPlan _$SubscriptionPlanFromJson(Map<String, dynamic> json) =>
    _SubscriptionPlan(
      id: json['id'] as String,
      name: json['name'] as String,
      monthlyPrice: (json['monthly_price'] as num).toDouble(),
      periodMonths: (json['period_months'] as num?)?.toInt() ?? 1,
      currency:
          $enumDecodeNullable(_$CurrencyEnumMap, json['currency']) ??
          Currency.ngn,
      description: json['description'] as String?,
      isActive: json['is_active'] as bool? ?? true,
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> _$SubscriptionPlanToJson(_SubscriptionPlan instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'monthly_price': instance.monthlyPrice,
      'period_months': instance.periodMonths,
      'currency': _$CurrencyEnumMap[instance.currency]!,
      'description': instance.description,
      'is_active': instance.isActive,
      'sort_order': instance.sortOrder,
    };

const _$CurrencyEnumMap = {Currency.ngn: 'NGN', Currency.usd: 'USD'};

_AgentSubscription _$AgentSubscriptionFromJson(Map<String, dynamic> json) =>
    _AgentSubscription(
      id: json['id'] as String,
      agentId: json['agent_id'] as String,
      planId: json['plan_id'] as String,
      status:
          $enumDecodeNullable(_$SubscriptionStatusEnumMap, json['status']) ??
          SubscriptionStatus.none,
      currentPeriodStart: json['current_period_start'] == null
          ? null
          : DateTime.parse(json['current_period_start'] as String),
      currentPeriodEnd: json['current_period_end'] == null
          ? null
          : DateTime.parse(json['current_period_end'] as String),
      createdAt: json['created_at'] == null
          ? null
          : DateTime.parse(json['created_at'] as String),
    );

Map<String, dynamic> _$AgentSubscriptionToJson(_AgentSubscription instance) =>
    <String, dynamic>{
      'id': instance.id,
      'agent_id': instance.agentId,
      'plan_id': instance.planId,
      'status': _$SubscriptionStatusEnumMap[instance.status]!,
      'current_period_start': instance.currentPeriodStart?.toIso8601String(),
      'current_period_end': instance.currentPeriodEnd?.toIso8601String(),
      'created_at': instance.createdAt?.toIso8601String(),
    };

const _$SubscriptionStatusEnumMap = {
  SubscriptionStatus.none: 'none',
  SubscriptionStatus.pendingPayment: 'pending_payment',
  SubscriptionStatus.active: 'active',
  SubscriptionStatus.expired: 'expired',
  SubscriptionStatus.cancelled: 'cancelled',
};

_VerificationDocument _$VerificationDocumentFromJson(
  Map<String, dynamic> json,
) => _VerificationDocument(
  id: json['id'] as String,
  type: $enumDecode(_$VerificationDocumentTypeEnumMap, json['type']),
  fileName: json['file_name'] as String,
  storagePath: json['storage_path'] as String,
  uploadedAt: DateTime.parse(json['uploaded_at'] as String),
);

Map<String, dynamic> _$VerificationDocumentToJson(
  _VerificationDocument instance,
) => <String, dynamic>{
  'id': instance.id,
  'type': _$VerificationDocumentTypeEnumMap[instance.type]!,
  'file_name': instance.fileName,
  'storage_path': instance.storagePath,
  'uploaded_at': instance.uploadedAt.toIso8601String(),
};

const _$VerificationDocumentTypeEnumMap = {
  VerificationDocumentType.passportPhoto: 'passport_photo',
  VerificationDocumentType.governmentId: 'government_id',
  VerificationDocumentType.proofOfAddress: 'proof_of_address',
  VerificationDocumentType.cacCertificate: 'cac_certificate',
  VerificationDocumentType.professionalMembership: 'professional_membership',
};

_VerificationApplication _$VerificationApplicationFromJson(
  Map<String, dynamic> json,
) => _VerificationApplication(
  id: json['id'] as String,
  agentId: json['agent_id'] as String,
  status:
      $enumDecodeNullable(_$VerificationStatusEnumMap, json['status']) ??
      VerificationStatus.draft,
  planId: json['plan_id'] as String?,
  legalName: json['legal_name'] as String? ?? '',
  businessName: json['business_name'] as String?,
  cacNumber: json['cac_number'] as String?,
  idKind: $enumDecodeNullable(_$IdDocumentKindEnumMap, json['id_kind']),
  idNumber: json['id_number'] as String? ?? '',
  phone: json['phone'] as String? ?? '',
  officeAddress: json['office_address'] as String? ?? '',
  state: json['state'] as String?,
  city: json['city'] as String?,
  documents:
      (json['documents'] as List<dynamic>?)
          ?.map((e) => VerificationDocument.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <VerificationDocument>[],
  submittedAt: json['submitted_at'] == null
      ? null
      : DateTime.parse(json['submitted_at'] as String),
  reviewedAt: json['reviewed_at'] == null
      ? null
      : DateTime.parse(json['reviewed_at'] as String),
  reviewNote: json['review_note'] as String?,
);

Map<String, dynamic> _$VerificationApplicationToJson(
  _VerificationApplication instance,
) => <String, dynamic>{
  'id': instance.id,
  'agent_id': instance.agentId,
  'status': _$VerificationStatusEnumMap[instance.status]!,
  'plan_id': instance.planId,
  'legal_name': instance.legalName,
  'business_name': instance.businessName,
  'cac_number': instance.cacNumber,
  'id_kind': _$IdDocumentKindEnumMap[instance.idKind],
  'id_number': instance.idNumber,
  'phone': instance.phone,
  'office_address': instance.officeAddress,
  'state': instance.state,
  'city': instance.city,
  'documents': instance.documents.map((e) => e.toJson()).toList(),
  'submitted_at': instance.submittedAt?.toIso8601String(),
  'reviewed_at': instance.reviewedAt?.toIso8601String(),
  'review_note': instance.reviewNote,
};

const _$VerificationStatusEnumMap = {
  VerificationStatus.notStarted: 'not_started',
  VerificationStatus.draft: 'draft',
  VerificationStatus.submitted: 'submitted',
  VerificationStatus.underReview: 'under_review',
  VerificationStatus.approved: 'approved',
  VerificationStatus.rejected: 'rejected',
};

const _$IdDocumentKindEnumMap = {
  IdDocumentKind.nin: 'nin',
  IdDocumentKind.passport: 'passport',
  IdDocumentKind.driversLicence: 'drivers_licence',
  IdDocumentKind.votersCard: 'voters_card',
};
