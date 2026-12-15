import 'package:flutter_test/flutter_test.dart';
import 'package:landora/core/errors/failure.dart';
import 'package:landora/features/authentication/data/repositories/mock_auth_repository.dart';
import 'package:landora/features/authentication/domain/entities/registration_request.dart';
import 'package:landora/shared/enums/user_role.dart';

void main() {
  late MockAuthRepository repo;
  setUp(() => repo = MockAuthRepository(latency: Duration.zero));

  RegistrationRequest request({
    UserRole role = UserRole.customer,
    String email = 'new@landora.ng',
  }) => RegistrationRequest(
    fullName: 'Ngozi Eze',
    email: email,
    phone: '08031234567',
    password: 'Password123',
    role: role,
    state: 'Rivers',
    city: 'Port Harcourt',
  );

  test('only customer and agent are public registration roles', () {
    expect(UserRole.publicRegistrationRoles, [
      UserRole.customer,
      UserRole.agent,
    ]);
    expect(UserRole.admin.isPublicRegistrationRole, isFalse);
  });

  test('an admin registration request cannot be constructed', () {
    expect(
      () => request(role: UserRole.admin),
      throwsA(isA<ValidationFailure>()),
    );
  });

  test('registration needs a state and stores the location', () async {
    expect(
      () => RegistrationRequest(
        fullName: 'Ngozi Eze',
        email: 'x@landora.ng',
        phone: '08031234567',
        password: 'Password123',
        role: UserRole.customer,
        state: ' ',
        city: '',
      ),
      throwsA(isA<ValidationFailure>()),
    );
    final meta = request().toMetadata();
    expect(meta['state'], 'Rivers');
    expect(meta['city'], 'Port Harcourt');

    await repo.register(request());
    final user = await repo.verifyEmailCode(
      email: 'new@landora.ng',
      code: MockAuthRepository.demoVerificationCode,
    );
    expect(user.locationLabel, 'Port Harcourt, Rivers');
  });

  test('registration metadata carries the requested public role', () {
    expect(request(role: UserRole.agent).toMetadata()['role'], 'agent');
  });

  test('sign-in succeeds with demo credentials and emits the user', () async {
    final emitted = repo.authStateChanges().take(2).toList();
    final user = await repo.signIn(
      email: 'customer@landora.ng',
      password: MockAuthRepository.demoPassword,
    );
    expect(user.role, UserRole.customer);
    expect(repo.currentUser, user);
    expect((await emitted).last, user);
  });

  test('wrong password fails with a friendly message', () async {
    await expectLater(
      repo.signIn(email: 'customer@landora.ng', password: 'nope'),
      throwsA(
        isA<AuthFailure>().having((f) => f.code, 'code', 'invalid_credentials'),
      ),
    );
  });

  test('new accounts must verify email before signing in', () async {
    final result = await repo.register(request(role: UserRole.agent));
    expect(result.needsEmailVerification, isTrue);

    await expectLater(
      repo.signIn(email: 'new@landora.ng', password: 'Password123'),
      throwsA(
        isA<AuthFailure>().having((f) => f.code, 'code', 'email_not_confirmed'),
      ),
    );

    await expectLater(
      repo.verifyEmailCode(email: 'new@landora.ng', code: '000000'),
      throwsA(isA<AuthFailure>()),
    );

    final verified = await repo.verifyEmailCode(
      email: 'new@landora.ng',
      code: MockAuthRepository.demoVerificationCode,
    );
    expect(verified.emailVerified, isTrue);
    expect(verified.role, UserRole.agent);
    expect(repo.currentUser, verified);
  });

  test('duplicate email registration is rejected', () async {
    await expectLater(
      repo.register(request(email: 'customer@landora.ng')),
      throwsA(isA<AuthFailure>()),
    );
  });

  test('password reset updates the password', () async {
    await repo.sendPasswordResetEmail('customer@landora.ng');
    await repo.updatePassword('NewPass456');
    final user = await repo.signIn(
      email: 'customer@landora.ng',
      password: 'NewPass456',
    );
    expect(user.email, 'customer@landora.ng');
  });

  test('sign out clears the current user', () async {
    await repo.signIn(
      email: 'agent@landora.ng',
      password: MockAuthRepository.demoPassword,
    );
    await repo.signOut();
    expect(repo.currentUser, isNull);
  });
}
