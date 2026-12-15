import '../../../../core/errors/failure.dart';
import '../../../../shared/data/demo/demo_store.dart';
import '../../../../shared/models/paged_result.dart';
import '../../../../shared/models/property.dart';
import '../../domain/entities/property_search_query.dart';
import '../../domain/repositories/property_repository.dart';

/// [PropertyRepository] over the in-memory [DemoStore].
class DemoPropertyRepository implements PropertyRepository {
  DemoPropertyRepository(this._store);

  final DemoStore _store;

  List<Property> _newest(Iterable<Property> items) =>
      items.toList()..sort((a, b) => b.listedAt.compareTo(a.listedAt));

  /// Stable: keeps the existing order within verified and unverified.
  List<Property> _verifiedFirst(List<Property> items) => [
    ...items.where((p) => p.agentVerified),
    ...items.where((p) => !p.agentVerified),
  ];

  @override
  Future<List<Property>> featured({int limit = 8}) async {
    await _store.delay();
    final now = DateTime.now();
    return _verifiedFirst(
      _newest(_store.publishedProperties.where((p) => p.isFeaturedAt(now))),
    ).take(limit).toList();
  }

  @override
  Future<List<Property>> recent({int limit = 8}) async {
    await _store.delay();
    return _newest(_store.publishedProperties).take(limit).toList();
  }

  @override
  Future<PagedResult<Property>> search(
    PropertySearchQuery query, {
    int page = 0,
    int pageSize = 12,
  }) async {
    await _store.delay();
    final now = DateTime.now();
    // Live promotions first, then the chosen order, which ranks verified
    // agents (as the database does).
    final matches = _store.publishedProperties.where(query.matches).toList()
      ..sort((a, b) {
        final promoted = (b.isPromotedAt(now) ? 1 : 0).compareTo(
          a.isPromotedAt(now) ? 1 : 0,
        );
        return promoted != 0 ? promoted : query.compare(a, b);
      });
    return PagedResult(
      items: matches.skip(page * pageSize).take(pageSize).toList(),
      page: page,
      pageSize: pageSize,
      total: matches.length,
    );
  }

  @override
  Future<Property> byId(String id) async {
    await _store.delay();
    final p = _store.publishedProperties.where((p) => p.id == id).firstOrNull;
    if (p == null) {
      throw const NotFoundFailure('This listing is no longer available.');
    }
    return p;
  }

  @override
  Future<List<Property>> similar(Property property, {int limit = 4}) async {
    await _store.delay();
    int score(Property p) =>
        (p.city == property.city
            ? 0
            : p.state == property.state
            ? 1
            : 2) +
        (p.transactionType == property.transactionType ? 0 : 1);
    final candidates =
        _store.publishedProperties
            .where(
              (p) => p.id != property.id && p.category == property.category,
            )
            .toList()
          ..sort((a, b) {
            final byScore = score(a).compareTo(score(b));
            if (byScore != 0) return byScore;
            // Verified agents first among equally close matches.
            return (b.agentVerified ? 1 : 0).compareTo(a.agentVerified ? 1 : 0);
          });
    return candidates.take(limit).toList();
  }

  @override
  Future<List<Property>> byAgent(String agentId) async {
    await _store.delay();
    return _newest(
      _store.publishedProperties.where((p) => p.agentId == agentId),
    );
  }

  @override
  Future<List<Property>> byIds(Iterable<String> ids) async {
    await _store.delay();
    final wanted = ids.toSet();
    return _store.publishedProperties
        .where((p) => wanted.contains(p.id))
        .toList();
  }
}
