import 'package:freezed_annotation/freezed_annotation.dart';

part 'property_image.freezed.dart';
part 'property_image.g.dart';

/// A listing photo. Mirrors the `property_images` table; files live in the
/// `property-images` storage bucket at [storagePath].
@freezed
abstract class PropertyImage with _$PropertyImage {
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory PropertyImage({
    required String id,
    required String url,
    String? storagePath,
    @Default(0) int position,
    @Default(false) bool isCover,
  }) = _PropertyImage;

  factory PropertyImage.fromJson(Map<String, dynamic> json) =>
      _$PropertyImageFromJson(json);
}
