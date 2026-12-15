import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/data/backend_providers.dart';
import '../../../shared/enums/ad_placement.dart';
import '../../../shared/models/advertisement.dart';
import '../../../shared/models/platform_settings.dart';
import '../data/platform_repositories.dart';
import '../domain/platform_repository.dart';

final platformRepositoryProvider = Provider<PlatformRepository>((ref) {
  if (ref.watch(useDemoBackendProvider)) {
    return DemoPlatformRepository(ref.watch(demoStoreProvider));
  }
  return SupabasePlatformRepository(ref.watch(supabaseClientProvider));
});

final platformSettingsProvider = FutureProvider<PlatformSettings>(
  (ref) => ref.watch(platformRepositoryProvider).settings(),
);

final liveAdsProvider = FutureProvider.autoDispose
    .family<List<Advertisement>, AdPlacement>(
      (ref, placement) =>
          ref.watch(platformRepositoryProvider).liveAds(placement),
    );
