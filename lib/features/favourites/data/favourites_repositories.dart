import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/supabase_errors.dart';
import '../../../shared/data/demo/demo_store.dart';
import '../domain/favourites_repository.dart';

class DemoFavouritesRepository implements FavouritesRepository {
  DemoFavouritesRepository(this._store);

  final DemoStore _store;

  @override
  Future<Set<String>> savedIds(String userId) async {
    await _store.delay();
    return {...?_store.favourites[userId]};
  }

  @override
  Future<void> save(String userId, String propertyId) async {
    await _store.delay();
    _store.favourites.putIfAbsent(userId, () => {}).add(propertyId);
  }

  @override
  Future<void> remove(String userId, String propertyId) async {
    await _store.delay();
    _store.favourites[userId]?.remove(propertyId);
  }
}

class SupabaseFavouritesRepository implements FavouritesRepository {
  SupabaseFavouritesRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Set<String>> savedIds(String userId) => guardSupabase(() async {
    final rows = await _client
        .from('favourites')
        .select('property_id')
        .eq('user_id', userId);
    return {for (final r in rows) r['property_id'] as String};
  });

  @override
  Future<void> save(String userId, String propertyId) => guardSupabase(
    () => _client
        .from('favourites')
        .upsert(
          {'user_id': userId, 'property_id': propertyId},
          onConflict: 'user_id,property_id',
          ignoreDuplicates: true,
        ),
  );

  @override
  Future<void> remove(String userId, String propertyId) => guardSupabase(
    () => _client
        .from('favourites')
        .delete()
        .eq('user_id', userId)
        .eq('property_id', propertyId),
  );
}
