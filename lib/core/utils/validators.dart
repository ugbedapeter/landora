/// Form field validators. Each returns `null` when valid, or a user-facing
/// message when not — matching [FormField.validator].
abstract final class Validators {
  static final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  /// Nigerian mobile numbers: 0803..., +234803..., 234803...
  static final _ngPhonePattern = RegExp(r'^(?:\+?234|0)[789][01]\d{8}$');

  static String? required(String? value, {String field = 'This field'}) =>
      (value == null || value.trim().isEmpty) ? '$field is required' : null;

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) return 'Email is required';
    if (!_emailPattern.hasMatch(value.trim())) {
      return 'Enter a valid email address';
    }
    return null;
  }

  static String? fullName(String? value) {
    if (value == null || value.trim().isEmpty) return 'Full name is required';
    if (value.trim().split(RegExp(r'\s+')).length < 2) {
      return 'Enter your first and last name';
    }
    return null;
  }

  static String? nigerianPhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Phone number is required';
    }
    final digits = value.replaceAll(RegExp(r'[\s-]'), '');
    if (!_ngPhonePattern.hasMatch(digits)) {
      return 'Enter a valid Nigerian phone number';
    }
    return null;
  }

  /// Sign-in only checks presence; strength rules apply at registration.
  static String? loginPassword(String? value) =>
      (value == null || value.isEmpty) ? 'Password is required' : null;

  static String? newPassword(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (value.length < 8) return 'Use at least 8 characters';
    if (!value.contains(RegExp(r'[A-Za-z]')) ||
        !value.contains(RegExp(r'\d'))) {
      return 'Include at least one letter and one number';
    }
    return null;
  }

  static String? Function(String?) confirmPassword(
    String Function() original,
  ) => (value) {
    if (value == null || value.isEmpty) return 'Confirm your password';
    if (value != original()) return 'Passwords do not match';
    return null;
  };
}
