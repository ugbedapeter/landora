import '../../../../core/errors/failure.dart';
import '../../../../core/services/file_picker_service.dart';
import '../../../../core/services/image_validator.dart';
import '../../../../core/services/memory_image_store.dart';
import '../../../../shared/data/demo/demo_store.dart';
import '../../../../shared/models/agent_profile.dart';
import '../../../../shared/models/app_user.dart';
import '../../domain/repositories/agent_repository.dart';

class DemoAgentRepository implements AgentRepository {
  DemoAgentRepository(this._store);

  final DemoStore _store;

  @override
  Future<List<AgentProfile>> verifiedAgents({int limit = 4}) async {
    await _store.delay();
    final verified = _store.agents.values.where((a) => a.isVerified).toList()
      ..sort(
        (a, b) => (b.verifiedAt ?? DateTime(0)).compareTo(
          a.verifiedAt ?? DateTime(0),
        ),
      );
    return verified.take(limit).toList();
  }

  @override
  Future<AgentProfile?> byId(String id) async {
    await _store.delay();
    return _store.agents[id];
  }

  @override
  Future<AgentProfile> myProfile(AppUser user) async {
    await _store.delay();
    return _store.agents.putIfAbsent(
      user.id,
      () => AgentProfile(
        id: user.id,
        fullName: user.fullName,
        email: user.email,
        phone: user.phone,
        createdAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<AgentProfile> updateProfile(AgentProfile profile) async {
    await _store.delay();
    final existing = _store.agents[profile.id];
    // Verification is controlled by administrators only.
    final saved = profile.copyWith(
      isVerified: existing?.isVerified ?? false,
      verifiedAt: existing?.verifiedAt,
      createdAt: existing?.createdAt ?? DateTime.now(),
    );
    _store.agents[profile.id] = saved;
    return saved;
  }

  @override
  Future<String> uploadAvatar(String agentId, PickedFile file) async {
    await _store.delay();
    final error = ImageValidator.validate(file.name, file.bytes);
    if (error != null) throw ValidationFailure(error);
    return MemoryImageStore.put(file.bytes);
  }
}
