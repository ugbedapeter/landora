import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../../core/errors/failure.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/models/app_user.dart';
import '../../domain/entities/registration_request.dart';
import '../../domain/repositories/auth_repository.dart';

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client, {required this.redirectUrl});

  final sb.SupabaseClient _client;

  /// Mobile deep link that verification and reset emails return to.
  final String redirectUrl;

  sb.GoTrueClient get _auth => _client.auth;

  /// Web returns to the current origin; mobile uses the app deep link.
  String get _emailRedirect => kIsWeb ? Uri.base.origin : redirectUrl;

  @override
  AppUser? get currentUser => _mapUser(_auth.currentUser);

  @override
  Stream<AppUser?> authStateChanges() async* {
    yield currentUser;
    yield* _auth.onAuthStateChange.map((s) => _mapUser(s.session?.user));
  }

  @override
  Stream<void> get passwordRecoveryEvents => _auth.onAuthStateChange
      .where((s) => s.event == sb.AuthChangeEvent.passwordRecovery)
      .map((_) {});

  @override
  Future<AppUser> signIn({required String email, required String password}) =>
      _guard(() async {
        final res = await _auth.signInWithPassword(
          email: email.trim(),
          password: password,
        );
        return _mapUser(res.user)!;
      });

  @override
  Future<RegistrationResult> register(RegistrationRequest request) =>
      _guard(() async {
        final res = await _auth.signUp(
          email: request.email.trim(),
          password: request.password,
          data: request.toMetadata(),
          emailRedirectTo: _emailRedirect,
        );
        return RegistrationResult(
          email: request.email.trim(),
          needsEmailVerification: res.session == null,
        );
      });

  @override
  Future<AppUser> verifyEmailCode({
    required String email,
    required String code,
  }) => _guard(() async {
    final res = await _auth.verifyOTP(
      type: sb.OtpType.signup,
      email: email.trim(),
      token: code.trim(),
    );
    final user = _mapUser(res.user);
    if (user == null) {
      throw const AuthFailure('Verification failed. Request a new code.');
    }
    return user;
  });

  @override
  Future<void> resendVerificationEmail(String email) => _guard(
    () => _auth.resend(
      type: sb.OtpType.signup,
      email: email.trim(),
      emailRedirectTo: _emailRedirect,
    ),
  );

  @override
  Future<void> sendPasswordResetEmail(String email) => _guard(
    () => _auth.resetPasswordForEmail(email.trim(), redirectTo: _emailRedirect),
  );

  @override
  Future<void> updatePassword(String newPassword) =>
      _guard(() => _auth.updateUser(sb.UserAttributes(password: newPassword)));

  @override
  Future<AppUser> updateProfile({
    required String fullName,
    String? phone,
    String? state,
    String? city,
  }) => _guard(() async {
    final trimmedPhone = phone?.trim();
    final fields = {
      'full_name': fullName.trim(),
      'phone': trimmedPhone,
      'state': ?state?.trim(),
      'city': ?city?.trim(),
    };
    final res = await _auth.updateUser(sb.UserAttributes(data: fields));
    final user = res.user;
    if (user == null) {
      throw const AuthFailure('Please sign in again.', code: 'not_signed_in');
    }
    // Mirror to the profiles table (RLS: own row; role column is
    // protected by a trigger).
    await _client.from('profiles').update(fields).eq('id', user.id);
    return _mapUser(user)!;
  });

  @override
  Future<void> signOut() => _guard(() => _auth.signOut());

  /// Maps a Supabase user to the domain model.
  ///
  /// Security: `user_metadata` is writable by the user, so an `admin` role
  /// found there is ignored. Admin is only honoured from `app_metadata`,
  /// which can only be set with the service role (server-side).
  static AppUser? _mapUser(sb.User? user) {
    if (user == null) return null;
    final meta = user.userMetadata ?? const <String, dynamic>{};
    final appRole = user.appMetadata['role'] as String?;
    var role = UserRole.fromName(appRole ?? meta['role'] as String?);
    if (role == UserRole.admin && appRole != UserRole.admin.name) {
      role = UserRole.customer;
    }
    return AppUser(
      id: user.id,
      email: user.email ?? '',
      fullName: (meta['full_name'] as String?)?.trim().isNotEmpty == true
          ? meta['full_name'] as String
          : (user.email ?? 'Landora user').split('@').first,
      role: role,
      emailVerified: user.emailConfirmedAt != null,
      phone: meta['phone'] as String? ?? user.phone,
      avatarUrl: meta['avatar_url'] as String?,
      state: _nonEmpty(meta['state']),
      city: _nonEmpty(meta['city']),
    );
  }

  static String? _nonEmpty(Object? v) {
    final s = (v as String?)?.trim();
    return s == null || s.isEmpty ? null : s;
  }

  static Future<T> _guard<T>(Future<T> Function() body) async {
    try {
      return await body();
    } on sb.AuthRetryableFetchException {
      throw const NetworkFailure();
    } on sb.AuthException catch (e) {
      throw _mapAuthException(e);
    } on Failure {
      rethrow;
    } catch (_) {
      throw const UnexpectedFailure();
    }
  }

  static AuthFailure _mapAuthException(sb.AuthException e) {
    final message = switch (e.code) {
      'invalid_credentials' => 'Incorrect email or password.',
      'email_not_confirmed' =>
        'Please verify your email address before signing in.',
      'user_already_exists' ||
      'email_exists' => 'An account with this email already exists.',
      'weak_password' => 'That password is too weak. Try a longer one.',
      'otp_expired' => 'That code has expired. Request a new one.',
      'over_email_send_rate_limit' || 'over_request_rate_limit' =>
        'Too many attempts. Please wait a moment and try again.',
      'same_password' => 'Choose a password you haven’t used before.',
      'user_banned' =>
        'This account has been suspended. Contact Landora support for help.',
      _ => e.message,
    };
    return AuthFailure(message, code: e.code);
  }
}
