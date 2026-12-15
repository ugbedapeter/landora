import 'package:freezed_annotation/freezed_annotation.dart';

import '../enums/user_role.dart';

part 'app_user.freezed.dart';
part 'app_user.g.dart';

@freezed
abstract class AppUser with _$AppUser {
  const AppUser._();

  const factory AppUser({
    required String id,
    required String email,
    required String fullName,
    @Default(UserRole.customer) UserRole role,
    @Default(false) bool emailVerified,
    String? phone,
    String? avatarUrl,

    /// Where the user said they live or are looking, from sign-up or their
    /// profile. Explore opens on this location.
    String? state,
    String? city,
  }) = _AppUser;

  factory AppUser.fromJson(Map<String, dynamic> json) =>
      _$AppUserFromJson(json);

  String get firstName => fullName.trim().split(RegExp(r'\s+')).first;

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    final first = parts.first[0];
    final last = parts.length > 1 ? parts.last[0] : '';
    return (first + last).toUpperCase();
  }

  bool get hasLocation => (state ?? '').trim().isNotEmpty;

  /// "Lekki, Lagos", "Lagos", or empty.
  String get locationLabel => [
    city,
    state,
  ].whereType<String>().where((s) => s.trim().isNotEmpty).join(', ');

  bool get isAgent => role == UserRole.agent;
  bool get isAdmin => role == UserRole.admin;
}
