import 'package:flutter_test/flutter_test.dart';
import 'package:landora/features/locations/domain/detected_location.dart';
import 'package:landora/features/properties/data/repositories/demo_property_repository.dart';
import 'package:landora/features/properties/domain/entities/property_search_query.dart';
import 'package:landora/shared/data/demo/demo_store.dart';
import 'package:landora/shared/enums/currency.dart';
import 'package:landora/shared/enums/listing_status.dart';
import 'package:landora/shared/enums/property_category.dart';
import 'package:landora/shared/enums/transaction_type.dart';
import 'package:landora/shared/models/property.dart';

void main() {
  group('PropertySearchQuery URL parameters', () {
    test('round-trips every filter', () {
      const query = PropertySearchQuery(
        keyword: 'Lekki',
        transactionType: TransactionType.rent,
        category: PropertyCategory.apartment,
        state: 'Lagos',
        city: 'Lekki Phase 1',
        lga: 'Eti-Osa',
        minPrice: 2000000,
        maxPrice: 12000000,
        minBedrooms: 2,
        minBathrooms: 2,
        verifiedOnly: true,
        negotiableOnly: true,
        sort: PropertySort.priceLowHigh,
      );
      final params = query.toQueryParameters();
      expect(params, {
        'q': 'Lekki',
        'for': 'rent',
        'type': 'apartment',
        'state': 'Lagos',
        'city': 'Lekki Phase 1',
        'lga': 'Eti-Osa',
        'min': '2000000',
        'max': '12000000',
        'beds': '2',
        'baths': '2',
        'verified': '1',
        'negotiable': '1',
        'sort': 'priceLowHigh',
      });
      expect(PropertySearchQuery.fromQueryParameters(params), query);
      expect(query.activeFilterCount, greaterThan(0));
    });

    test('the default query produces no parameters', () {
      expect(const PropertySearchQuery().toQueryParameters(), isEmpty);
    });

    test('unknown or invalid values are ignored', () {
      final q = PropertySearchQuery.fromQueryParameters({
        'for': 'steal',
        'type': 'castle',
        'max': 'abc',
        'min': '-5',
        'beds': '0',
        'sort': 'random',
        'verified': 'yes',
      });
      expect(q, const PropertySearchQuery());
    });

    test('clearFilters keeps the keyword and sort', () {
      const q = PropertySearchQuery(
        keyword: 'Ikoyi',
        sort: PropertySort.priceHighLow,
        minBedrooms: 3,
        verifiedOnly: true,
      );
      final cleared = q.clearFilters();
      expect(cleared.keyword, 'Ikoyi');
      expect(cleared.sort, PropertySort.priceHighLow);
      expect(cleared.minBedrooms, isNull);
      expect(cleared.verifiedOnly, isFalse);
    });

    test('near() prefers the LGA, then a known area, never free text', () {
      const base = PropertySearchQuery(
        state: 'Oyo',
        city: 'Bodija',
        category: PropertyCategory.house,
      );

      final byLga = base.near(
        const DetectedLocation(
          state: 'Lagos',
          lga: 'Eti-Osa',
          city: 'Lekki',
          cityIsKnown: true,
        ),
      );
      expect(byLga.state, 'Lagos');
      expect(byLga.lga, 'Eti-Osa');
      expect(byLga.city, isNull, reason: 'the LGA already covers the area');
      expect(byLga.category, PropertyCategory.house, reason: 'kept');

      final byCity = base.near(
        const DetectedLocation(state: 'Lagos', city: 'Yaba', cityIsKnown: true),
      );
      expect((byCity.lga, byCity.city), (null, 'Yaba'));

      final stateOnly = base.near(
        const DetectedLocation(state: 'Lagos', city: 'Some New Estate'),
      );
      expect(
        (stateOnly.state, stateOnly.lga, stateOnly.city),
        ('Lagos', null, null),
      );
    });

    test('an LGA counts as part of the one location filter', () {
      expect(const PropertySearchQuery(lga: 'Eti-Osa').activeFilterCount, 1);
      expect(
        const PropertySearchQuery(
          state: 'Lagos',
          lga: 'Eti-Osa',
        ).activeFilterCount,
        1,
      );
    });
  });

  group('DemoPropertyRepository', () {
    late DemoStore store;
    late DemoPropertyRepository repo;

    setUp(() {
      store = DemoStore(latency: Duration.zero, now: DateTime(2026, 12, 7));
      repo = DemoPropertyRepository(store);
    });

    test('only published listings are ever returned publicly', () async {
      final all = await repo.search(const PropertySearchQuery(), pageSize: 100);
      expect(all.items, isNotEmpty);
      expect(
        all.items.every((p) => p.status == ListingStatus.published),
        isTrue,
      );

      final hidden = store.properties.values.where(
        (p) => p.status != ListingStatus.published,
      );
      expect(
        hidden,
        isNotEmpty,
        reason: 'seed includes drafts and pending listings',
      );
      for (final p in hidden) {
        expect(all.items.any((i) => i.id == p.id), isFalse);
        expect(() => repo.byId(p.id), throwsA(anything));
      }
    });

    test(
      'filters by transaction, category, price, rooms and keyword',
      () async {
        Future<List<Property>> find(PropertySearchQuery q) async =>
            (await repo.search(q, pageSize: 100)).items;

        final rentals = await find(
          const PropertySearchQuery(transactionType: TransactionType.rent),
        );
        expect(rentals, isNotEmpty);
        expect(
          rentals.every((p) => p.transactionType == TransactionType.rent),
          isTrue,
        );

        final land = await find(
          const PropertySearchQuery(category: PropertyCategory.land),
        );
        expect(land.every((p) => p.category == PropertyCategory.land), isTrue);

        final cheap = await find(const PropertySearchQuery(maxPrice: 5000000));
        expect(cheap.every((p) => p.price <= 5000000), isTrue);

        final big = await find(const PropertySearchQuery(minBedrooms: 4));
        expect(big.every((p) => (p.bedrooms ?? 0) >= 4), isTrue);

        final abuja = await find(const PropertySearchQuery(state: 'FCT'));
        expect(abuja, isNotEmpty);
        expect(abuja.every((p) => p.state == 'FCT'), isTrue);

        final verified = await find(
          const PropertySearchQuery(verifiedOnly: true),
        );
        expect(verified.every((p) => p.agentVerified), isTrue);

        final negotiable = await find(
          const PropertySearchQuery(negotiableOnly: true),
        );
        expect(negotiable.every((p) => p.negotiable), isTrue);
      },
    );

    test('filters by local government area', () async {
      final etiOsa = (await repo.search(
        const PropertySearchQuery(state: 'Lagos', lga: 'eti-osa'),
        pageSize: 100,
      )).items;
      expect(etiOsa, isNotEmpty);
      expect(etiOsa.every((p) => p.lga == 'Eti-Osa'), isTrue);

      final ikeja = (await repo.search(
        const PropertySearchQuery(lga: 'Ikeja'),
        pageSize: 100,
      )).items;
      expect(ikeja.every((p) => p.lga == 'Ikeja'), isTrue);
      expect(ikeja.any((p) => p.lga == 'Eti-Osa'), isFalse);
    });

    test('sorts by price', () async {
      final asc = (await repo.search(
        const PropertySearchQuery(sort: PropertySort.priceLowHigh),
        pageSize: 100,
      )).items;
      for (var i = 1; i < asc.length; i++) {
        expect(asc[i - 1].price <= asc[i].price, isTrue);
      }
    });

    test('paginates with a stable total', () async {
      final first = await repo.search(const PropertySearchQuery(), pageSize: 5);
      final second = await repo.search(
        const PropertySearchQuery(),
        page: 1,
        pageSize: 5,
      );
      expect(first.items, hasLength(5));
      expect(first.total, second.total);
      expect(first.hasMore, isTrue);
      expect(
        first.items
            .map((p) => p.id)
            .toSet()
            .intersection(second.items.map((p) => p.id).toSet()),
        isEmpty,
      );
    });

    test('recent listings are newest first', () async {
      final recent = await repo.recent();
      for (var i = 1; i < recent.length; i++) {
        expect(!recent[i - 1].listedAt.isBefore(recent[i].listedAt), isTrue);
      }
    });

    test(
      'similar listings share the category and exclude the listing itself',
      () async {
        final p = (await repo.recent()).first;
        final similar = await repo.similar(p);
        expect(
          similar.every((s) => s.id != p.id && s.category == p.category),
          isTrue,
        );
      },
    );

    test('the agent flag reflects the agent’s current verification', () async {
      final all = (await repo.search(
        const PropertySearchQuery(),
        pageSize: 100,
      )).items;
      for (final p in all) {
        expect(p.agentVerified, store.agents[p.agentId]?.isVerified ?? false);
      }
    });
  });

  test('Property JSON uses snake_case and round-trips', () async {
    final store = DemoStore(latency: Duration.zero);
    final p = (await DemoPropertyRepository(store).featured()).first;
    final json = p.toJson();
    expect(json.containsKey('transaction_type'), isTrue);
    // The verified flag is joined in by the API, never written back.
    expect(json.containsKey('agent_verified'), isFalse);
    expect(Property.fromJson(json), p.copyWith(agentVerified: false));
  });
}
