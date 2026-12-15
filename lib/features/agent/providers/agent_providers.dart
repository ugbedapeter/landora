import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/data/backend_providers.dart';
import '../../../shared/models/agent_profile.dart';
import '../../authentication/providers/auth_providers.dart';
import '../data/repositories/demo_agent_repository.dart';
import '../data/repositories/supabase_agent_repository.dart';
import '../domain/repositories/agent_repository.dart';

final agentRepositoryProvider = Provider<AgentRepository>((ref) {
  if (ref.watch(useDemoBackendProvider)) {
    return DemoAgentRepository(ref.watch(demoStoreProvider));
  }
  return SupabaseAgentRepository(ref.watch(supabaseClientProvider));
});

final verifiedAgentsProvider = FutureProvider<List<AgentProfile>>(
  (ref) => ref.watch(agentRepositoryProvider).verifiedAgents(),
);

final agentByIdProvider = FutureProvider.autoDispose
    .family<AgentProfile?, String>(
      (ref, id) => ref.watch(agentRepositoryProvider).byId(id),
    );

/// The signed-in agent's own profile. Null for anyone who isn't an agent.
final myAgentProfileProvider = FutureProvider.autoDispose<AgentProfile?>((
  ref,
) async {
  final user = ref.watch(currentUserProvider);
  if (user == null || !user.isAgent) return null;
  return ref.watch(agentRepositoryProvider).myProfile(user);
});
