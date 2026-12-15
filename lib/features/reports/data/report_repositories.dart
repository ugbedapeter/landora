import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/failure.dart';
import '../../../core/errors/supabase_errors.dart';
import '../../../shared/data/demo/demo_store.dart';
import '../../../shared/enums/listing_status.dart';
import '../../../shared/enums/notification_type.dart';
import '../../../shared/models/app_user.dart';
import '../../../shared/enums/user_role.dart';
import '../../../shared/models/content_report.dart';
import '../../listings/data/repositories/listing_save_rules.dart';
import '../../listings/domain/entities/listing_input.dart';
import '../domain/report_repository.dart';

const _alreadyReported =
    'You’ve already reported this. The Landora team will look into it.';

/// In-memory reports with the same rules as the database.
class DemoReportRepository implements ReportRepository {
  DemoReportRepository(
    this._store, {
    required AppUser? Function() actor,
    DateTime Function()? clock,
  })
    // ignore: prefer_initializing_formals
    : _actor = actor,
       _clock = clock ?? DateTime.now;

  final DemoStore _store;
  final AppUser? Function() _actor;
  final DateTime Function() _clock;

  AppUser _signedIn() {
    final user = _actor();
    if (user == null) throw const AuthFailure('Sign in to report.');
    if (_store.isSuspended(user.id)) {
      throw const AuthFailure('You don’t have permission to do that.');
    }
    return user;
  }

  AppUser _admin() {
    final user = _signedIn();
    if (!user.isAdmin) {
      throw const AuthFailure('Only Landora administrators can do this.');
    }
    return user;
  }

  @override
  Future<void> submit({
    required ReportTarget target,
    required String subjectId,
    required ReportReason reason,
    String details = '',
  }) async {
    await _store.delay();
    final user = _signedIn();
    final error = ReportRules.validateDetails(reason, details);
    if (error != null) throw ValidationFailure(error);

    String? agentId;
    String? customerId;
    switch (target) {
      case ReportTarget.listing:
        final p = _store.properties[subjectId];
        if (p == null || p.status != ListingStatus.published) {
          throw const NotFoundFailure('This listing can’t be reported.');
        }
        agentId = p.agentId;
      case ReportTarget.agent:
        agentId = subjectId;
      case ReportTarget.customer:
        customerId = subjectId;
        if (customerId != user.id && !_dealtWith(user.id, customerId)) {
          throw const ValidationFailure(
            'You can only report customers you’ve dealt with.',
          );
        }
    }
    if ((agentId ?? customerId) == user.id) {
      throw const ValidationFailure(
        'You can’t report yourself or your own listings.',
      );
    }
    final now = _clock();
    final mine = _store.reports.where((r) => r.reporterId == user.id);
    if (mine.any(
      (r) => r.isOpen && r.target == target && r.subjectId == subjectId,
    )) {
      throw const ValidationFailure(_alreadyReported);
    }
    if (mine
            .where((r) => now.difference(r.createdAt) < const Duration(days: 1))
            .length >=
        10) {
      throw const ValidationFailure(
        'You’ve sent a lot of reports today. Please try again tomorrow.',
      );
    }
    final report = ContentReport(
      id: _store.newId('rpt'),
      reporterId: user.id,
      target: target,
      propertyId: target == ReportTarget.listing ? subjectId : null,
      agentId: agentId,
      customerId: customerId,
      reason: reason,
      details: details.trim(),
      status: ReportStatus.open,
      createdAt: now,
    );
    _store.reports.insert(0, report);
    _applyThreshold(report);
  }

  /// The agent has a conversation or an inspection with the customer.
  bool _dealtWith(String agentId, String customerId) =>
      _store.conversations.any(
        (c) => c.agentId == agentId && c.customerId == customerId,
      ) ||
      _store.inspections.any(
        (i) => i.agentId == agentId && i.customerId == customerId,
      );

  /// Reports about the same listing (or the same person) that still count.
  bool _about(ContentReport r, ReportTarget target, String subjectId) =>
      target == ReportTarget.listing
      ? r.target == ReportTarget.listing && r.propertyId == subjectId
      : r.target != ReportTarget.listing && r.subjectId == subjectId;

  int _liveReporters(ReportTarget target, String subjectId) {
    final since = _store.reportsClearedAt[subjectId];
    return {
      for (final r in _store.reports)
        if (r.counts &&
            _about(r, target, subjectId) &&
            (since == null || r.createdAt.isAfter(since)))
          r.reporterId,
    }.length;
  }

