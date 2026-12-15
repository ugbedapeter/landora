import 'package:flutter_test/flutter_test.dart';
import 'package:landora/core/utils/validators.dart';

void main() {
  group('Validators.email', () {
    test('accepts valid addresses', () {
      expect(Validators.email('ada@landora.ng'), isNull);
      expect(Validators.email('  tunde.b+homes@gmail.com '), isNull);
    });
    test('rejects empty and malformed', () {
      expect(Validators.email(''), 'Email is required');
      expect(Validators.email('ada@'), isNotNull);
      expect(Validators.email('ada.landora.ng'), isNotNull);
      expect(Validators.email('ada@landora'), isNotNull);
    });
  });

  group('Validators.nigerianPhone', () {
    test('accepts local and international formats', () {
      expect(Validators.nigerianPhone('08031234567'), isNull);
      expect(Validators.nigerianPhone('0803 123 4567'), isNull);
      expect(Validators.nigerianPhone('+2348031234567'), isNull);
      expect(Validators.nigerianPhone('2349061234567'), isNull);
      expect(Validators.nigerianPhone('07012345678'), isNull);
    });
    test('rejects invalid numbers', () {
      expect(Validators.nigerianPhone(''), isNotNull);
      expect(Validators.nigerianPhone('12345'), isNotNull);
      expect(Validators.nigerianPhone('0603123456'), isNotNull);
      expect(Validators.nigerianPhone('+447911123456'), isNotNull);
    });
  });

  group('Validators.newPassword', () {
    test('requires 8+ chars with letters and digits', () {
      expect(Validators.newPassword('Password123'), isNull);
      expect(Validators.newPassword('short1'), 'Use at least 8 characters');
      expect(Validators.newPassword('onlyletters'), isNotNull);
      expect(Validators.newPassword('12345678'), isNotNull);
    });
  });

  test('confirmPassword compares against the current original value', () {
    var original = 'Password123';
    final validate = Validators.confirmPassword(() => original);
    expect(validate('Password123'), isNull);
    expect(validate('Password124'), 'Passwords do not match');
    original = 'Changed123';
    expect(validate('Changed123'), isNull);
  });

  test('fullName requires first and last name', () {
    expect(Validators.fullName('Adaeze Okafor'), isNull);
    expect(Validators.fullName('Adaeze'), isNotNull);
    expect(Validators.fullName('  '), 'Full name is required');
  });
}
