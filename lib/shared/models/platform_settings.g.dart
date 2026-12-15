// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'platform_settings.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_PlatformSettings _$PlatformSettingsFromJson(Map<String, dynamic> json) =>
    _PlatformSettings(
      supportEmail: json['support_email'] as String? ?? '',
      supportPhone: json['support_phone'] as String? ?? '',
      announcement: json['announcement'] as String? ?? '',
      inspectionsEnabled: json['inspections_enabled'] as bool? ?? true,
      featuredPricePerWeek:
          (json['featured_price_per_week'] as num?)?.toDouble() ?? 5000,
      promotedPricePerWeek:
          (json['promoted_price_per_week'] as num?)?.toDouble() ?? 10000,
      adPricePerWeek: (json['ad_price_per_week'] as num?)?.toDouble() ?? 15000,
      updatedAt: json['updated_at'] == null
          ? null
          : DateTime.parse(json['updated_at'] as String),
    );

Map<String, dynamic> _$PlatformSettingsToJson(_PlatformSettings instance) =>
    <String, dynamic>{
      'support_email': instance.supportEmail,
      'support_phone': instance.supportPhone,
      'announcement': instance.announcement,
      'inspections_enabled': instance.inspectionsEnabled,
      'featured_price_per_week': instance.featuredPricePerWeek,
      'promoted_price_per_week': instance.promotedPricePerWeek,
      'ad_price_per_week': instance.adPricePerWeek,
      'updated_at': instance.updatedAt?.toIso8601String(),
    };
