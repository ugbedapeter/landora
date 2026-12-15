import '../../../../shared/models/app_user.dart';
import '../entities/registration_request.dart';

/// Result of a sign-up: whether the user must confirm their email before
/// they can sign in.
class RegistrationResult {
  const RegistrationResult({
    required this.email,
    required this.needsEmailVerification,
  });
  final String email;
  final bool needsEmailVerification;
}

/// Authentication contract. All methods throw [Failure] subtypes on error.
abstract interface class AuthRepository {
  /// Emits the current user immediately, then on every change.
  Stream<AppUser?> authStateChanges();

  AppUser? get currentUser;

  /// Fires when the user opens a password-recovery link.
  Stream<void> get passwordRecoveryEvents;

  Future<AppUser> signIn({required String email, required String password});

  Future<RegistrationResult> register(RegistrationRequest request);

  /// Confirms an email with the 6-digit code from the verification email.
  Future<AppUser> verifyEmailCode({
    required String email,
    required String code,
  });

  Future<void> resendVerificationEmail(String email);

  Future<void> sendPasswordResetEmail(String email);

  /// Sets a new password for the user in the current (recovery) session.
  Future<void> updatePassword(String newPassword);

  /// Updates the signed-in user's own name, phone number and location.
  /// Role can never be changed from the client.
  Future<AppUser> updateProfile({
    required String fullName,
    String? phone,
    String? state,
    String? city,
  });

  Future<void> signOut();
}
