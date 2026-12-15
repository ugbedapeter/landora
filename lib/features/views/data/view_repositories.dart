import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/supabase_errors.dart';
import '../../../shared/data/demo/demo_store.dart';
import '../../../shared/enums/listing_status.dart';
import '../domain/view_repository.dart';

/// Mirrors `record_listing_view` and `record_ad_view`.
class DemoViewRepository implements ViewRepository {
  DemoViewRepository(this._store);

  final DemoStore _store;

  static String _viewer(String? userId, String deviceKey) =>
      userId ?? 'device:$deviceKey';

  @override
  Future<void> recordListingView(
    String propertyId, {
    required String? userId,
    required String deviceKey,
  }) async {
    final p = _store.properties[propertyId];
    if (p == null ||
        p.status != ListingStatus.published ||
        p.agentId == userId) {
      return;
    }
    _store.recordView(propertyId, _viewer(userId, deviceKey), DateTime.now());
  }

  @override
  Future<void> recordAdView(
    String advertisementId, {
    required String? userId,
    required String deviceKey,
  }) async {
    final now = DateTime.now();
    final live = _store.advertisements.any(
      (a) => a.id == advertisementId && a.isLiveAt(now),
    );
    final own = _store.adApplications.any(
      (a) => a.advertisementId == advertisementId && a.applicantId == userId,
    );
    if (!live || own) return;
    _store.recordView(advertisementId, _viewer(userId, deviceKey), now);
  }
}

/// Calls the database functions, which identify signed-in viewers
/// themselves and use [deviceKey] only for signed-out ones.
class SupabaseViewRepository implements ViewRepository {
  SupabaseViewRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<void> recordListingView(
    String propertyId, {
    required String? userId,
    required String deviceKey,
  }) => guardSupabase(
    () => _client.rpc<void>(
      'record_listing_view',
      params: {'p_property_id': propertyId, 'p_viewer_key': deviceKey},
    ),
  );

  @override
  Future<void> recordAdView(
    String advertisementId, {
    required String? userId,
    required String deviceKey,
  }) => guardSupabase(
    () => _client.rpc<void>(
      'record_ad_view',
      params: {'p_ad_id': advertisementId, 'p_viewer_key': deviceKey},
    ),
  );
}
