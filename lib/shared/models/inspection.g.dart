// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'inspection.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_InspectionRequest _$InspectionRequestFromJson(Map<String, dynamic> json) =>
    _InspectionRequest(
      id: json['id'] as String,
      propertyId: json['property_id'] as String,
      agentId: json['agent_id'] as String,
      customerId: json['customer_id'] as String,
      customerName: json['customer_name'] as String,
      scheduledFor: DateTime.parse(json['scheduled_for'] as String),
      createdAt: DateTime.parse(json['created_at'] as String),
      status:
          $enumDecodeNullable(_$InspectionStatusEnumMap, json['status']) ??
          InspectionStatus.pending,
      customerPhone: json['customer_phone'] as String?,
      note: json['note'] as String?,
      propertyTitle: json['property_title'] as String?,
      proposedFor: json['proposed_for'] == null
          ? null
          : DateTime.parse(json['proposed_for'] as String),
      responseNote: json['response_note'] as String?,
      updatedAt: json['updated_at'] == null
          ? null
          : DateTime.parse(json['updated_at'] as String),
    );

Map<String, dynamic> _$InspectionRequestToJson(_InspectionRequest instance) =>
    <String, dynamic>{
      'id': instance.id,
      'property_id': instance.propertyId,
      'agent_id': instance.agentId,
      'customer_id': instance.customerId,
      'customer_name': instance.customerName,
      'scheduled_for': instance.scheduledFor.toIso8601String(),
      'created_at': instance.createdAt.toIso8601String(),
      'status': _$InspectionStatusEnumMap[instance.status]!,
      'customer_phone': instance.customerPhone,
      'note': instance.note,
      'property_title': instance.propertyTitle,
      'proposed_for': instance.proposedFor?.toIso8601String(),
      'response_note': instance.responseNote,
      'updated_at': instance.updatedAt?.toIso8601String(),
    };

const _$InspectionStatusEnumMap = {
  InspectionStatus.pending: 'pending',
  InspectionStatus.accepted: 'accepted',
  InspectionStatus.declined: 'declined',
  InspectionStatus.rescheduled: 'rescheduled',
  InspectionStatus.completed: 'completed',
  InspectionStatus.cancelled: 'cancelled',
};
