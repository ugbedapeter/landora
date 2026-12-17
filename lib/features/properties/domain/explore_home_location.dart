import '../../../shared/models/app_user.dart';
import 'entities/property_search_query.dart';

/// Explore opens on the signed-in user's own location (from sign-up or
/// their profile) the first time they open it after signing in.
///
/// Only a bare `/properties` visit is redirected: a search with its own
/// filters is left alone, and once applied the user can clear the location
/// without it coming back.
abstract final class ExploreHomeLocation {
  static Uri? redirect({
    required Uri uri,
    required AppUser? user,
    required bool alreadyApplied,
  }) {
    if (user == null || !user.hasLocation || alreadyApplied) return null;
    if (uri.queryParameters.isNotEmpty) return null;
    final query = PropertySearchQuery(state: user.state, city: user.city);
    return uri.replace(queryParameters: query.toQueryParameters());
  }

  /// Whether [query] is showing the user's own location.
  static bool isHome(PropertySearchQuery query, AppUser? user) {
    if (user == null || !user.hasLocation) return false;
    bool same(String? a, String? b) =>
        (a ?? '').trim().toLowerCase() == (b ?? '').trim().toLowerCase();
    return query.lga == null &&
        same(query.state, user.state) &&
        same(query.city, user.city);
  }
}
