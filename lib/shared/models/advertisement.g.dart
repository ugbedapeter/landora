// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'advertisement.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Advertisement _$AdvertisementFromJson(Map<String, dynamic> json) =>
    _Advertisement(
      id: json['id'] as String,
      title: json['title'] as String,
      placement: $enumDecode(_$AdPlacementEnumMap, json['placement']),
      startsAt: DateTime.parse(json['starts_at'] as String),
      endsAt: DateTime.parse(json['ends_at'] as String),
      body: json['body'] as String? ?? '',
      imageUrl: json['image_url'] as String?,
      targetUrl: json['target_url'] as String?,
      isActive: json['is_active'] as bool? ?? false,
      createdAt: json['created_at'] == null
          ? null
          : DateTime.parse(json['created_at'] as String),
      updatedAt: json['updated_at'] == null
          ? null
          : DateTime.parse(json['updated_at'] as String),
    );

Map<String, dynamic> _$AdvertisementToJson(_Advertisement instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'placement': _$AdPlacementEnumMap[instance.placement]!,
      'starts_at': instance.startsAt.toIso8601String(),
      'ends_at': instance.endsAt.toIso8601String(),
      'body': instance.body,
      'image_url': instance.imageUrl,
      'target_url': instance.targetUrl,
      'is_active': instance.isActive,
      'created_at': instance.createdAt?.toIso8601String(),
      'updated_at': instance.updatedAt?.toIso8601String(),
    };

const _$AdPlacementEnumMap = {
  AdPlacement.homeBanner: 'home_banner',
  AdPlacement.exploreTop: 'explore_top',
};
