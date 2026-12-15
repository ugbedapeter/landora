// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'property_image.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_PropertyImage _$PropertyImageFromJson(Map<String, dynamic> json) =>
    _PropertyImage(
      id: json['id'] as String,
      url: json['url'] as String,
      storagePath: json['storage_path'] as String?,
      position: (json['position'] as num?)?.toInt() ?? 0,
      isCover: json['is_cover'] as bool? ?? false,
    );

Map<String, dynamic> _$PropertyImageToJson(_PropertyImage instance) =>
    <String, dynamic>{
      'id': instance.id,
      'url': instance.url,
      'storage_path': instance.storagePath,
      'position': instance.position,
      'is_cover': instance.isCover,
    };
