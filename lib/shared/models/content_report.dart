/// What a report is about.
enum ReportTarget {
  listing('listing', 'Listing'),
  agent('agent', 'Agent'),
  customer('customer', 'Customer');

  const ReportTarget(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static ReportTarget fromDb(String v) =>
      values.firstWhere((t) => t.dbValue == v, orElse: () => listing);
}

/// Why something was reported. Values match the database check constraint.
enum ReportReason {
  scam('scam', 'Scam or fraud', 'Asked for money upfront, fake documents…'),
  misleading(
    'misleading',
    'Misleading details or photos',
    'The property doesn’t match what’s shown.',
  ),
  wrongPrice('wrong_price', 'Wrong price', 'The real price is different.'),
  unavailable(
    'unavailable',
    'No longer available',
    'Already let or sold, but still listed.',
  ),
  duplicate(
    'duplicate',
    'Duplicate listing',
    'The same property listed again.',
  ),
  impersonation(
    'impersonation',
    'Pretending to be someone else',
    'Not the person or agency they claim to be.',
  ),
  abusive('abusive', 'Rude or abusive', 'Harassment, threats or insults.'),
  unresponsive(
    'unresponsive',
    'Missed inspections or no reply',
    'Didn’t show up or stopped responding.',
  ),
  inappropriate(
    'inappropriate',
    'Offensive or inappropriate',
    'Content that shouldn’t be on Landora.',
  ),
  other('other', 'Something else', 'Tell us what happened.');

  const ReportReason(this.dbValue, this.label, this.hint);
  final String dbValue;
  final String label;
  final String hint;

  /// Reasons offered for each kind of report, most common first.
  static List<ReportReason> forTarget(ReportTarget target) => switch (target) {
    ReportTarget.listing => const [
      scam,
      misleading,
      wrongPrice,
      unavailable,
      duplicate,
      inappropriate,
      other,
    ],
    ReportTarget.agent => const [
      scam,
      impersonation,
      abusive,
      unresponsive,
      inappropriate,
      other,
    ],
    ReportTarget.customer => const [
      scam,
      abusive,
      unresponsive,
      impersonation,
      inappropriate,
      other,
    ],
  };

  /// "Something else" needs an explanation.
  bool get needsDetails => this == other;

  static ReportReason fromDb(String v) =>
      values.firstWhere((r) => r.dbValue == v, orElse: () => other);
}

enum ReportStatus {
  open('open', 'Open'),
  resolved('resolved', 'Action taken'),
  dismissed('dismissed', 'Dismissed');

  const ReportStatus(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static ReportStatus fromDb(String v) =>
      values.firstWhere((s) => s.dbValue == v, orElse: () => open);
}

/// Limits shared by the form and the backend.
abstract final class ReportRules {
  static const maxDetails = 1000;
  static const minOtherDetails = 10;

  /// Different people whose reports take a listing down, or suspend an
  /// account, and label it high risk until an admin reviews it.
  /// Dismissed reports don't count.
  static const takedownThreshold = 5;

  /// Shown to the agent on a listing the reports took down.
  static const listingTakedownReason =
      'Taken down after repeated reports. The Landora team is reviewing it.';

  /// Shown on a banned agent's listings.
  static const accountTakedownReason =
      'Hidden while your account is reviewed after repeated reports.';

  static const highRiskListingError =
      'This listing was taken down after repeated reports. Contact Landora support to have it reviewed.';

  /// Null when [details] are acceptable for [reason].
  static String? validateDetails(ReportReason? reason, String details) {
    final text = details.trim();
    if (text.length > maxDetails) {
      return 'Keep it under $maxDetails characters.';
    }
    if (reason != null &&
        reason.needsDetails &&
        text.length < minOtherDetails) {
      return 'Tell us a little more (at least $minOtherDetails characters).';
    }
    return null;
  }
}

/// A user's report about a listing, an agent or a customer, for the
/// Landora team.
class ContentReport {
  const ContentReport({
    required this.id,
    required this.reporterId,
    required this.target,
    required this.reason,
    required this.status,
    required this.createdAt,
    this.propertyId,
    this.agentId,
    this.customerId,
    this.details = '',
    this.reporterName,
    this.agentName,
    this.customerName,
    this.propertyTitle,
    this.resolutionNote,
    this.resolvedAt,
  });

