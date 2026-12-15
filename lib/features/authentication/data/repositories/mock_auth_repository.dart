import 'dart:async';

import '../../../../core/errors/failure.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/models/app_user.dart';
import '../../domain/entities/registration_request.dart';
import '../../domain/repositories/auth_repository.dart';

/// In-memory auth used when Supabase credentials are not configured, so UI
/// work is never blocked on backend setup. Data resets on restart.
///
/// Demo accounts (password `Password123`):
///   customer@landora.ng · agent@landora.ng · admin@landora.ng
/// Verification code for new sign-ups: [demoVerificationCode].
class MockAuthRepository implements AuthRepository {
  MockAuthRepository({
    this.latency = const Duration(milliseconds: 700),
    this.isSuspended,
    this.onVerified,
  }) {
    // IDs match the demo data in `DemoSeed`, so the demo agent owns listings.
    _seed(
      'cust-1',
      'customer@landora.ng',
      'Adaeze Okafor',
      UserRole.customer,
      state: 'Lagos',
    );
    _seed('agt-2', 'agent@landora.ng', 'Tunde Bakare', UserRole.agent);
    _seed('adm-1', 'admin@landora.ng', 'Landora Admin', UserRole.admin);
  }

  static const demoPassword = 'Password123';
  static const demoVerificationCode = '123456';
  static const suspendedMessage =
      'This account has been suspended. Contact Landora support for help.';

  /// Lets the demo backend refuse suspended accounts, as Supabase Auth
  /// refuses banned users.
  final bool Function(String userId)? isSuspended;

  /// Called when a new account is confirmed, so the demo backend can list it.
  final void Function(AppUser user)? onVerified;

  final Duration latency;
  final _accounts = <String, _Account>{};
  final _controller = StreamController<AppUser?>.broadcast();
  final _recovery = StreamController<void>.broadcast();
  AppUser? _current;
  String? _recoveryEmail;

  void _seed(
    String id,
    String email,
    String name,
    UserRole role, {
    String? state,
  }) {
    _accounts[email] = _Account(
      AppUser(
        id: id,
        email: email,
        fullName: name,
        role: role,
        emailVerified: true,
        state: state,
      ),
      demoPassword,
    );
  }

  Future<void> _delay() => Future<void>.delayed(latency);

  void _setCurrent(AppUser? user) {
    _current = user;
    _controller.add(user);
  }

  @override
  AppUser? get currentUser => _current;

  @override
  Stream<AppUser?> authStateChanges() async* {
    yield _current;
    yield* _controller.stream;
  }

  @override
  Stream<void> get passwordRecoveryEvents => _recovery.stream;

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    await _delay();
    final account = _accounts[email.trim().toLowerCase()];
    if (account == null || account.password != password) {
      throw const AuthFailure(
        'Incorrect email or password.',
        code: 'invalid_credentials',
      );
    }
    if (!account.user.emailVerified) {
      throw const AuthFailure(
        'Please verify your email address before signing in.',
        code: 'email_not_confirmed',
      );
    }
    if (isSuspended?.call(account.user.id) ?? false) {
      throw const AuthFailure(suspendedMessage, code: 'user_banned');
    }
    _setCurrent(account.user);
    return account.user;
  }

  @override
  Future<RegistrationResult> register(RegistrationRequest request) async {
    await _delay();
    final email = request.email.trim().toLowerCase();
    if (_accounts.containsKey(email)) {
      throw const AuthFailure(
        'An account with this email already exists.',
        code: 'user_already_exists',
      );
    }
    _accounts[email] = _Account(
      AppUser(
        id: 'mock-${_accounts.length + 1}',
        email: email,
        fullName: request.fullName.trim(),
        phone: request.phone.trim(),
        role: request.role,
        state: request.state.trim(),
        city: request.city.trim().isEmpty ? null : request.city.trim(),
      ),
      request.password,
    );
    return RegistrationResult(email: email, needsEmailVerification: true);
  }

  @override
  Future<AppUser> verifyEmailCode({
    required String email,
    required String code,
  }) async {
    await _delay();
    final key = email.trim().toLowerCase();
    final account = _accounts[key];
    if (account == null || code.trim() != demoVerificationCode) {
      throw const AuthFailure(
        'That code is invalid or has expired.',
        code: 'otp_expired',
      );
    }
    final verified = account.user.copyWith(emailVerified: true);
    _accounts[key] = _Account(verified, account.password);
    onVerified?.call(verified);
    _setCurrent(verified);
    return verified;
  }

  @override
  Future<void> resendVerificationEmail(String email) => _delay();

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    await _delay();
    // Like Supabase, never reveal whether the address is registered.
    _recoveryEmail = email.trim().toLowerCase();
  }

  /// Demo-only: behaves as if the user tapped the link in the reset email.
  void simulateRecoveryLink() => _recovery.add(null);

  @override
  Future<void> updatePassword(String newPassword) async {
    await _delay();
    final email = _current?.email ?? _recoveryEmail;
    final account = email == null ? null : _accounts[email];
    if (account == null) {
      throw const AuthFailure(
        'Your reset link has expired. Request a new one.',
      );
    }
    _accounts[email!] = _Account(account.user, newPassword);
    _recoveryEmail = null;
  }

  @override
  Future<AppUser> updateProfile({
    required String fullName,
    String? phone,
    String? state,
    String? city,
  }) async {
    await _delay();
    final current = _current;
    if (current == null) {
      throw const AuthFailure('Please sign in again.', code: 'not_signed_in');
    }
    final updated = current.copyWith(
      fullName: fullName.trim(),
      phone: phone?.trim().isEmpty ?? true ? null : phone!.trim(),
      state: state == null ? current.state : _orNull(state),
      city: city == null ? current.city : _orNull(city),
    );
    final account = _accounts[current.email]!;
    _accounts[current.email] = _Account(updated, account.password);
    _setCurrent(updated);
    return updated;
  }

  static String? _orNull(String s) => s.trim().isEmpty ? null : s.trim();

  @override
  Future<void> signOut() async {
    _setCurrent(null);
  }
}

class _Account {
  const _Account(this.user, this.password);
  final AppUser user;
  final String password;
}
