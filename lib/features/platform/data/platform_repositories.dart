import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/supabase_errors.dart';
import '../../../shared/data/demo/demo_store.dart';
import '../../../shared/enums/ad_placement.dart';
import '../../../shared/models/advertisement.dart';
import '../../../shared/models/platform_settings.dart';
import '../domain/platform_repository.dart';

class DemoPlatformRepository implements PlatformRepository {
  DemoPlatformRepository(this._store);

  final DemoStore _store;

  @override
  Future<PlatformSettings> settings() async {
    await _store.delay();
    return _store.settings;
  }

  @override
  Future<List<Advertisement>> liveAds(AdPlacement placement) async {
    await _store.delay();
    final now = DateTime.now();
    return _store.advertisements
        .where((a) => a.placement == placement && a.isLiveAt(now))
        .toList();
  }
}

/// Reads `platform_settings` and `advertisements`; RLS exposes only live
/// advertisements to non-admins.
class SupabasePlatformRepository implements PlatformRepository {
  SupabasePlatformRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<PlatformSettings> settings() => guardSupabase(() async {
    final row = await _client.from('platform_settings').select().maybeSingle();
    return row == null
        ? const PlatformSettings()
        : PlatformSettings.fromJson(row);
  });

  @override
  Future<List<Advertisement>> liveAds(AdPlacement placement) =>
      guardSupabase(() async {
        final now = DateTime.now().toUtc().toIso8601String();
        final rows = await _client
            .from('advertisements')
            .select()
            .eq('placement', placement.dbValue)
            .eq('is_active', true)
            .lte('starts_at', now)
            .gt('ends_at', now)
            .order('starts_at', ascending: false)
            .limit(3);
        return rows.map(Advertisement.fromJson).toList();
      });
}
