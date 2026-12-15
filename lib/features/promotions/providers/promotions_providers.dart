import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

import '../../../shared/data/backend_providers.dart';
import '../../../shared/models/paid_placement.dart';
import '../../authentication/providers/auth_providers.dart';
import '../../platform/providers/platform_providers.dart';
import '../../listings/providers/listing_providers.dart';
import '../../properties/providers/property_providers.dart';
import '../data/paid_placement_repositories.dart';
import '../domain/paid_placement_repository.dart';

final paidPlacementRepositoryProvider = Provider<PaidPlacementRepository>((
  ref,
) {
  if (ref.watch(useDemoBackendProvider)) {
    return DemoPaidPlacementRepository(
      ref.watch(demoStoreProvider),
      actor: () => ref.read(currentUserProvider),
    );
  }
  return SupabasePaidPlacementRepository(ref.watch(supabaseClientProvider));
});

final paymentGatewayProvider = Provider<PaymentGateway>((ref) {
  if (ref.watch(useDemoBackendProvider)) {
    return DemoPaymentGateway(
      ref.watch(demoStoreProvider),
      actor: () => ref.read(currentUserProvider),
    );
  }
  return SupabasePaymentGateway(ref.watch(supabaseClientProvider));
});

final placementPricingProvider = FutureProvider.autoDispose<PlacementPricing>(
  (ref) => ref.watch(paidPlacementRepositoryProvider).pricing(),
);

/// The signed-in agent's promotion requests.
final myPromotionsProvider = StreamProvider.autoDispose<List<ListingPromotion>>(
  (ref) {
    final user = ref.watch(currentUserProvider);
    if (user == null) return Stream.value(const []);
    return ref
        .watch(paidPlacementRepositoryProvider)
        .watchMyPromotions(user.id);
  },
);

/// The signed-in user's advert applications.
final myAdApplicationsProvider =
    StreamProvider.autoDispose<List<AdApplication>>((ref) {
      final user = ref.watch(currentUserProvider);
      if (user == null) return Stream.value(const []);
      return ref
          .watch(paidPlacementRepositoryProvider)
          .watchMyAdApplications(user.id);
    });

final adminPromotionsProvider = FutureProvider.autoDispose
    .family<List<ListingPromotion>, PaidRequestStatus?>(
      (ref, status) => ref
          .watch(paidPlacementRepositoryProvider)
          .allPromotions(status: status),
    );

final adminAdApplicationsProvider = FutureProvider.autoDispose
    .family<List<AdApplication>, PaidRequestStatus?>(
      (ref, status) => ref
          .watch(paidPlacementRepositoryProvider)
          .allAdApplications(status: status),
    );

/// Reloads everything a paid request can change: the request lists, and
/// once paid, listing rankings and live adverts. Pass `ref.invalidate`.
void refreshPaidPlacements(void Function(ProviderOrFamily) invalidate) {
  for (final p in <ProviderOrFamily>[
    myPromotionsProvider,
    myAdApplicationsProvider,
    adminPromotionsProvider,
    adminAdApplicationsProvider,
    liveAdsProvider,
    featuredPropertiesProvider,
    propertyFeedProvider,
    myListingsProvider,
  ]) {
    invalidate(p);
  }
}