  /// Mirrors apply_report_threshold(): enough different people → taken
  /// down and labelled high risk.
  void _applyThreshold(ContentReport report) {
    final id = report.subjectId;
    if (_store.isHighRisk(id) ||
        _liveReporters(report.target, id) < ReportRules.takedownThreshold) {
      return;
    }
    final now = _clock();
    _store.highRisk[id] = now;
    if (report.target == ReportTarget.listing) {
      _takeDown(id, ReportRules.listingTakedownReason, now);
    } else {
      final account = _store.accounts[id];
      if (account != null && !account.isSuspended) {
        _store.accounts[id] = account.copyWith(suspendedAt: now);
        _store.emit(DemoTable.accounts);
      }
      for (final p in _store.properties.values.toList()) {
        if (p.agentId == id) {
          _takeDown(p.id, ReportRules.accountTakedownReason, now);
        }
      }
      _store.notify(
        id,
        NotificationType.system,
        'Your account has been suspended',
        body: 'Several people reported your account, so it has been suspended while the Landora team reviews it. Contact support if you think this is a mistake.',
      );
    }
  }

  void _takeDown(String propertyId, String reason, DateTime now) {
    final p = _store.properties[propertyId];
    if (p == null ||
        (p.status != ListingStatus.published &&
            p.status != ListingStatus.pendingReview)) {
      return;
    }
    _store.properties[propertyId] = p.copyWith(
      status: ListingStatus.rejected,
      rejectionReason: reason,
      updatedAt: now,
    );
    _store.emit(DemoTable.properties);
    _store.notify(
      p.agentId,
      NotificationType.listing,
      'Changes needed on your listing',
      body: '${p.title}: $reason',
      route: '/agent/listings',
    );
  }

  /// Back on the marketplace if it still passes review, else to draft.
  void _restore(String propertyId, String hiddenFor) {
    final p = _store.properties[propertyId];
    if (p == null ||
        p.status != ListingStatus.rejected ||
        p.rejectionReason != hiddenFor) {
      return;
    }
    var live = true;
    try {
      ensureSubmittable(ListingInput.fromProperty(p));
    } on Failure {
      live = false;
    }
    final now = _clock();
    _store.properties[propertyId] = p.copyWith(
      status: live ? ListingStatus.published : ListingStatus.draft,
      rejectionReason: null,
      publishedAt: live ? now : p.publishedAt,
      updatedAt: now,
    );
    _store.emit(DemoTable.properties);
    if (live) {
      _store.notify(
        p.agentId,
        NotificationType.listing,
        'Your listing is live',
        body: p.title,
        route: '/agent/listings',
      );
    }
  }

  @override
  Future<List<ContentReport>> list({ReportStatus? status}) async {
    await _store.delay();
    _admin();
    return [
      for (final r in _store.reports)
        if (status == null || r.status == status)
          ContentReport(
            id: r.id,
            reporterId: r.reporterId,
            target: r.target,
            propertyId: r.propertyId,
            agentId: r.agentId,
            customerId: r.customerId,
            reason: r.reason,
            details: r.details,
            status: r.status,
            createdAt: r.createdAt,
            reporterName: _store.accounts[r.reporterId]?.fullName,
            agentName: _store.agents[r.agentId]?.fullName,
            customerName: _store.accounts[r.customerId]?.fullName,
            propertyTitle: _store.properties[r.propertyId]?.title,
            resolutionNote: r.resolutionNote,
            resolvedAt: r.resolvedAt,
          ),
    ];
  }

  @override
  Future<void> review(
    String reportId,
    ReportStatus status, {
    String? note,
  }) async {
    await _store.delay();
    _admin();
    if (status == ReportStatus.open) {
      throw const ValidationFailure('Choose resolved or dismissed.');
    }
    final i = _store.reports.indexWhere((r) => r.id == reportId && r.isOpen);
    if (i < 0) {
      throw const NotFoundFailure('This report has already been closed.');
    }
    final r = _store.reports[i];
    final trimmed = note?.trim();
    _store.reports[i] = r.copyWith(
      status: status,
      resolutionNote: (trimmed?.isEmpty ?? true) ? null : trimmed,
      resolvedAt: _clock(),
    );
    _store.notify(
      r.reporterId,
      NotificationType.system,
      'Thanks for your report',
      body: status == ReportStatus.resolved
          ? 'We looked into what you reported and took action.'
          : 'We looked into what you reported and found no breach of our rules.',
    );
  }

