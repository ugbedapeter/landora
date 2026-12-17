import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/failure.dart';
import '../../../core/errors/supabase_errors.dart';
import '../../../core/services/memory_image_store.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/data/demo/demo_store.dart';
import '../../../shared/data/demo/demo_subscriptions.dart';
import '../../../shared/enums/listing_status.dart';
import '../../../shared/enums/notification_type.dart';
import '../../../shared/enums/user_role.dart';
import '../../../shared/enums/verification_enums.dart';
import '../../../shared/models/advertisement.dart';
import '../../../shared/models/agent_profile.dart';
import '../../../shared/models/app_user.dart';
import '../../../shared/models/platform_settings.dart';
import '../../../shared/models/paid_placement.dart';
import '../../../shared/models/property.dart';
import '../../../shared/models/user_account.dart';
import '../../../shared/models/verification.dart';
import '../../properties/data/repositories/supabase_property_repository.dart';
import '../domain/admin_entities.dart';
import '../domain/admin_repository.dart';

bool _matches(String query, Iterable<String?> fields) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return true;
  return fields.any((f) => (f ?? '').toLowerCase().contains(q));
}

void _checkSettings(PlatformSettings s) {
  final errors = [
    if (s.supportEmail.trim().isNotEmpty) ?Validators.email(s.supportEmail),
    if (s.supportPhone.trim().isNotEmpty)
      ?Validators.nigerianPhone(s.supportPhone),
    ?AdminValidator.announcement(s.announcement),
    for (final price in [
      s.featuredPricePerWeek,
      s.promotedPricePerWeek,
      s.adPricePerWeek,
    ])
      ?AdminValidator.planPrice('$price'),
  ];
  if (errors.isNotEmpty) throw ValidationFailure(errors.first);
}

void _checkPlan(SubscriptionPlan p) {
  final error =
      AdminValidator.planName(p.name) ??
      AdminValidator.planPrice('${p.monthlyPrice}') ??
      AdminValidator.planPeriod(p.periodMonths);
  if (error != null) throw ValidationFailure(error);
}

