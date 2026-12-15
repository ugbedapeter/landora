import '../../../../core/services/file_picker_service.dart';
import '../../../../shared/models/agent_profile.dart';
import '../../../../shared/models/app_user.dart';

/// Agent public profiles (`agent_profiles`).
abstract interface class AgentRepository {
  /// Verified agents for discovery surfaces, most recently verified first.
  Future<List<AgentProfile>> verifiedAgents({int limit = 4});

  Future<AgentProfile?> byId(String id);

  /// The signed-in agent's profile, created from their account details the
  /// first time it is requested.
  Future<AgentProfile> myProfile(AppUser user);

  /// Updates the editable fields of the agent's own profile. Verification
  /// fields are ignored here and protected by the database.
  Future<AgentProfile> updateProfile(AgentProfile profile);

  /// Uploads a profile photo and returns its public URL. The caller saves
  /// it with [updateProfile].
  Future<String> uploadAvatar(String agentId, PickedFile file);
}