  @override
  Future<List<HighRiskItem>> highRisk() async {
    await _store.delay();
    _admin();
    final entries = _store.highRisk.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return [
      for (final e in entries)
        if (_store.properties[e.key] case final p?)
          HighRiskItem(
            target: ReportTarget.listing,
            subjectId: p.id,
            name: p.title,
            flaggedAt: e.value,
            reports: _liveReporters(ReportTarget.listing, p.id),
          )
        else if (_store.accounts[e.key] case final a?)
          HighRiskItem(
            target: a.role == UserRole.agent
                ? ReportTarget.agent
                : ReportTarget.customer,
            subjectId: a.id,
            name: a.fullName,
            flaggedAt: e.value,
            reports: _liveReporters(ReportTarget.agent, a.id),
          ),
    ];
  }

  @override
  Future<void> clearHighRisk(
    ReportTarget target,
    String subjectId, {
    String? note,
  }) async {
    await _store.delay();
    final admin = _admin();
    final isListing = target == ReportTarget.listing;
    final known = isListing
        ? _store.properties.containsKey(subjectId)
        : _store.accounts.containsKey(subjectId);
    if (!known || !_store.isHighRisk(subjectId)) {
      throw NotFoundFailure(
        isListing
            ? 'This listing isn’t marked high risk.'
            : 'This account isn’t marked high risk.',
      );
    }
    final now = _clock();
    _store.highRisk.remove(subjectId);
    _store.reportsClearedAt[subjectId] = now;
    if (isListing) {
      _restore(subjectId, ReportRules.listingTakedownReason);
    } else {
      final account = _store.accounts[subjectId]!;
      _store.accounts[subjectId] = account.copyWith(suspendedAt: null);
      _store.emit(DemoTable.accounts);
      for (final p in _store.properties.values.toList()) {
        if (p.agentId == subjectId && !_store.isHighRisk(p.id)) {
          _restore(p.id, ReportRules.accountTakedownReason);
        }
      }
      _store.notify(
        subjectId,
        NotificationType.system,
        'Your account has been restored',
        body: 'The Landora team reviewed the reports about your account. You can use Landora again.',
      );
    }
    final trimmed = note?.trim() ?? '';
    for (var i = 0; i < _store.reports.length; i++) {
      final r = _store.reports[i];
      if (r.isOpen && _about(r, target, subjectId)) {
        _store.reports[i] = r.copyWith(
          status: ReportStatus.dismissed,
          resolutionNote: trimmed.isEmpty
              ? 'Reviewed after an automatic takedown by ${admin.fullName}.'
              : trimmed,
          resolvedAt: now,
        );
      }
    }
  }
}

class SupabaseReportRepository implements ReportRepository {
  SupabaseReportRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<void> submit({
    required ReportTarget target,
    required String subjectId,
    required ReportReason reason,
    String details = '',
  }) async {
    final error = ReportRules.validateDetails(reason, details);
    if (error != null) throw ValidationFailure(error);
    try {
      await guardSupabase(
        () => _client.from('content_reports').insert({
          'target': target.dbValue,
          switch (target) {
            ReportTarget.listing => 'property_id',
            ReportTarget.agent => 'agent_id',
            ReportTarget.customer => 'customer_id',
          }: subjectId,
          'reason': reason.dbValue,
          'details': details.trim(),
        }),
      );
    } on ValidationFailure catch (e) {
      // The unique index on open reports.
      if (e.message == 'That already exists.') {
        throw const ValidationFailure(_alreadyReported);
      }
      rethrow;
    }
  }

  @override
  Future<List<ContentReport>> list({ReportStatus? status}) => guardSupabase(
    () async {
      var query = _client
          .from('content_reports')
          .select(
            '*, reporter:profiles!content_reports_reporter_id_fkey(full_name), '
            'customer:profiles!content_reports_customer_id_fkey(full_name), '
            'agent:agent_profiles(full_name), property:properties(title)',
          );
      if (status != null) query = query.eq('status', status.dbValue);
      final rows = await query.order('created_at', ascending: false).limit(200);
      return [for (final r in rows) ContentReport.fromJson(r)];
    },
  );

  @override
  Future<void> review(String reportId, ReportStatus status, {String? note}) =>
      guardSupabase(
        () => _client.rpc<void>(
          'admin_review_report',
          params: {
            'p_report_id': reportId,
            'p_status': status.dbValue,
            'p_note': note,
          },
        ),
      );

  @override
  Future<List<HighRiskItem>> highRisk() => guardSupabase(() async {
    final rows = await _client.rpc<List<dynamic>>('admin_high_risk');
    return [
      for (final r in rows) HighRiskItem.fromJson(r as Map<String, dynamic>),
    ];
  });

  @override
  Future<void> clearHighRisk(
    ReportTarget target,
    String subjectId, {
    String? note,
  }) => guardSupabase(
    () => _client.rpc<void>(
      'admin_clear_high_risk',
      params: {
        'p_target': target.dbValue,
        'p_subject': subjectId,
        'p_note': note,
      },
    ),
  );
}
