import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/data/backend_providers.dart';
import '../../../shared/models/verification.dart';
import '../../authentication/providers/auth_providers.dart';
import '../data/verification_repositories.dart';
import '../domain/verification_repository.dart';

final verificationRepositoryProvider = Provider<VerificationRepository>((ref) {
  if (ref.watch(useDemoBackendProvider)) {
    return DemoVerificationRepository(ref.watch(demoStoreProvider));
  }
  return SupabaseVerificationRepository(ref.watch(supabaseClientProvider));
});

final subscriptionPlansProvider = FutureProvider<List<SubscriptionPlan>>(
  (ref) => ref.watch(verificationRepositoryProvider).plans(),
);

/// The signed-in agent's verification application (null if not started).
final myVerificationProvider =
    FutureProvider.autoDispose<VerificationApplication?>((ref) {
      final user = ref.watch(currentUserProvider);
      if (user == null || !user.isAgent) return null;
      return ref.watch(verificationRepositoryProvider).application(user.id);
    });

final mySubscriptionProvider = FutureProvider.autoDispose<AgentSubscription?>((
  ref,
) {
  final user = ref.watch(currentUserProvider);
  if (user == null || !user.isAgent) return null;
  return ref.watch(verificationRepositoryProvider).subscription(user.id);
});

/// Preview link for one of the agent's own documents.
final verificationDocumentUrlProvider = FutureProvider.autoDispose
    .family<String, VerificationDocument>(
      (ref, doc) =>
          ref.watch(verificationRepositoryProvider).documentPreviewUrl(doc),
    );
