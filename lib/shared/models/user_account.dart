import 'package:freezed_annotation/freezed_annotation.dart';

import '../enums/user_role.dart';

part 'user_account.freezed.dart';
part 'user_account.g.dart';

/// An account as administrators see it (`profiles` table). Customers and
/// agents only ever read their own row.
@freezed
abstract class UserAccount with _$UserAccount {
  const UserAccount._();

  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory UserAccount({
    required String id,
    required String fullName,
    required DateTime createdAt,
    @Default('') String email,
    @Default(UserRole.customer) UserRole role,
    String? phone,

    /// Set while the account is suspended. Suspended users can't sign in
    /// or create content.
    DateTime? suspendedAt,
  }) = _UserAccount;

  factory UserAccount.fromJson(Map<String, dynamic> json) =>
      _$UserAccountFromJson(json);

  bool get isSuspended => suspendedAt != null;
}
