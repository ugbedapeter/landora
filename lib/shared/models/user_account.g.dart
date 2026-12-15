// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_account.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_UserAccount _$UserAccountFromJson(Map<String, dynamic> json) => _UserAccount(
  id: json['id'] as String,
  fullName: json['full_name'] as String,
  createdAt: DateTime.parse(json['created_at'] as String),
  email: json['email'] as String? ?? '',
  role:
      $enumDecodeNullable(_$UserRoleEnumMap, json['role']) ?? UserRole.customer,
  phone: json['phone'] as String?,
  suspendedAt: json['suspended_at'] == null
      ? null
      : DateTime.parse(json['suspended_at'] as String),
);

Map<String, dynamic> _$UserAccountToJson(_UserAccount instance) =>
    <String, dynamic>{
      'id': instance.id,
      'full_name': instance.fullName,
      'created_at': instance.createdAt.toIso8601String(),
      'email': instance.email,
      'role': _$UserRoleEnumMap[instance.role]!,
      'phone': instance.phone,
      'suspended_at': instance.suspendedAt?.toIso8601String(),
    };

const _$UserRoleEnumMap = {
  UserRole.customer: 'customer',
  UserRole.agent: 'agent',
  UserRole.admin: 'admin',
};
