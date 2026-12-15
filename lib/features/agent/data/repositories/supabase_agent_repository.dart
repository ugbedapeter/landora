import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/services/image_validator.dart';

import '../../../../core/errors/supabase_errors.dart';
import '../../../../core/services/file_picker_service.dart';
import '../../../../shared/models/agent_profile.dart';
import '../../../../shared/models/app_user.dart';
import '../../domain/repositories/agent_repository.dart';

/// [AgentRepository] over `agent_profiles`. Profiles are created by the
/// `handle_new_user` trigger when an agent signs up; `is_verified` and
/// `verified_at` can only be changed by an administrator.
class SupabaseAgentRepository implements AgentRepository {
  SupabaseAgentRepository(this._client);

  final SupabaseClient _client;

  SupabaseQueryBuilder get _table => _client.from('agent_profiles');

  @override
  Future<List<AgentProfile>> verifiedAgents({int limit = 4}) =>
      guardSupabase(() async {
        final rows = await _table
            .select()
            .eq('is_verified', true)
            .order('verified_at', ascending: false)
            .limit(limit);
        return rows.map(AgentProfile.fromJson).toList();
      });

  @override
  Future<AgentProfile?> byId(String id) => guardSupabase(() async {
    final row = await _table.select().eq('id', id).maybeSingle();
    return row == null ? null : AgentProfile.fromJson(row);
  });

  @override
  Future<AgentProfile> myProfile(AppUser user) => guardSupabase(() async {
    final row = await _table.select().eq('id', user.id).maybeSingle();
    if (row != null) return AgentProfile.fromJson(row);
    final created = await _table
        .insert({
          'id': user.id,
          'full_name': user.fullName,
          'email': user.email,
          'phone': user.phone,
        })
        .select()
        .single();
    return AgentProfile.fromJson(created);
  });

  @override
  Future<AgentProfile> updateProfile(AgentProfile profile) =>
      guardSupabase(() async {
        final row = await _table
            .update({
              'full_name': profile.fullName,
              'agency_name': profile.agencyName,
              'bio': profile.bio,
              'avatar_url': profile.avatarUrl,
              'phone': profile.phone,
              'whatsapp': profile.whatsapp,
              'email': profile.email,
              'city': profile.city,
              'state': profile.state,
            })
            .eq('id', profile.id)
            .select()
            .single();
        return AgentProfile.fromJson(row);
      });

  /// Public `avatars` bucket; storage policies only allow writes inside the
  /// user's own `<user id>/` folder.
  @override
  Future<String> uploadAvatar(
    String agentId,
    PickedFile file,
  ) => guardSupabase(() async {
    final error = ImageValidator.validate(file.name, file.bytes);
    if (error != null) throw ValidationFailure(error);
    final format = ImageValidator.sniff(file.bytes)!;
    // A new name each time, inside the user's own folder; never overwrite.
    final path =
        '$agentId/avatar_${DateTime.now().millisecondsSinceEpoch}.${format.extension}';
    final bucket = _client.storage.from('avatars');
    await bucket.uploadBinary(
      path,
      file.bytes,
      fileOptions: FileOptions(contentType: format.contentType),
    );
    return bucket.getPublicUrl(path);
  });
}
