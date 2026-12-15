import 'package:freezed_annotation/freezed_annotation.dart';

import '../enums/ad_placement.dart';

part 'advertisement.freezed.dart';
part 'advertisement.g.dart';

/// A platform advertisement managed by administrators
/// (`advertisements` table). Shown only while active and in its campaign
/// window.
@freezed
abstract class Advertisement with _$Advertisement {
  const Advertisement._();

  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory Advertisement({
    required String id,
    required String title,
    required AdPlacement placement,
    required DateTime startsAt,
    required DateTime endsAt,
    @Default('') String body,
    String? imageUrl,
    String? targetUrl,
    @Default(false) bool isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _Advertisement;

  factory Advertisement.fromJson(Map<String, dynamic> json) =>
      _$AdvertisementFromJson(json);

  bool isLiveAt(DateTime now) =>
      isActive && !now.isBefore(startsAt) && now.isBefore(endsAt);

  String statusLabel(DateTime now) {
    if (!isActive) return 'Inactive';
    if (now.isBefore(startsAt)) return 'Scheduled';
    if (!now.isBefore(endsAt)) return 'Ended';
    return 'Live';
  }
}
