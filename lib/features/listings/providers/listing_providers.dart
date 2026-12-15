import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/data/backend_providers.dart';
import '../../../shared/enums/listing_status.dart';
import '../../../shared/models/property.dart';
import '../../authentication/providers/auth_providers.dart';
import '../data/repositories/demo_agent_listing_repository.dart';
import '../data/repositories/supabase_agent_listing_repository.dart';
import '../domain/repositories/agent_listing_repository.dart';

final agentListingRepositoryProvider = Provider<AgentListingRepository>((ref) {
  if (ref.watch(useDemoBackendProvider)) {
    return DemoAgentListingRepository(ref.watch(demoStoreProvider));
  }
  return SupabaseAgentListingRepository(ref.watch(supabaseClientProvider));
});

/// All of the signed-in agent's listings, most recently updated first.
final myListingsProvider = FutureProvider.autoDispose<List<Property>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null || !user.isAgent) return const [];
  return ref.watch(agentListingRepositoryProvider).myListings(user.id);
});

/// One of the signed-in agent's listings (any status), for editing.
final myListingProvider = FutureProvider.autoDispose.family<Property, String>((
  ref,
  id,
) {
  final user = ref.watch(currentUserProvider);
  if (user == null) throw StateError('Not signed in');
  return ref.watch(agentListingRepositoryProvider).getListing(user.id, id);
});

/// Listing counts by status for the agent dashboard.
class ListingCounts {
  const ListingCounts(this.byStatus);

  factory ListingCounts.of(Iterable<Property> listings) {
    final counts = <ListingStatus, int>{};
    for (final p in listings) {
      counts[p.status] = (counts[p.status] ?? 0) + 1;
    }
    return ListingCounts(counts);
  }

  final Map<ListingStatus, int> byStatus;

  int of(ListingStatus s) => byStatus[s] ?? 0;
  int get total => byStatus.values.fold(0, (a, b) => a + b);
  int get published => of(ListingStatus.published);
  int get pending => of(ListingStatus.pendingReview);
  int get drafts => of(ListingStatus.draft);
}
