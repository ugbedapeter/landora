import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/errors/supabase_errors.dart';
import '../../../../shared/enums/currency.dart';
import '../../../../shared/enums/listing_status.dart';
import '../../../../shared/models/paged_result.dart';
import '../../../../shared/models/property.dart';
import '../../domain/entities/property_search_query.dart';
import '../../domain/repositories/property_repository.dart';

/// [PropertyRepository] backed by the `property_listings` view (the
/// `properties` table plus live `featured_now` / `promoted_now` flags).
///
/// Row-level security only exposes published listings to the public, so
/// the explicit status filter is a second line of defence.
class SupabasePropertyRepository implements PropertyRepository {
  SupabasePropertyRepository(this._client);

  final SupabaseClient _client;

  /// Listing columns plus embedded images.
  static const select = '*, images:property_images(*)';

  PostgrestFilterBuilder<PostgrestList> _published() => _client
      .from('property_listings')
      .select(select)
      .eq('status', ListingStatus.published.dbValue);

  static List<Property> _map(List<Map<String, dynamic>> rows) =>
      rows.map(Property.fromJson).toList();

  @override
  Future<List<Property>> featured({int limit = 8}) => guardSupabase(
    () async => _map(
      await _published()
          .eq('featured_now', true)
          .order('agent_verified', ascending: false)
          .order('published_at', ascending: false)
          .limit(limit),
    ),
  );

  @override
  Future<List<Property>> recent({int limit = 8}) => guardSupabase(
    () async => _map(
      await _published().order('published_at', ascending: false).limit(limit),
    ),
  );

  @override
  Future<PagedResult<Property>> search(
    PropertySearchQuery query, {
    int page = 0,
    int pageSize = 12,
  }) => guardSupabase(() async {
    var q = _published();
    if (query.transactionType case final t?) {
      q = q.eq('transaction_type', t.name);
    }
    if (query.category case final c?) q = q.eq('category', c.name);
    if (query.state case final s?) q = q.ilike('state', s);
    if (query.city case final c?) q = q.ilike('city', c);
    if (query.lga case final l?) q = q.ilike('lga', l);
    if (query.minPrice case final v?) q = q.gte('price', v);
    if (query.maxPrice case final v?) q = q.lte('price', v);
    if (query.minBedrooms case final v?) q = q.gte('bedrooms', v);
    if (query.minBathrooms case final v?) q = q.gte('bathrooms', v);
    if (query.verifiedOnly) q = q.eq('agent_verified', true);
    if (query.negotiableOnly) q = q.eq('negotiable', true);
    final keyword = _sanitiseKeyword(query.keyword);
    if (keyword.isNotEmpty) {
      final pattern = '%$keyword%';
      q = q.or(
        [
          'title.ilike.$pattern',
          'city.ilike.$pattern',
          'state.ilike.$pattern',
          'lga.ilike.$pattern',
          'address.ilike.$pattern',
        ].join(','),
      );
    }
    // Live promotions rank first, whatever the chosen sort. Verified
    // agents come next in the recommended order and break ties otherwise.
    final promotedFirst = q.order('promoted_now', ascending: false);
    final ordered = switch (query.sort) {
      PropertySort.recommended =>
        promotedFirst
            .order('agent_verified', ascending: false)
            .order('published_at', ascending: false),
      PropertySort.newest =>
        promotedFirst
            .order('published_at', ascending: false)
            .order('agent_verified', ascending: false),
      PropertySort.priceLowHigh =>
        promotedFirst
            .order('price', ascending: true)
            .order('agent_verified', ascending: false),
      PropertySort.priceHighLow =>
        promotedFirst
            .order('price', ascending: false)
            .order('agent_verified', ascending: false),
    };
    final from = page * pageSize;
    final res = await ordered
        .range(from, from + pageSize - 1)
        .count(CountOption.exact);
    return PagedResult(
      items: _map(res.data),
      page: page,
      pageSize: pageSize,
      total: res.count,
    );
  });

  /// PostgREST `or` filters use `,` `(` `)` as syntax; strip them (and
  /// wildcards) from user input.
  static String _sanitiseKeyword(String raw) => raw
      .trim()
      .replaceAll(RegExp(r'[,()%*\\]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ');

  @override
  Future<Property> byId(String id) => guardSupabase(() async {
    final row = await _published().eq('id', id).maybeSingle();
    if (row == null) {
      throw const NotFoundFailure('This listing is no longer available.');
    }
    return Property.fromJson(row);
  });

  @override
  Future<List<Property>> similar(Property property, {int limit = 4}) =>
      guardSupabase(() async {
        final sameState = _map(
          await _published()
              .eq('category', property.category.name)
              .eq('state', property.state)
              .neq('id', property.id)
              .order('agent_verified', ascending: false)
              .order('published_at', ascending: false)
              .limit(limit),
        );
        if (sameState.length >= limit) return sameState;
        final others = _map(
          await _published()
              .eq('category', property.category.name)
              .neq('state', property.state)
              .order('agent_verified', ascending: false)
              .order('published_at', ascending: false)
              .limit(limit - sameState.length),
        );
        return [...sameState, ...others];
      });

  @override
  Future<List<Property>> byAgent(String agentId) => guardSupabase(
    () async => _map(
      await _published()
          .eq('agent_id', agentId)
          .order('published_at', ascending: false),
    ),
  );

  @override
  Future<List<Property>> byIds(Iterable<String> ids) => guardSupabase(() async {
    final list = ids.toList();
    if (list.isEmpty) return const <Property>[];
    return _map(await _published().inFilter('id', list));
  });
}
