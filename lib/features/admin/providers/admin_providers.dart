import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/data/backend_providers.dart';
import '../../../shared/enums/listing_status.dart';
import '../../../shared/enums/user_role.dart';
import '../../../shared/enums/verification_enums.dart';
import '../../../shared/models/advertisement.dart';
import '../../../shared/models/agent_profile.dart';
import '../../../shared/models/platform_settings.dart';
import '../../../shared/models/property.dart';
import '../../../shared/models/user_account.dart';
import '../../../shared/models/verification.dart';
import '../../authentication/providers/auth_providers.dart';
import '../data/admin_repositories.dart';
import '../domain/admin_entities.dart';
import '../domain/admin_repository.dart';

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  if (ref.watch(useDemoBackendProvider)) {
    return DemoAdminRepository(
      ref.watch(demoStoreProvider),
      actor: () => ref.read(currentUserProvider),
    );
  }
  return SupabaseAdminRepository(ref.watch(supabaseClientProvider));
});

final adminStatsProvider = FutureProvider.autoDispose<AdminStats>(
  (ref) => ref.watch(adminRepositoryProvider).stats(),
);

/// Review queues for the console's badges. Reloads every minute, and
/// after every admin action (see `runAdminAction`).
final adminTaskCountsProvider = FutureProvider.autoDispose<AdminTaskCounts>((
  ref,
) {
  final timer = Timer(const Duration(minutes: 1), ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  return ref.watch(adminRepositoryProvider).taskCounts();
});

final adminReportsProvider = FutureProvider.autoDispose<AdminReports>(
  (ref) => ref.watch(adminRepositoryProvider).reports(),
);

final adminUsersProvider = FutureProvider.autoDispose
    .family<List<UserAccount>, ({String query, UserRole? role})>(
      (ref, f) => ref
          .watch(adminRepositoryProvider)
          .users(query: f.query, role: f.role),
    );

final adminAgentsProvider = FutureProvider.autoDispose
    .family<List<AgentProfile>, String>(
      (ref, query) => ref.watch(adminRepositoryProvider).agents(query: query),
    );

final adminPropertiesProvider = FutureProvider.autoDispose
    .family<List<Property>, ({String query, ListingStatus? status})>(
      (ref, f) => ref
          .watch(adminRepositoryProvider)
          .properties(status: f.status, query: f.query),
    );

final adminPropertyProvider = FutureProvider.autoDispose
    .family<Property, String>(
      (ref, id) => ref.watch(adminRepositoryProvider).property(id),
    );

final adminApplicationsProvider = FutureProvider.autoDispose
    .family<List<VerificationApplication>, VerificationStatus?>(
      (ref, status) =>
          ref.watch(adminRepositoryProvider).applications(status: status),
    );

final adminSubscriptionsProvider =
    FutureProvider.autoDispose<List<AgentSubscription>>(
      (ref) => ref.watch(adminRepositoryProvider).subscriptions(),
    );

final adminPlansProvider = FutureProvider.autoDispose<List<SubscriptionPlan>>(
  (ref) => ref.watch(adminRepositoryProvider).plans(),
);

final adminAdsProvider = FutureProvider.autoDispose<List<Advertisement>>(
  (ref) => ref.watch(adminRepositoryProvider).ads(),
);

final adminSettingsProvider = FutureProvider.autoDispose<PlatformSettings>(
  (ref) => ref.watch(adminRepositoryProvider).settings(),
);

final adminAnnouncementsProvider =
    FutureProvider.autoDispose<List<Announcement>>(
      (ref) => ref.watch(adminRepositoryProvider).announcements(),
    );