/// Demo implementation. It checks the signed-in user is an admin on every
/// call, standing in for the database's checks.
class DemoAdminRepository implements AdminRepository {
  DemoAdminRepository(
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

  Future<AppUser> _admin() async {
    await _store.delay();
    final user = _actor();
    if (user == null || !user.isAdmin || _store.isSuspended(user.id)) {
      throw const AuthFailure('Only Landora administrators can do this.');
    }
    return user;
  }

  Property _property(String id) {
    final p = _store.properties[id];
    if (p == null) throw const NotFoundFailure();
    return p;
  }

  Property _saveProperty(Property p) {
    _store.properties[p.id] = p.copyWith(updatedAt: _clock());
    _store.emit(DemoTable.properties);
    return _store.withAgentFlag(_store.properties[p.id]!);
  }

  @override
  Future<AdminTaskCounts> taskCounts() async {
    await _admin();
    bool open(PaidRequestStatus s) => s == PaidRequestStatus.pendingReview;
    return AdminTaskCounts(
      listingsToReview: _store.properties.values
          .where((p) => p.status == ListingStatus.pendingReview)
          .length,
      applicationsToReview: _store.applications.values
          .where((a) => a.status.isAwaitingAdmin)
          .length,
      paidRequestsToReview:
          _store.promotions.where((p) => open(p.status)).length +
          _store.adApplications.where((a) => open(a.status)).length,
      reportsToReview: _store.reports.where((r) => r.isOpen).length,
    );
  }

  @override
  Future<AdminStats> stats() async {
    await _admin();
    final accounts = _store.accounts.values;
    final props = _store.properties.values;
    final recent = <AdminActivity>[
      for (final a in accounts)
        if (a.role != UserRole.admin)
          AdminActivity(
            kind: AdminActivityKind.signup,
            at: a.createdAt,
            title: '${a.fullName} joined as ${a.role.label.toLowerCase()}',
            subtitle: a.email,
          ),
      for (final p in props)
        if (p.status == ListingStatus.pendingReview)
          AdminActivity(
            kind: AdminActivityKind.listingSubmitted,
            at: p.updatedAt ?? p.createdAt,
            title: 'Listing submitted for review',
            subtitle: p.title,
          ),
      for (final a in _store.applications.values)
        if (a.submittedAt != null)
          AdminActivity(
            kind: AdminActivityKind.verificationSubmitted,
            at: a.submittedAt!,
            title: 'Verification application from ${a.legalName}',
            subtitle: a.status.label,
          ),
      for (final s in _store.subscriptions.values)
        if (s.createdAt != null)
          AdminActivity(
            kind: AdminActivityKind.subscriptionCreated,
            at: s.createdAt!,
            title:
                'Subscription opened for ${_store.agents[s.agentId]?.fullName ?? 'an agent'}',
            subtitle: s.status.label,
          ),
    ]..sort((a, b) => b.at.compareTo(a.at));
    final subs = _store.subscriptions.values;
    return AdminStats(
      totalUsers: accounts.length,
      customers: accounts.where((a) => a.role == UserRole.customer).length,
      agents: accounts.where((a) => a.role == UserRole.agent).length,
      verifiedAgents: _store.agents.values.where((a) => a.isVerified).length,
      suspendedUsers: accounts.where((a) => a.isSuspended).length,
      totalProperties: props.length,
      publishedProperties: props
          .where((p) => p.status == ListingStatus.published)
          .length,
      pendingProperties: props
          .where((p) => p.status == ListingStatus.pendingReview)
          .length,
      pendingVerifications: _store.applications.values
          .where((a) => a.status.isAwaitingAdmin)
          .length,
      activeSubscriptions: subs
          .where((s) => s.status == SubscriptionStatus.active)
          .length,
      awaitingPayment: subs
          .where((s) => s.status == SubscriptionStatus.pendingPayment)
          .length,
      recent: recent.take(10).toList(),
    );
  }

  @override
  Future<AdminReports> reports() async {
    await _admin();
    final now = _clock();
    final months = [
      for (var i = 5; i >= 0; i--) DateTime(now.year, now.month - i),
    ];
    bool inMonth(DateTime t, DateTime m) =>
        t.year == m.year && t.month == m.month;
    final accounts = _store.accounts.values;
    final props = _store.properties.values;
    final byState = <String, int>{};
    for (final p in props.where((p) => p.status == ListingStatus.published)) {
      byState[p.state] = (byState[p.state] ?? 0) + 1;
    }
    final agents =
        [
          for (final a in _store.agents.values)
            AgentActivity(
              agentId: a.id,
              name: a.fullName,
              isVerified: a.isVerified,
              listings: props.where((p) => p.agentId == a.id).length,
              published: props
                  .where(
                    (p) =>
                        p.agentId == a.id &&
                        p.status == ListingStatus.published,
                  )
                  .length,
              conversations: _store.conversations
                  .where((c) => c.agentId == a.id)
                  .length,
              inspections: _store.inspections
                  .where((i) => i.agentId == a.id)
                  .length,
            ),
        ]..sort(
          (a, b) => (b.listings + b.conversations + b.inspections).compareTo(
            a.listings + a.conversations + a.inspections,
          ),
        );
    return AdminReports(
      growth: [
        for (final m in months)
          GrowthPoint(
            month: m,
            customers: accounts
                .where(
                  (a) => a.role == UserRole.customer && inMonth(a.createdAt, m),
                )
                .length,
            agents: accounts
                .where(
                  (a) => a.role == UserRole.agent && inMonth(a.createdAt, m),
                )
                .length,
            listings: props.where((p) => inMonth(p.createdAt, m)).length,
          ),
      ],
      listingsByStatus: {
        for (final s in ListingStatus.values)
          if (props.any((p) => p.status == s))
            s: props.where((p) => p.status == s).length,
      },
      listingsByState:
          (byState.entries.map((e) => (e.key, e.value)).toList()
                ..sort((a, b) => b.$2.compareTo(a.$2)))
              .take(10)
              .toList(),
      topAgents: agents.take(10).toList(),
      totalConversations: _store.conversations.length,
      totalInspections: _store.inspections.length,
    );
  }

  @override
  Future<List<UserAccount>> users({String query = '', UserRole? role}) async {
    await _admin();
    return _store.accounts.values
        .where(
          (u) =>
              (role == null || u.role == role) &&
              _matches(query, [u.fullName, u.email, u.phone]),
        )
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<UserAccount> setSuspended(
    String userId, {
    required bool suspended,
  }) async {
    final admin = await _admin();
    final target = _store.accounts[userId];
    if (target == null) throw const NotFoundFailure();
    if (target.id == admin.id) {
      throw const ValidationFailure('You can’t suspend your own account.');
    }
    if (target.role == UserRole.admin) {
      throw const ValidationFailure(
        'Administrator accounts are managed by Landora staff.',
      );
    }
    final updated = target.copyWith(suspendedAt: suspended ? _clock() : null);
    _store.accounts[userId] = updated;
    _store.emit(DemoTable.accounts);
    return updated;
  }

  @override
  Future<List<AgentProfile>> agents({String query = ''}) async {
    await _admin();
    return _store.agents.values
        .where(
          (a) => _matches(query, [
            a.fullName,
            a.agencyName,
            a.email,
            a.city,
            a.state,
          ]),
        )
        .toList()
      ..sort((a, b) => a.fullName.compareTo(b.fullName));
  }

  @override
  Future<AgentProfile> revokeVerification(
    String agentId, {
    required String reason,
  }) async {
    await _admin();
    final error = AdminValidator.reason(reason);
    if (error != null) throw ValidationFailure(error);
    final agent = _store.agents[agentId];
    if (agent == null) throw const NotFoundFailure();
    if (!agent.isVerified) {
      throw const ValidationFailure('This agent isn’t verified.');
    }
    final updated = agent.copyWith(isVerified: false, verifiedAt: null);
    _store.agents[agentId] = updated;
    _store.notify(
      agentId,
      NotificationType.verification,
      'Your verified badge was removed',
      body: reason.trim(),
      route: '/agent/verification',
    );
    return updated;
  }

  @override
  Future<List<Property>> properties({
    ListingStatus? status,
    String query = '',
  }) async {
    await _admin();
    return _store.properties.values
        .where(
          (p) =>
              (status == null || p.status == status) &&
              _matches(query, [p.title, p.city, p.state, p.address]),
        )
        .map(_store.withAgentFlag)
        .toList()
      ..sort(
        (a, b) =>
            (b.updatedAt ?? b.createdAt).compareTo(a.updatedAt ?? a.createdAt),
      );
  }

  @override
  Future<Property> property(String id) async {
    await _admin();
    final p = _store.properties[id];
    if (p == null) {
      throw const NotFoundFailure('This listing no longer exists.');
    }
    return _store.withAgentFlag(p);
  }

  @override
  Future<Property> reviewProperty(
    String id, {
    required bool approve,
    String? reason,
  }) async {
    await _admin();
    final p = _property(id);
    if (approve) {
      if (p.status != ListingStatus.pendingReview) {
        throw const ValidationFailure(
          'Only listings awaiting review can be published.',
        );
      }
      final saved = _saveProperty(
        p.copyWith(
          status: ListingStatus.published,
          publishedAt: _clock(),
          rejectionReason: null,
        ),
      );
      _store.notify(
        p.agentId,
        NotificationType.listing,
        'Your listing is live',
        body: p.title,
        route: '/agent/listings',
      );
      return saved;
    }
    final error = AdminValidator.reason(reason);
    if (error != null) throw ValidationFailure(error);
    if (p.status != ListingStatus.pendingReview &&
        p.status != ListingStatus.published) {
      throw const ValidationFailure(
        'Only listings in review or published can be rejected.',
      );
    }
    final saved = _saveProperty(
      p.copyWith(
        status: ListingStatus.rejected,
        rejectionReason: reason!.trim(),
        isFeatured: false,
      ),
    );
    _store.notify(
      p.agentId,
      NotificationType.listing,
      'Changes needed on your listing',
      body: '${p.title}: ${reason.trim()}',
      route: '/agent/listings',
    );
    return saved;
  }

  @override
  Future<Property> archiveProperty(String id) async {
    await _admin();
    final p = _property(id);
    if (p.status == ListingStatus.archived) return _store.withAgentFlag(p);
    final saved = _saveProperty(
      p.copyWith(status: ListingStatus.archived, isFeatured: false),
    );
    _store.notify(
      p.agentId,
      NotificationType.listing,
      'Your listing was archived',
      body: p.title,
      route: '/agent/listings',
    );
    return saved;
  }

  @override
  Future<Property> setFeatured(String id, {required bool featured}) async {
    await _admin();
    final p = _property(id);
    if (featured && p.status != ListingStatus.published) {
      throw const ValidationFailure('Only published listings can be featured.');
    }
    return _saveProperty(p.copyWith(isFeatured: featured, featuredUntil: null));
  }

  @override
  Future<List<VerificationApplication>> applications({
    VerificationStatus? status,
  }) async {
    await _admin();
    return _store.applications.values
        .where(
          (a) => status == null
              ? a.status != VerificationStatus.draft
              : a.status == status,
        )
        .toList()
      ..sort(
        (a, b) => (a.submittedAt ?? DateTime(2000)).compareTo(
          b.submittedAt ?? DateTime(2000),
        ),
      );
  }

  @override
  Future<VerificationApplication> reviewApplication(
    String agentId,
    VerificationStatus to, {
    String? note,
  }) async {
    await _admin();
    final a = _store.applications[agentId];
    if (a == null) throw const NotFoundFailure();
    final allowed = switch (a.status) {
      VerificationStatus.submitted => {
        VerificationStatus.underReview,
        VerificationStatus.approved,
        VerificationStatus.rejected,
      },
      VerificationStatus.underReview => {
        VerificationStatus.approved,
        VerificationStatus.rejected,
      },
      _ => const <VerificationStatus>{},
    };
    if (!allowed.contains(to)) {
      throw ValidationFailure(
        'This application can’t be moved from “${a.status.label}” to “${to.label}”.',
      );
    }
    if (to == VerificationStatus.rejected) {
      final error = AdminValidator.reason(
        note,
        what: 'the agent a note on what to change',
      );
      if (error != null) throw ValidationFailure(error);
    }
    final now = _clock();
    final reviewed =
        to == VerificationStatus.approved || to == VerificationStatus.rejected;
    final updated = a.copyWith(
      status: to,
      reviewNote: note?.trim().isEmpty ?? true ? a.reviewNote : note!.trim(),
      reviewedAt: reviewed ? now : a.reviewedAt,
    );
    _store.applications[agentId] = updated;
    if (to == VerificationStatus.approved) {
      final agent = _store.agents[agentId];
      if (agent != null) {
        _store.agents[agentId] = agent.copyWith(
          isVerified: true,
          verifiedAt: now,
        );
      }
      final existing = _store.subscriptions[agentId];
      final open =
          existing != null &&
          (existing.status == SubscriptionStatus.pendingPayment ||
              existing.status == SubscriptionStatus.active);
      if (a.planId != null && !open) {
        _store.subscriptions[agentId] = AgentSubscription(
          id: _store.newId('sub'),
          agentId: agentId,
          planId: a.planId!,
          status: SubscriptionStatus.pendingPayment,
          createdAt: now,
        );
        _store.emit(DemoTable.subscriptions);
      }
    }
    _store.emit(DemoTable.applications);
    if (reviewed) {
      _store.notify(
        agentId,
        NotificationType.verification,
        to == VerificationStatus.approved
            ? 'You’re verified'
            : 'Changes requested on your verification',
        body: to == VerificationStatus.approved
            ? 'Your verified badge now shows on your profile and listings.'
            : updated.reviewNote ?? '',
        route: '/agent/verification',
      );
    }
    return updated;
  }

  @override
  Future<Uri> documentUrl(VerificationDocument document) async {
    await _admin();
    // Demo photos are kept in memory; other demo files aren't stored
    // anywhere. A real backend returns a signed URL.
    if (MemoryImageStore.isMemoryUrl(document.storagePath)) {
      return Uri.parse(document.storagePath);
    }
    throw const ValidationFailure(
      'Document previews need the Supabase backend. In demo mode files aren’t stored.',
    );
  }

  @override
  Future<List<AgentSubscription>> subscriptions() async {
    await _admin();
    return _store.subscriptions.values.toList()..sort(
      (a, b) => (b.createdAt ?? DateTime(2000)).compareTo(
        a.createdAt ?? DateTime(2000),
      ),
    );
  }

  @override
  Future<AgentSubscription> setSubscriptionStatus(
    String id,
    SubscriptionStatus status,
  ) async {
    await _admin();
    if (!adminSettableSubscriptionStatuses.contains(status)) {
      throw const ValidationFailure(
        'Subscriptions become active only after a verified payment.',
      );
    }
    final entry = _store.subscriptions.entries
        .where((e) => e.value.id == id)
        .firstOrNull;
    if (entry == null) throw const NotFoundFailure();
    final previous = entry.value.status;
    final updated = entry.value.copyWith(status: status);
    _store.subscriptions[entry.key] = updated;
    _store.emit(DemoTable.subscriptions);
    _store.notify(
      entry.key,
      NotificationType.subscription,
      'Subscription ${status.label.toLowerCase()}',
      route: '/agent/verification',
    );
    syncDemoVerifiedBadge(
      _store,
      entry.key,
      from: previous,
      to: status,
      now: _clock(),
    );
    return updated;
  }

  @override
  Future<List<SubscriptionPlan>> plans() async {
    await _admin();
    return [..._store.plans]
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
  }

  @override
  Future<SubscriptionPlan> savePlan(SubscriptionPlan plan) async {
    await _admin();
    _checkPlan(plan);
    final saved = plan.id.isEmpty
        ? plan.copyWith(id: _store.newId('plan'))
        : plan;
    final i = _store.plans.indexWhere((p) => p.id == saved.id);
    if (i < 0) {
      _store.plans.add(saved);
    } else {
      _store.plans[i] = saved;
    }
    return saved;
  }

  @override
  Future<List<Advertisement>> ads() async {
    await _admin();
    return [..._store.advertisements]
      ..sort((a, b) => b.startsAt.compareTo(a.startsAt));
  }

  @override
  Future<Advertisement> saveAd(Advertisement ad) async {
    await _admin();
    // Demo uploads live at memory:// URLs rather than https links.
    final errors = AdminValidator.adErrors(
      MemoryImageStore.isMemoryUrl(ad.imageUrl ?? '')
          ? ad.copyWith(imageUrl: null)
          : ad,
    );
    if (errors.isNotEmpty) throw ValidationFailure(errors.first);
    final now = _clock();
    final saved = ad.id.isEmpty
        ? ad.copyWith(id: _store.newId('ad'), createdAt: now, updatedAt: now)
        : ad.copyWith(updatedAt: now);
    final i = _store.advertisements.indexWhere((a) => a.id == saved.id);
    if (i < 0) {
      _store.advertisements.add(saved);
    } else {
      _store.advertisements[i] = saved;
    }
    _store.emit(DemoTable.advertisements);
    return saved;
  }

  @override
  Future<void> deleteAd(String id) async {
    await _admin();
    _store.advertisements.removeWhere((a) => a.id == id);
    _store.emit(DemoTable.advertisements);
  }

  @override
  Future<PlatformSettings> settings() async {
    await _admin();
    return _store.settings;
  }

  @override
  Future<PlatformSettings> saveSettings(PlatformSettings settings) async {
    await _admin();
    _checkSettings(settings);
    _store.settings = settings.copyWith(
      supportEmail: settings.supportEmail.trim(),
      supportPhone: settings.supportPhone.trim(),
      announcement: settings.announcement.trim(),
      updatedAt: _clock(),
    );
    _store.emit(DemoTable.settings);
    return _store.settings;
  }

  @override
  Future<AnnouncementResult> sendAnnouncement({
    required AnnouncementAudience audience,
    required String title,
    required String body,
    AnnouncementLink link = AnnouncementLink.none,
  }) async {
    await _admin();
    final errors = AdminValidator.announcementErrors(
      audience: audience,
      title: title,
      body: body,
      link: link,
    );
    if (errors.isNotEmpty) throw ValidationFailure(errors.first);
    final t = title.trim();
    final b = body.trim();
    final now = _clock();
    final recent = _store.announcementLog.any(
      (e) =>
          e['audience'] == audience.name &&
          e['title'] == t &&
          now.difference(DateTime.parse(e['sent_at']! as String)) <
              const Duration(minutes: 10),
    );
    if (recent) {
      throw const ValidationFailure(
        'This announcement was sent to them a few minutes ago.',
      );
    }
    final roles = switch (audience) {
      AnnouncementAudience.everyone => {UserRole.customer, UserRole.agent},
      AnnouncementAudience.customers => {UserRole.customer},
      AnnouncementAudience.agents => {UserRole.agent},
    };
    final targets = _store.accounts.values
        .where((u) => roles.contains(u.role) && !u.isSuspended)
        .toList();
    for (final u in targets) {
      _store.notify(
        u.id,
        NotificationType.system,
        t,
        body: b,
        route: link.route,
      );
    }
    // The demo has no phones registered for pushes.
    final result = AnnouncementResult(recipients: targets.length, phones: 0);
    _store.announcementLog.insert(0, {
      'audience': audience.name,
      'title': t,
      'body': b,
      'route': link.route,
      'recipients': result.recipients,
      'phones': result.phones,
      'sent_at': now.toIso8601String(),
    });
    return result;
  }

  @override
  Future<List<Announcement>> announcements() async {
    await _admin();
    return [
      for (final e in _store.announcementLog)
        Announcement.fromLog(e, DateTime.parse(e['sent_at']! as String)),
    ];
  }
}

/// Supabase implementation. Reads and writes rely on the admin policies;
/// review rules are enforced by triggers; totals come from
/// `admin_dashboard()` / `admin_reports()` which refuse non-admins; and
/// suspension goes through the `admin-users` Edge Function, which checks
/// the caller's role before using its server-side service key.
class SupabaseAdminRepository implements AdminRepository {
  SupabaseAdminRepository(this._client);

  final SupabaseClient _client;

  String _like(String q) => '%${q.trim().replaceAll(RegExp(r'[%_,()]'), ' ')}%';

  @override
  Future<AdminTaskCounts> taskCounts() => guardSupabase(() async {
    Future<int> count(String table, String column, List<String> values) async {
      final res = await _client
          .from(table)
          .select('id')
          .inFilter(column, values)
          .limit(1)
          .count(CountOption.exact);
      return res.count;
    }

    final results = await Future.wait([
      count('properties', 'status', [ListingStatus.pendingReview.dbValue]),
      count('verification_applications', 'status', [
        'submitted',
        'under_review',
      ]),
      count('listing_promotions', 'status', ['pending_review']),
      count('ad_applications', 'status', ['pending_review']),
      count('content_reports', 'status', ['open']),
    ]);
    return AdminTaskCounts(
      listingsToReview: results[0],
      applicationsToReview: results[1],
      paidRequestsToReview: results[2] + results[3],
      reportsToReview: results[4],
    );
  });

  @override
  Future<AdminStats> stats() => guardSupabase(() async {
    final json = await _client.rpc<Map<String, dynamic>>('admin_dashboard');
    return AdminStats.fromJson(json);
  });

  @override
  Future<AdminReports> reports() => guardSupabase(() async {
    final json = await _client.rpc<Map<String, dynamic>>('admin_reports');
    return AdminReports.fromJson(json);
  });

  @override
  Future<List<UserAccount>> users({String query = '', UserRole? role}) =>
      guardSupabase(() async {
        var q = _client.from('profiles').select();
        if (role != null) q = q.eq('role', role.name);
        if (query.trim().isNotEmpty) {
          final like = _like(query);
          q = q.or('full_name.ilike.$like,email.ilike.$like,phone.ilike.$like');
        }
        final rows = await q.order('created_at', ascending: false).limit(200);
        return rows.map(UserAccount.fromJson).toList();
      });

  @override
  Future<UserAccount> setSuspended(
    String userId, {
    required bool suspended,
  }) => guardSupabase(() async {
    final res = await _client.functions.invoke(
      'admin-users',
      body: {'action': suspended ? 'suspend' : 'reactivate', 'user_id': userId},
    );
    final data = res.data;
    if (res.status != 200 || data is! Map) {
      throw UnexpectedFailure(
        data is Map && data['error'] is String
            ? data['error'] as String
            : 'The request failed.',
      );
    }
    return UserAccount.fromJson(Map<String, dynamic>.from(data['user'] as Map));
  });

  @override
  Future<List<AgentProfile>> agents({
    String query = '',
  }) => guardSupabase(() async {
    var q = _client.from('agent_profiles').select();
    if (query.trim().isNotEmpty) {
      final like = _like(query);
      q = q.or(
        'full_name.ilike.$like,agency_name.ilike.$like,email.ilike.$like,city.ilike.$like',
      );
    }
    final rows = await q.order('full_name').limit(200);
    return rows.map(AgentProfile.fromJson).toList();
  });

  @override
  Future<AgentProfile> revokeVerification(
    String agentId, {
    required String reason,
  }) => guardSupabase(() async {
    final error = AdminValidator.reason(reason);
    if (error != null) throw ValidationFailure(error);
    await _client.rpc<void>(
      'admin_revoke_verification',
      params: {'p_agent_id': agentId, 'p_reason': reason.trim()},
    );
    final row = await _client
        .from('agent_profiles')
        .select()
        .eq('id', agentId)
        .single();
    return AgentProfile.fromJson(row);
  });

  @override
  Future<List<Property>> properties({
    ListingStatus? status,
    String query = '',
  }) => guardSupabase(() async {
    var q = _client
        .from('properties')
        .select(SupabasePropertyRepository.select);
    if (status != null) q = q.eq('status', status.dbValue);
    if (query.trim().isNotEmpty) {
      final like = _like(query);
      q = q.or('title.ilike.$like,city.ilike.$like,state.ilike.$like');
    }
    final rows = await q.order('updated_at', ascending: false).limit(200);
    return rows.map(Property.fromJson).toList();
  });

  @override
  Future<Property> property(String id) => guardSupabase(() async {
    final row = await _client
        .from('properties')
        .select(SupabasePropertyRepository.select)
        .eq('id', id)
        .maybeSingle();
    if (row == null) {
      throw const NotFoundFailure('This listing no longer exists.');
    }
    return Property.fromJson(row);
  });

  Future<Property> _updateProperty(
    String id,
    Map<String, Object?> values,
  ) async {
    final row = await _client
        .from('properties')
        .update(values)
        .eq('id', id)
        .select(SupabasePropertyRepository.select)
        .maybeSingle();
    if (row == null) throw const NotFoundFailure();
    return Property.fromJson(row);
  }

  @override
  Future<Property> reviewProperty(
    String id, {
    required bool approve,
    String? reason,
  }) => guardSupabase(() {
    if (!approve) {
      final error = AdminValidator.reason(reason);
      if (error != null) throw ValidationFailure(error);
    }
    return _updateProperty(
      id,
      approve
          ? {
              'status': ListingStatus.published.dbValue,
              'rejection_reason': null,
            }
          : {
              'status': ListingStatus.rejected.dbValue,
              'rejection_reason': reason!.trim(),
              'is_featured': false,
            },
    );
  });

  @override
  Future<Property> archiveProperty(String id) => guardSupabase(
    () => _updateProperty(id, {
      'status': ListingStatus.archived.dbValue,
      'is_featured': false,
    }),
  );

  @override
  Future<Property> setFeatured(String id, {required bool featured}) =>
      guardSupabase(
        // Admin featuring has no end date, replacing any paid window.
        () => _updateProperty(id, {
          'is_featured': featured,
          'featured_until': null,
        }),
      );

  static const _appSelect = '*, documents:verification_documents(*)';

  @override
  Future<List<VerificationApplication>> applications({
    VerificationStatus? status,
  }) => guardSupabase(() async {
    var q = _client.from('verification_applications').select(_appSelect);
    q = status == null
        ? q.neq('status', 'draft')
        : q.eq('status', _statusValue(status));
    final rows = await q
        .order('submitted_at', ascending: true, nullsFirst: false)
        .limit(200);
    return rows.map(VerificationApplication.fromJson).toList();
  });

  static String _statusValue(VerificationStatus s) => switch (s) {
    VerificationStatus.notStarted => 'not_started',
    VerificationStatus.underReview => 'under_review',
    _ => s.name,
  };

  @override
  Future<VerificationApplication> reviewApplication(
    String agentId,
    VerificationStatus to, {
    String? note,
  }) => guardSupabase(() async {
    if (to == VerificationStatus.rejected) {
      final error = AdminValidator.reason(
        note,
        what: 'the agent a note on what to change',
      );
      if (error != null) throw ValidationFailure(error);
    }
    final row = await _client
        .from('verification_applications')
        .update({'status': _statusValue(to), 'review_note': ?note?.trim()})
        .eq('agent_id', agentId)
        .select(_appSelect)
        .maybeSingle();
    if (row == null) throw const NotFoundFailure();
    return VerificationApplication.fromJson(row);
  });

  @override
  Future<Uri> documentUrl(VerificationDocument document) =>
      guardSupabase(() async {
        final url = await _client.storage
            .from('verification-documents')
            .createSignedUrl(document.storagePath, 300);
        return Uri.parse(url);
      });

  @override
  Future<List<AgentSubscription>> subscriptions() => guardSupabase(() async {
    final rows = await _client
        .from('subscriptions')
        .select()
        .order('created_at', ascending: false)
        .limit(200);
    return rows.map(AgentSubscription.fromJson).toList();
  });

  @override
  Future<AgentSubscription> setSubscriptionStatus(
    String id,
    SubscriptionStatus status,
  ) => guardSupabase(() async {
    if (!adminSettableSubscriptionStatuses.contains(status)) {
      throw const ValidationFailure(
        'Subscriptions become active only after a verified payment.',
      );
    }
    final value = status == SubscriptionStatus.pendingPayment
        ? 'pending_payment'
        : status.name;
    final row = await _client
        .from('subscriptions')
        .update({'status': value})
        .eq('id', id)
        .select()
        .maybeSingle();
    if (row == null) throw const NotFoundFailure();
    return AgentSubscription.fromJson(row);
  });

  @override
  Future<List<SubscriptionPlan>> plans() => guardSupabase(() async {
    final rows = await _client
        .from('subscription_plans')
        .select()
        .order('sort_order');
    return rows.map(SubscriptionPlan.fromJson).toList();
  });

  @override
  Future<SubscriptionPlan> savePlan(SubscriptionPlan plan) =>
      guardSupabase(() async {
        _checkPlan(plan);
        final id = plan.id.isEmpty
            ? 'plan-${DateTime.now().millisecondsSinceEpoch}'
            : plan.id;
        final row = await _client
            .from('subscription_plans')
            .upsert({
              'id': id,
              'name': plan.name.trim(),
              'monthly_price': plan.monthlyPrice,
              'period_months': plan.periodMonths,
              'currency': plan.currency.code,
              'description': (plan.description?.trim().isEmpty ?? true)
                  ? null
                  : plan.description!.trim(),
              'is_active': plan.isActive,
              'sort_order': plan.sortOrder,
            })
            .select()
            .single();
        return SubscriptionPlan.fromJson(row);
      });

  @override
  Future<List<Advertisement>> ads() => guardSupabase(() async {
    final rows = await _client
        .from('advertisements')
        .select()
        .order('starts_at', ascending: false)
        .limit(200);
    return rows.map(Advertisement.fromJson).toList();
  });

  @override
  Future<Advertisement> saveAd(Advertisement ad) => guardSupabase(() async {
    final errors = AdminValidator.adErrors(ad);
    if (errors.isNotEmpty) throw ValidationFailure(errors.first);
    final values = {
      'title': ad.title.trim(),
      'body': ad.body.trim(),
      'image_url': (ad.imageUrl?.trim().isEmpty ?? true)
          ? null
          : ad.imageUrl!.trim(),
      'target_url': (ad.targetUrl?.trim().isEmpty ?? true)
          ? null
          : ad.targetUrl!.trim(),
      'placement': ad.placement.dbValue,
      'starts_at': ad.startsAt.toUtc().toIso8601String(),
      'ends_at': ad.endsAt.toUtc().toIso8601String(),
      'is_active': ad.isActive,
    };
    final row = ad.id.isEmpty
        ? await _client.from('advertisements').insert(values).select().single()
        : await _client
              .from('advertisements')
              .update(values)
              .eq('id', ad.id)
              .select()
              .single();
    return Advertisement.fromJson(row);
  });

  @override
  Future<void> deleteAd(String id) =>
      guardSupabase(() => _client.from('advertisements').delete().eq('id', id));

  @override
  Future<PlatformSettings> settings() => guardSupabase(() async {
    final row = await _client
        .from('platform_settings')
        .select()
        .eq('id', 1)
        .maybeSingle();
    return row == null
        ? const PlatformSettings()
        : PlatformSettings.fromJson(row);
  });

  @override
  Future<PlatformSettings> saveSettings(PlatformSettings settings) =>
      guardSupabase(() async {
        _checkSettings(settings);
        final row = await _client
            .from('platform_settings')
            .update({
              'support_email': settings.supportEmail.trim(),
              'support_phone': settings.supportPhone.trim(),
              'announcement': settings.announcement.trim(),
              'inspections_enabled': settings.inspectionsEnabled,
              'featured_price_per_week': settings.featuredPricePerWeek,
              'promoted_price_per_week': settings.promotedPricePerWeek,
              'ad_price_per_week': settings.adPricePerWeek,
            })
            .eq('id', 1)
            .select()
            .single();
        return PlatformSettings.fromJson(row);
      });

  @override
  Future<AnnouncementResult> sendAnnouncement({
    required AnnouncementAudience audience,
    required String title,
    required String body,
    AnnouncementLink link = AnnouncementLink.none,
  }) => guardSupabase(() async {
    final errors = AdminValidator.announcementErrors(
      audience: audience,
      title: title,
      body: body,
      link: link,
    );
    if (errors.isNotEmpty) throw ValidationFailure(errors.first);
    final json = await _client.rpc<Map<String, dynamic>>(
      'admin_send_announcement',
      params: {
        'p_audience': audience.name,
        'p_title': title.trim(),
        'p_body': body.trim(),
        'p_route': link.route,
      },
    );
    return AnnouncementResult.fromJson(json);
  });

  @override
  Future<List<Announcement>> announcements() => guardSupabase(() async {
    final rows = await _client
        .from('admin_audit_log')
        .select('details, created_at')
        .eq('action', 'send_announcement')
        .order('created_at', ascending: false)
        .limit(20);
    return [
      for (final r in rows)
        Announcement.fromLog(
          Map<String, dynamic>.from(r['details'] as Map? ?? const {}),
          DateTime.parse(r['created_at'] as String).toLocal(),
        ),
    ];
  });
}
