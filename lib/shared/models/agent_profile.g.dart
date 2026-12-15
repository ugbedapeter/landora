// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'agent_profile.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_AgentProfile _$AgentProfileFromJson(Map<String, dynamic> json) =>
    _AgentProfile(
      id: json['id'] as String,
      fullName: json['full_name'] as String,
      agencyName: json['agency_name'] as String?,
      bio: json['bio'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      phone: json['phone'] as String?,
      whatsapp: json['whatsapp'] as String?,
      email: json['email'] as String?,
      city: json['city'] as String?,
      state: json['state'] as String?,
      isVerified: json['is_verified'] as bool? ?? false,
      verifiedAt: json['verified_at'] == null
          ? null
          : DateTime.parse(json['verified_at'] as String),
      createdAt: json['created_at'] == null
          ? null
          : DateTime.parse(json['created_at'] as String),
    );

Map<String, dynamic> _$AgentProfileToJson(_AgentProfile instance) =>
    <String, dynamic>{
      'id': instance.id,
      'full_name': instance.fullName,
      'agency_name': instance.agencyName,
      'bio': instance.bio,
      'avatar_url': instance.avatarUrl,
      'phone': instance.phone,
      'whatsapp': instance.whatsapp,
      'email': instance.email,
      'city': instance.city,
      'state': instance.state,
      'is_verified': instance.isVerified,
      'verified_at': instance.verifiedAt?.toIso8601String(),
      'created_at': instance.createdAt?.toIso8601String(),
    };
