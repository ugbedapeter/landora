import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../shared/enums/currency.dart';
import '../../../../shared/enums/property_category.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../shared/models/property.dart';
import '../../../locations/domain/detected_location.dart';

part 'property_search_query.freezed.dart';

/// Marketplace search filters. Value-equal so it can key a Riverpod family,
/// and round-trips through URL query parameters so searches are shareable.
@freezed
abstract class PropertySearchQuery with _$PropertySearchQuery {
  const PropertySearchQuery._();

  const factory PropertySearchQuery({
    @Default('') String keyword,
    TransactionType? transactionType,
    PropertyCategory? category,
    String? state,
    String? city,

    /// Local government area within [state].
    String? lga,
    double? minPrice,
    double? maxPrice,
    int? minBedrooms,
    int? minBathrooms,
    @Default(false) bool verifiedOnly,
    @Default(false) bool negotiableOnly,
    @Default(PropertySort.recommended) PropertySort sort,
  }) = _PropertySearchQuery;

  /// Number of active filters, excluding keyword and sort (for badges).
  int get activeFilterCount => [
    transactionType != null,
    category != null,
    state != null || city != null || lga != null,
    minPrice != null || maxPrice != null,
    minBedrooms != null,
    minBathrooms != null,
    verifiedOnly,
    negotiableOnly,
  ].where((active) => active).length;

  bool get isEmpty => keyword.trim().isEmpty && activeFilterCount == 0;

  /// Clears every filter but keeps the keyword and sort order.
  PropertySearchQuery clearFilters() =>
      PropertySearchQuery(keyword: keyword, sort: sort);

  /// Narrows the search to where the device is ("Near me").
  ///
  /// Every published listing has an LGA, so the LGA is used when it was
  /// recognised. Failing that, a known city or area; failing that, the
  /// whole state. A free-text locality is never used, since it may match
  /// no listing at all.
  PropertySearchQuery near(DetectedLocation place) => copyWith(
    state: place.state,
    lga: place.lga,
    city: place.lga == null && place.cityIsKnown ? place.city : null,
  );

  /// Whether [p] satisfies this query. Used by the in-memory backend and
  /// mirrors the Supabase query in `SupabasePropertyRepository`.
  bool matches(Property p) {
    if (transactionType != null && p.transactionType != transactionType) {
      return false;
    }
    if (category != null && p.category != category) return false;
    if (state != null && p.state.toLowerCase() != state!.toLowerCase()) {
      return false;
    }
    if (city != null && p.city.toLowerCase() != city!.toLowerCase()) {
      return false;
    }
    if (lga != null && (p.lga ?? '').toLowerCase() != lga!.toLowerCase()) {
      return false;
    }
    if (minPrice != null && p.price < minPrice!) return false;
    if (maxPrice != null && p.price > maxPrice!) return false;
    if (minBedrooms != null && (p.bedrooms ?? 0) < minBedrooms!) return false;
    if (minBathrooms != null && (p.bathrooms ?? 0) < minBathrooms!) {
      return false;
    }
    if (verifiedOnly && !p.agentVerified) return false;
    if (negotiableOnly && !p.negotiable) return false;
    final k = keyword.trim().toLowerCase();
    if (k.isEmpty) return true;
    return [
      p.title,
      p.city,
      p.state,
      p.lga ?? '',
      p.address,
      p.category.label,
    ].join(' ').toLowerCase().contains(k);
  }

  /// Comparator implementing [sort] (after promoted listings, which the
  /// repositories always put first).
  ///
  /// Verified agents rank above unverified ones in the recommended order,
  /// and break ties in the others.
  int compare(Property a, Property b) {
    final verified = (b.agentVerified ? 1 : 0).compareTo(
      a.agentVerified ? 1 : 0,
    );
    final newest = b.listedAt.compareTo(a.listedAt);
    int then(int first) => first != 0 ? first : verified;
    return switch (sort) {
      PropertySort.recommended => verified != 0 ? verified : newest,
      PropertySort.newest => then(newest),
      PropertySort.priceLowHigh => then(a.price.compareTo(b.price)),
      PropertySort.priceHighLow => then(b.price.compareTo(a.price)),
    };
  }

  Map<String, String> toQueryParameters() => {
    if (keyword.trim().isNotEmpty) 'q': keyword.trim(),
    if (transactionType != null) 'for': transactionType!.name,
    if (category != null) 'type': category!.name,
    'state': ?state,
    'city': ?city,
    'lga': ?lga,
    if (minPrice != null) 'min': minPrice!.round().toString(),
    if (maxPrice != null) 'max': maxPrice!.round().toString(),
    if (minBedrooms != null) 'beds': '$minBedrooms',
    if (minBathrooms != null) 'baths': '$minBathrooms',
    if (verifiedOnly) 'verified': '1',
    if (negotiableOnly) 'negotiable': '1',
    if (sort != PropertySort.recommended) 'sort': sort.name,
  };

  static PropertySearchQuery fromQueryParameters(Map<String, String> params) {
    T? byName<T extends Enum>(List<T> values, String? name) =>
        values.where((v) => v.name == name).firstOrNull;
    double? price(String key) {
      final v = double.tryParse(params[key] ?? '');
      return v == null || v < 0 ? null : v;
    }

    int? count(String key) {
      final v = int.tryParse(params[key] ?? '');
      return v == null || v < 1 ? null : v;
    }

    String? text(String key) {
      final v = params[key]?.trim();
      return v == null || v.isEmpty ? null : v;
    }

    return PropertySearchQuery(
      keyword: params['q']?.trim() ?? '',
      transactionType: byName(TransactionType.values, params['for']),
      category: byName(PropertyCategory.values, params['type']),
      state: text('state'),
      city: text('city'),
      lga: text('lga'),
      minPrice: price('min'),
      maxPrice: price('max'),
      minBedrooms: count('beds'),
      minBathrooms: count('baths'),
      verifiedOnly: params['verified'] == '1',
      negotiableOnly: params['negotiable'] == '1',
      sort:
          byName(PropertySort.values, params['sort']) ??
          PropertySort.recommended,
    );
  }
}
