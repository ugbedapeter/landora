import 'package:freezed_annotation/freezed_annotation.dart';

import '../enums/currency.dart';
import '../enums/listing_status.dart';
import '../enums/property_category.dart';
import '../enums/transaction_type.dart';
import 'property_image.dart';

part 'property.freezed.dart';
part 'property.g.dart';

/// Reads `agent_verified` from a flat column, or from an embedded
/// `agent_profiles(is_verified)` join as returned by PostgREST.
Object? _readAgentVerified(Map<dynamic, dynamic> json, String key) {
  if (json.containsKey(key)) return json[key];
  final agent = json['agent'];
  if (agent is Map) return agent['is_verified'];
  return null;
}

/// Reads images from `images` or the PostgREST embed `property_images`.
Object? _readImages(Map<dynamic, dynamic> json, String key) =>
    json[key] ?? json['property_images'];

/// Reads `view_count` from a flat column, or from an embedded
/// `listing_stats(view_count)` row. Only the listing's agent (and admins)
/// can read it; for everyone else the embed is null.
Object? _readViewCount(Map<dynamic, dynamic> json, String key) {
  if (json.containsKey(key)) return json[key];
  final stats = json['listing_stats'];
  if (stats is Map) return stats['view_count'];
  if (stats is List && stats.isNotEmpty && stats.first is Map) {
    return (stats.first as Map)['view_count'];
  }
  return null;
}

/// A property listing. Mirrors the `properties` table (see
/// `supabase/migrations`), with images and the agent's verification flag
/// embedded for display.
@freezed
abstract class Property with _$Property {
  const Property._();

  @JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
  const factory Property({
    required String id,
    required String agentId,
    required String title,
    required PropertyCategory category,
    required TransactionType transactionType,
    required double price,
    required String state,
    required String city,
    required DateTime createdAt,
    @Default('') String description,
    @Default(ListingStatus.draft) ListingStatus status,
    @Default(Currency.ngn) Currency currency,
    @Default(false) bool negotiable,
    String? lga,
    @Default('') String address,
    int? bedrooms,
    int? bathrooms,
    int? toilets,
    int? parkingSpaces,
    double? sizeSqm,
    double? landSizeSqm,
    @Default(<String>[]) List<String> amenities,
    @JsonKey(readValue: _readImages)
    @Default(<PropertyImage>[])
    List<PropertyImage> images,
    @JsonKey(readValue: _readAgentVerified, includeToJson: false)
    @Default(false)
    bool agentVerified,
    @Default(false) bool isFeatured,

    /// End of a paid Featured window (null: featured by an admin, no end).
    DateTime? featuredUntil,

    /// End of a paid Promoted window: ranked first in Explore until then.
    DateTime? promotedUntil,
    DateTime? updatedAt,
    DateTime? publishedAt,
    String? rejectionReason,

    /// People who have opened the listing (one per person or device a
    /// day). Filled in only for the agent's own listings.
    @JsonKey(readValue: _readViewCount, includeToJson: false)
    @Default(0)
    int viewCount,
  }) = _Property;

  factory Property.fromJson(Map<String, dynamic> json) =>
      _$PropertyFromJson(json);

  /// Images in display order with the cover first.
  List<PropertyImage> get orderedImages {
    final sorted = [...images]
      ..sort((a, b) => a.position.compareTo(b.position));
    final coverIndex = sorted.indexWhere((i) => i.isCover);
    if (coverIndex > 0) sorted.insert(0, sorted.removeAt(coverIndex));
    return sorted;
  }

  List<String> get imageUrls => [for (final i in orderedImages) i.url];
  String get coverImage => imageUrls.isNotEmpty ? imageUrls.first : '';

  String get locationLabel => city.isEmpty ? state : '$city, $state';

  String get fullAddress => [
    address,
    city,
    if (lga != null && lga!.isNotEmpty) '$lga LGA',
    state,
  ].where((s) => s.isNotEmpty).join(', ');

  bool get isPubliclyVisible => status == ListingStatus.published;

  /// Shown in Featured right now (admin-featured, or a paid window open).
  bool isFeaturedAt(DateTime now) =>
      isFeatured && (featuredUntil == null || featuredUntil!.isAfter(now));

  /// Ranked first in Explore right now.
  bool isPromotedAt(DateTime now) =>
      promotedUntil != null && promotedUntil!.isAfter(now);

  bool get isFeaturedNow => isFeaturedAt(DateTime.now());
  bool get isPromotedNow => isPromotedAt(DateTime.now());

  /// When the listing went live, falling back to creation time.
  DateTime get listedAt => publishedAt ?? createdAt;
}
