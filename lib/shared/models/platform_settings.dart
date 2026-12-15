import 'package:freezed_annotation/freezed_annotation.dart';

part 'platform_settings.freezed.dart';
part 'platform_settings.g.dart';

/// Marketplace-wide configuration (`platform_settings`, a single row).
/// Readable by everyone, editable by administrators only.
@freezed
abstract class PlatformSettings with _$PlatformSettings {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory PlatformSettings({
    @Default('') String supportEmail,
    @Default('') String supportPhone,

    /// Optional notice shown at the top of the home page.
    @Default('') String announcement,

    /// When false, new inspection requests are refused.
    @Default(true) bool inspectionsEnabled,

    /// Weekly prices (₦) for paid placements, charged after review.
    @Default(5000) double featuredPricePerWeek,
    @Default(10000) double promotedPricePerWeek,
    @Default(15000) double adPricePerWeek,
    DateTime? updatedAt,
  }) = _PlatformSettings;

  factory PlatformSettings.fromJson(Map<String, dynamic> json) =>
      _$PlatformSettingsFromJson(json);
}
