import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/data/backend_providers.dart';
import '../../../shared/models/property.dart';
import '../data/repositories/demo_property_repository.dart';
import '../data/repositories/supabase_property_repository.dart';
import '../domain/entities/property_search_query.dart';
import '../domain/repositories/property_repository.dart';

final propertyRepositoryProvider = Provider<PropertyRepository>((ref) {
  if (ref.watch(useDemoBackendProvider)) {
    return DemoPropertyRepository(ref.watch(demoStoreProvider));
  }
  return SupabasePropertyRepository(ref.watch(supabaseClientProvider));
});

final featuredPropertiesProvider = FutureProvider<List<Property>>(
  (ref) => ref.watch(propertyRepositoryProvider).featured(),
);

final recentPropertiesProvider = FutureProvider<List<Property>>(
  (ref) => ref.watch(propertyRepositoryProvider).recent(),
);

final propertyDetailsProvider = FutureProvider.autoDispose
    .family<Property, String>(
      (ref, id) => ref.watch(propertyRepositoryProvider).byId(id),
    );

final similarPropertiesProvider = FutureProvider.autoDispose
    .family<List<Property>, Property>(
      (ref, property) =>
          ref.watch(propertyRepositoryProvider).similar(property),
    );

final agentPublishedListingsProvider = FutureProvider.autoDispose
    .family<List<Property>, String>(
      (ref, agentId) => ref.watch(propertyRepositoryProvider).byAgent(agentId),
    );

/// Accumulated pages for an infinite-scrolling property list.
class PropertyFeed {
  const PropertyFeed({
    required this.items,
    required this.total,
    required this.nextPage,
    required this.hasMore,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  final List<Property> items;
  final int total;
  final int nextPage;
  final bool hasMore;
  final bool isLoadingMore;
  final Object? loadMoreError;

  PropertyFeed copyWith({
    List<Property>? items,
    int? total,
    int? nextPage,
    bool? hasMore,
    bool? isLoadingMore,
    Object? loadMoreError,
  }) => PropertyFeed(
    items: items ?? this.items,
    total: total ?? this.total,
    nextPage: nextPage ?? this.nextPage,
    hasMore: hasMore ?? this.hasMore,
    isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    loadMoreError: loadMoreError,
  );
}

/// Paged search results for a query. The first page loads in [build];
/// [loadMore] appends the next page (infinite scrolling).
class PropertyFeedController extends AsyncNotifier<PropertyFeed> {
  PropertyFeedController(this.query);

  final PropertySearchQuery query;

  static const pageSize = 12;

  @override
  Future<PropertyFeed> build() async {
    final page = await ref
        .watch(propertyRepositoryProvider)
        .search(query, pageSize: pageSize);
    return PropertyFeed(
      items: page.items,
      total: page.total,
      nextPage: 1,
      hasMore: page.hasMore,
    );
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.isLoadingMore) return;
    state = AsyncData(current.copyWith(isLoadingMore: true));
    try {
      final page = await ref
          .read(propertyRepositoryProvider)
          .search(query, page: current.nextPage, pageSize: pageSize);
      if (!ref.mounted) return;
      state = AsyncData(
        current.copyWith(
          items: [...current.items, ...page.items],
          total: page.total,
          nextPage: current.nextPage + 1,
          hasMore: page.hasMore,
          isLoadingMore: false,
        ),
      );
    } catch (e) {
      if (!ref.mounted) return;
      state = AsyncData(
        current.copyWith(isLoadingMore: false, loadMoreError: e),
      );
    }
  }
}

final propertyFeedProvider = AsyncNotifierProvider.autoDispose
    .family<PropertyFeedController, PropertyFeed, PropertySearchQuery>(
      PropertyFeedController.new,
    );

/// Id of the user whose own location Explore has already opened on this
/// session (see `ExploreHomeLocation`), so it is applied once per sign-in.
class ExploreHomeApplied extends Notifier<String?> {
  @override
  String? build() => null;

  void markApplied(String userId) => state = userId;
}

final exploreHomeAppliedProvider =
    NotifierProvider<ExploreHomeApplied, String?>(ExploreHomeApplied.new);
