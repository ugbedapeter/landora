import 'package:freezed_annotation/freezed_annotation.dart';

part 'agent_profile.freezed.dart';
part 'agent_profile.g.dart';

/// Public agent profile. Mirrors `agent_profiles`. [isVerified] is set only
/// by an administrator approving a verification application.
@freezed
abstract class AgentProfile with _$AgentProfile {
  const AgentProfile._();

  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory AgentProfile({
    required String id,
    required String fullName,
    String? agencyName,
    String? bio,
    String? avatarUrl,
    String? phone,
    String? whatsapp,
    String? email,
    String? city,
    String? state,
    @Default(false) bool isVerified,
    DateTime? verifiedAt,
    DateTime? createdAt,
  }) = _AgentProfile;

  factory AgentProfile.fromJson(Map<String, dynamic> json) =>
      _$AgentProfileFromJson(json);

  String get locationLabel =>
      [city, state].whereType<String>().where((s) => s.isNotEmpty).join(', ');

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    return (parts.first[0] + (parts.length > 1 ? parts.last[0] : ''))
        .toUpperCase();
  }

  bool get hasContactDetails =>
      [phone, whatsapp, email].any((v) => v != null && v.isNotEmpty);
}