  final String id;
  final String reporterId;
  final ReportTarget target;
  final String? propertyId;

  /// The agent reported, or whose listing was reported.
  final String? agentId;

  /// The customer reported (customer reports only).
  final String? customerId;
  final ReportReason reason;
  final String details;
  final ReportStatus status;
  final DateTime createdAt;

  /// Joined in for the admin queue.
  final String? reporterName;
  final String? agentName;
  final String? customerName;
  final String? propertyTitle;

  final String? resolutionNote;
  final DateTime? resolvedAt;

  bool get isOpen => status == ReportStatus.open;

  /// The listing, agent or customer reported.
  String get subjectId => switch (target) {
    ReportTarget.listing => propertyId!,
    ReportTarget.agent => agentId!,
    ReportTarget.customer => customerId!,
  };

  /// What was reported, in words.
  String get subject => switch (target) {
    ReportTarget.listing => propertyTitle ?? 'A listing',
    ReportTarget.agent => agentName ?? 'An agent',
    ReportTarget.customer => customerName ?? 'A customer',
  };

  /// Whether this report counts towards an automatic takedown.
  bool get counts => status != ReportStatus.dismissed;

  ContentReport copyWith({
    ReportStatus? status,
    String? resolutionNote,
    DateTime? resolvedAt,
    String? reporterName,
    String? agentName,
    String? customerName,
    String? propertyTitle,
  }) => ContentReport(
    id: id,
    reporterId: reporterId,
    target: target,
    propertyId: propertyId,
    agentId: agentId,
    customerId: customerId,
    reason: reason,
    details: details,
    status: status ?? this.status,
    createdAt: createdAt,
    reporterName: reporterName ?? this.reporterName,
    agentName: agentName ?? this.agentName,
    customerName: customerName ?? this.customerName,
    propertyTitle: propertyTitle ?? this.propertyTitle,
    resolutionNote: resolutionNote ?? this.resolutionNote,
    resolvedAt: resolvedAt ?? this.resolvedAt,
  );

  factory ContentReport.fromJson(Map<String, dynamic> json) {
    String? nested(String key, String field) =>
        (json[key] as Map<String, dynamic>?)?[field] as String?;
    return ContentReport(
      id: json['id'] as String,
      reporterId: json['reporter_id'] as String,
      target: ReportTarget.fromDb(json['target'] as String),
      propertyId: json['property_id'] as String?,
      agentId: json['agent_id'] as String?,
      customerId: json['customer_id'] as String?,
      reason: ReportReason.fromDb(json['reason'] as String),
      details: json['details'] as String? ?? '',
      status: ReportStatus.fromDb(json['status'] as String),
      createdAt: DateTime.parse(json['created_at'] as String),
      reporterName: nested('reporter', 'full_name'),
      agentName: nested('agent', 'full_name'),
      customerName: nested('customer', 'full_name'),
      propertyTitle: nested('property', 'title'),
      resolutionNote: json['resolution_note'] as String?,
      resolvedAt: json['resolved_at'] == null
          ? null
          : DateTime.parse(json['resolved_at'] as String),
    );
  }
}

/// A listing or account taken down after repeated reports, waiting for an
/// admin to review it.
class HighRiskItem {
  const HighRiskItem({
    required this.target,
    required this.subjectId,
    required this.name,
    required this.flaggedAt,
    required this.reports,
  });

  /// [ReportTarget.listing], or the account's kind (agent or customer).
  final ReportTarget target;
  final String subjectId;
  final String name;
  final DateTime flaggedAt;

  /// Different people whose reports still count.
  final int reports;

  factory HighRiskItem.fromJson(Map<String, dynamic> json) => HighRiskItem(
    target: ReportTarget.fromDb(json['target'] as String),
    subjectId: json['subject_id'] as String,
    name: json['name'] as String? ?? '',
    flaggedAt: DateTime.parse(json['flagged_at'] as String),
    reports: (json['reports'] as num?)?.toInt() ?? 0,
  );
}
