import 'package:json_annotation/json_annotation.dart';

/// Lifecycle of an agent verification application. Only an administrator
/// can move an application to [approved] or [rejected].
enum VerificationStatus {
  @JsonValue('not_started')
  notStarted('Not started'),
  @JsonValue('draft')
  draft('In progress'),
  @JsonValue('submitted')
  submitted('Submitted'),
  @JsonValue('under_review')
  underReview('Under review'),
  @JsonValue('approved')
  approved('Approved'),
  @JsonValue('rejected')
  rejected('Changes requested');

  const VerificationStatus(this.label);
  final String label;

  bool get isAwaitingAdmin => this == submitted || this == underReview;
  bool get canEdit => this == notStarted || this == draft || this == rejected;
}

enum SubscriptionStatus {
  @JsonValue('none')
  none('No subscription'),
  @JsonValue('pending_payment')
  pendingPayment('Awaiting payment'),
  @JsonValue('active')
  active('Active'),
  @JsonValue('expired')
  expired('Expired'),
  @JsonValue('cancelled')
  cancelled('Cancelled');

  const SubscriptionStatus(this.label);

  /// Awaiting payment or paid: the agent keeps the verified badge.
  bool get isOpen => this == pendingPayment || this == active;
  final String label;
}

enum VerificationDocumentType {
  @JsonValue('passport_photo')
  passportPhoto('Passport photograph', required: true),
  @JsonValue('government_id')
  governmentId('Government-issued ID', required: true),
  @JsonValue('proof_of_address')
  proofOfAddress('Proof of address', required: true),
  @JsonValue('cac_certificate')
  cacCertificate('CAC certificate'),
  @JsonValue('professional_membership')
  professionalMembership('Professional membership (e.g. NIESV)');

  const VerificationDocumentType(this.label, {this.required = false});
  final String label;
  final bool required;

  /// A photo of the agent's face (image only), shown to reviewers next to
  /// their ID.
  bool get isPhoto => this == passportPhoto;

  /// Value stored in the database (matches the `@JsonValue`).
  String get dbValue => switch (this) {
    passportPhoto => 'passport_photo',
    governmentId => 'government_id',
    proofOfAddress => 'proof_of_address',
    cacCertificate => 'cac_certificate',
    professionalMembership => 'professional_membership',
  };
}

enum IdDocumentKind {
  @JsonValue('nin')
  nin('National Identification Number (NIN)'),
  @JsonValue('passport')
  passport('International passport'),
  @JsonValue('drivers_licence')
  driversLicence('Driver’s licence'),
  @JsonValue('voters_card')
  votersCard('Voter’s card');

  const IdDocumentKind(this.label);
  final String label;

  /// Value stored in the database (matches the `@JsonValue`).
  String get dbValue => switch (this) {
    nin => 'nin',
    passport => 'passport',
    driversLicence => 'drivers_licence',
    votersCard => 'voters_card',
  };
}
