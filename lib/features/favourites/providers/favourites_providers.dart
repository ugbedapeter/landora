import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/data/backend_providers.dart';
import '../../../shared/models/property.dart';
import '../../authentication/providers/auth_providers.dart';
import '../../properties/providers/property_providers.dart';
import '../data/favourites_repositories.dart';
import '../domain/favourites_repository.dart';

final favouritesRepositoryProvider = Provider<FavouritesRepository>((ref) {
  if (ref.watch(useDemoBackendProvider)) {
    return DemoFavouritesRepository(ref.watch(demoStoreProvider));
  }
  return SupabaseFavouritesRepository(ref.watch(supabaseClientProvider));
});

/// IDs of the signed-in user's saved properties. Empty for guests.
final favouritesProvider =
    AsyncNotifierProvider<FavouritesController, Set<String>>(
      FavouritesController.new,
    );

class FavouritesController extends AsyncNotifier<Set<String>> {
  @override
  Future<Set<String>> build() async {
    final userId = ref.watch(currentUserProvider.select((u) => u?.id));
    if (userId == null) return const {};
    return ref.watch(favouritesRepositoryProvider).savedIds(userId);
  }

  bool isSaved(String propertyId) => state.value?.contains(propertyId) ?? false;

  /// Saves or removes [propertyId] with an optimistic update, reverting if
  /// the backend call fails. Returns whether the property is now saved.
  Future<bool> toggle(String propertyId) async {
    final userId = ref.read(currentUserProvider)?.id;
    if (userId == null) return false;
    final before = state.value ?? const <String>{};
    final saving = !before.contains(propertyId);
    state = AsyncData(
      saving ? {...before, propertyId} : ({...before}..remove(propertyId)),
    );
    final repo = ref.read(favouritesRepositoryProvider);
    try {
      saving
          ? await repo.save(userId, propertyId)
          : await repo.remove(userId, propertyId);
      return saving;
    } catch (_) {
      if (ref.mounted) state = AsyncData(before);
      rethrow;
    }
  }
}

/// Full listings for the saved IDs. Listings that have since been
/// unpublished drop out automatically.
final savedPropertiesProvider = FutureProvider.autoDispose<List<Property>>((
  ref,
) async {
  final ids = await ref.watch(favouritesProvider.future);
  if (ids.isEmpty) return const [];
  return ref.watch(propertyRepositoryProvider).byIds(ids);
});
