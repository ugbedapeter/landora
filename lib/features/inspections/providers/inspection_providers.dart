import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/data/backend_providers.dart';
import '../../../shared/models/inspection.dart';
import '../../authentication/providers/auth_providers.dart';
import '../data/inspection_repositories.dart';
import '../domain/inspection_repository.dart';

final inspectionRepositoryProvider = Provider<InspectionRepository>((ref) {
  if (ref.watch(useDemoBackendProvider)) {
    return DemoInspectionRepository(ref.watch(demoStoreProvider));
  }
  return SupabaseInspectionRepository(ref.watch(supabaseClientProvider));
});

/// Inspection requests for the signed-in agent, soonest first.
final agentInspectionsProvider =
    FutureProvider.autoDispose<List<InspectionRequest>>((ref) {
      final user = ref.watch(currentUserProvider);
      if (user == null || !user.isAgent) return const [];
      return ref.watch(inspectionRepositoryProvider).agentInspections(user.id);
    });

/// The signed-in customer's inspection requests.
final myInspectionsProvider =
    FutureProvider.autoDispose<List<InspectionRequest>>((ref) {
      final user = ref.watch(currentUserProvider);
      if (user == null) return const [];
      return ref
          .watch(inspectionRepositoryProvider)
          .customerInspections(user.id);
    });

/// Times already taken at a listing.
final bookedSlotsProvider = FutureProvider.autoDispose
    .family<Set<DateTime>, String>(
      (ref, propertyId) =>
          ref.watch(inspectionRepositoryProvider).bookedSlots(propertyId),
    );
