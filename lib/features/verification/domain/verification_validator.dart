import '../../../core/utils/validators.dart';
import '../../../shared/enums/verification_enums.dart';
import '../../../shared/models/verification.dart';

/// Rules for the agent verification application.
abstract final class VerificationValidator {
  static final _nin = RegExp(r'^\d{11}$');
  static final _idNumber = RegExp(r'^[A-Za-z0-9\-/ ]{5,20}$');
  static final _cac = RegExp(
    r'^(RC|BN|IT|LP)?\s?-?\d{4,8}$',
    caseSensitive: false,
  );

  static String? legalName(String? v) => Validators.fullName(v);

  static String? phone(String? v) => Validators.nigerianPhone(v);

  static String? idKind(IdDocumentKind? v) =>
      v == null ? 'Choose an ID type' : null;

  static String? idNumber(String? v, IdDocumentKind? kind) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return 'Enter your ID number';
    if (kind == IdDocumentKind.nin && !_nin.hasMatch(value)) {
      return 'A NIN is 11 digits';
    }
    if (!_idNumber.hasMatch(value)) return 'Enter a valid ID number';
    return null;
  }

  static String? officeAddress(String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return 'Enter your office or business address';
    if (value.length < 10) return 'Enter a fuller address';
    return null;
  }

  /// Optional; validated only when provided.
  static String? cacNumber(String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return null;
    return _cac.hasMatch(value)
        ? null
        : 'Use the format RC1234567 or BN1234567';
  }

  /// Everything required before submission, as user-facing messages.
  static List<String> submitErrors(VerificationApplication a) => [
    if (a.planId == null) 'Choose a subscription plan',
    ?legalName(a.legalName),
    ?phone(a.phone),
    ?idKind(a.idKind),
    ?idNumber(a.idNumber, a.idKind),
    ?officeAddress(a.officeAddress),
    if (a.state == null) 'Choose the state you operate in',
    ?cacNumber(a.cacNumber),
    for (final t in VerificationDocumentType.values)
      if (t.required && a.documentOf(t) == null)
        'Upload your ${t.label.toLowerCase()}',
  ];
}
