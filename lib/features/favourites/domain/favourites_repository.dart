/// A customer's saved properties (`favourites` table, one row per
/// user and property). Row-level security limits every query to the
/// signed-in user's own rows.
abstract interface class FavouritesRepository {
  Future<Set<String>> savedIds(String userId);

  Future<void> save(String userId, String propertyId);

  Future<void> remove(String userId, String propertyId);
}
