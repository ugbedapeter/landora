import '../../../shared/models/content_report.dart';

/// Reports about listings, agents and customers (`content_reports` table).
///
/// Anyone signed in may file one; row-level security shows reporters only
/// their own, and only administrators may list and close them all.
///
/// When [ReportRules.takedownThreshold] different people have reported the
/// same thing, the backend takes it down and labels it high risk: a
/// listing is hidden, an account is suspended. Only admins clear the label.
abstract interface class ReportRepository {
  /// Files a report about [subjectId]: a listing's id, an agent's id or a
  /// customer's id, depending on [target].
  Future<void> submit({
    required ReportTarget target,
    required String subjectId,
    required ReportReason reason,
    String details = '',
  });

  /// Admin: reports, newest first, optionally only those in [status].
  Future<List<ContentReport>> list({ReportStatus? status});

  /// Admin: closes an open report as resolved or dismissed.
  Future<void> review(String reportId, ReportStatus status, {String? note});

  /// Admin: everything labelled high risk, newest first.
  Future<List<HighRiskItem>> highRisk();

  /// Admin: removes the high-risk label after review. Puts back what the
  /// takedown hid, lifts the suspension and closes the open reports.
  Future<void> clearHighRisk(
    ReportTarget target,
    String subjectId, {
    String? note,
  });
}
