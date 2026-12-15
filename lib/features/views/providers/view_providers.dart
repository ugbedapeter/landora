import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/local_storage_service.dart';
import '../../../shared/data/backend_providers.dart';
import '../../../shared/models/advertisement.dart';
import '../../../shared/models/property.dart';
import '../../authentication/providers/auth_providers.dart';
import '../data/view_repositories.dart';
import '../domain/view_repository.dart';

final viewRepositoryProvider = Provider<ViewRepository>((ref) {
  if (ref.watch(useDemoBackendProvider)) {
    return DemoViewRepository(ref.watch(demoStoreProvider));
  }
  return SupabaseViewRepository(ref.watch(supabaseClientProvider));
});

final viewTrackerProvider = Provider<ViewTracker>(
  (ref) => ViewTracker(
    ref.watch(viewRepositoryProvider),
    () => ref.read(currentUserProvider)?.id,
    () => ref.read(localStorageProvider).deviceKey(),
  ),
);

/// Reports views in the background. Each listing or advert is sent at most
/// once a day per app session (the server also counts each viewer once a
/// day), and failures are ignored: counting never gets in the way.
class ViewTracker {
  /// [_userId] gives the signed-in user, [_deviceKey] this install's key.
  ViewTracker(this._repo, this._userId, this._deviceKey);

  final ViewRepository _repo;
  final String? Function() _userId;
  final String Function() _deviceKey;
  final Set<String> _sent = {};

  /// Someone opened [property]'s public page.
  void listing(Property property) {
    if (!property.isPubliclyVisible) return;
    final user = _userId();
    if (user == property.agentId) return;
    _send(
      property.id,
      user,
      (device) =>
          _repo.recordListingView(property.id, userId: user, deviceKey: device),
    );
  }

  /// [ad] was shown.
  void ad(Advertisement ad) {
    final user = _userId();
    _send(
      ad.id,
      user,
      (device) => _repo.recordAdView(ad.id, userId: user, deviceKey: device),
    );
  }

  void _send(String id, String? user, Future<void> Function(String) record) {
    final day = DateTime.now().toUtc().toIso8601String().substring(0, 10);
    if (!_sent.add('$id|${user ?? ''}|$day')) return;
    unawaited(
      Future(() => record(_deviceKey())).catchError((Object e) {
        debugPrint('View not recorded: $e');
      }),
    );
  }
}
