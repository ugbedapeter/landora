import '../../../../core/errors/failure.dart';
import '../../../../shared/enums/user_role.dart';

/// Input for creating an account. Construction fails for any role that is
/// not publicly registrable, so an admin sign-up can never be built
/// client-side. (The database must enforce the same rule — see README.)
class RegistrationRequest {
  RegistrationRequest({
    required this.fullName,
    required this.email,
    required this.phone,
    required this.password,
    required this.role,
    required this.state,
    required this.city,
  }) {
    if (!role.isPublicRegistrationRole) {
      throw const ValidationFailure('This account type cannot be created.');
    }
    if (state.trim().isEmpty) {
      throw const ValidationFailure('Choose your state.');
    }
  }

  final String fullName;
  final String email;
  final String phone;
  final String password;
  final UserRole role;

  /// The user's location; Explore opens here.
  final String state;
  final String city;

  /// Metadata stored on the auth user. Role here is a *requested* role;
  /// the server decides what is granted.
  Map<String, dynamic> toMetadata() => {
    'full_name': fullName.trim(),
    'phone': phone.trim(),
    'role': role.name,
    'state': state.trim(),
    'city': city.trim(),
  };
}
