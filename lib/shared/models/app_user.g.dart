// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_user.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_AppUser _$AppUserFromJson(Map<String, dynamic> json) => _AppUser(
  id: json['id'] as String,
  email: json['email'] as String,
  fullName: json['fullName'] as String,
  role:
      $enumDecodeNullable(_$UserRoleEnumMap, json['role']) ?? UserRole.customer,
  emailVerified: json['emailVerified'] as bool? ?? false,
  phone: json['phone'] as String?,
  avatarUrl: json['avatarUrl'] as String?,
  state: json['state'] as String?,
  city: json['city'] as String?,
);

Map<String, dynamic> _$AppUserToJson(_AppUser instance) => <String, dynamic>{
  'id': instance.id,
  'email': instance.email,
  'fullName': instance.fullName,
  'role': _$UserRoleEnumMap[instance.role]!,
  'emailVerified': instance.emailVerified,
  'phone': instance.phone,
  'avatarUrl': instance.avatarUrl,
  'state': instance.state,
  'city': instance.city,
};

const _$UserRoleEnumMap = {
  UserRole.customer: 'customer',
  UserRole.agent: 'agent',
  UserRole.admin: 'admin',
};
