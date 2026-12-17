import 'dart:async';

import '../../enums/listing_status.dart';
import '../../enums/notification_type.dart';
import '../../models/advertisement.dart';
import '../../models/agent_profile.dart';
import '../../models/app_notification.dart';
import '../../models/content_report.dart';
import '../../models/inspection.dart';
import '../../models/messaging.dart';
import '../../models/paid_placement.dart';
import '../../models/platform_settings.dart';
import '../../models/property.dart';
import '../../models/user_account.dart';
import '../../models/verification.dart';
import 'demo_seed.dart';

/// Tables that changed, for demo "realtime" listeners.
enum DemoTable {
  conversations,
  messages,
  notifications,
  inspections,
  properties,
  accounts,
  applications,
  subscriptions,
  advertisements,
  settings,
  paidRequests,
}

/// In-memory backend used when Supabase is not configured (local
/// development, design review, tests). Every repository has a Supabase
/// implementation; the demo implementations read and write this store.
///
/// Nothing here is production data: it is sample content that exists only
/// in demo mode and resets on restart.
///
/// [changes] stands in for Supabase Realtime. Demo repositories emit on it
/// wherever the database would broadcast a change, and [notify] mirrors
/// the database triggers that create notifications.
class DemoStore {
  DemoStore({DateTime? now, this.latency = const Duration(milliseconds: 300)}) {
    final seed = DemoSeed(now ?? DateTime.now());
    for (final a in seed.agents) {
      agents[a.id] = a;
    }
    for (final p in seed.properties) {
      properties[p.id] = p;
    }
    for (final u in seed.accounts) {
      accounts[u.id] = u;
    }
    for (final a in seed.applications) {
      applications[a.agentId] = a;
    }
    for (final s in seed.subscriptions) {
      subscriptions[s.agentId] = s;
    }
    conversations.addAll(seed.conversations);
    messages.addAll(seed.messages);
    inspections.addAll(seed.inspections);
    plans.addAll(seed.plans);
    for (final c in conversations) {
      _refreshConversation(c.id);
    }
    // Some history, so agents see view counts in demo mode.
    for (final p in properties.values) {
      if (p.status == ListingStatus.published) {
        views[p.id] = 12 + p.id.codeUnits.fold(0, (a, b) => a + b * 7) % 240;
      }
    }
  }

  final Duration latency;

  final Map<String, UserAccount> accounts = {};
  final Map<String, AgentProfile> agents = {};
  final Map<String, Property> properties = {};
  final Map<String, Set<String>> favourites = {};
  final List<Conversation> conversations = [];
  final List<ChatMessage> messages = [];
  final List<InspectionRequest> inspections = [];
  final List<AppNotification> notifications = [];
  final List<SubscriptionPlan> plans = [];
  final Map<String, VerificationApplication> applications = {};
  final Map<String, AgentSubscription> subscriptions = {};
  final List<Advertisement> advertisements = [];
  final List<ListingPromotion> promotions = [];
  final List<AdApplication> adApplications = [];

  /// Email preferences by user id, as `email_preferences` rows
  /// (`{"messages": true, …}`). No row means everything on.
  final Map<String, Map<String, dynamic>> emailPreferences = {};

  /// Announcements sent from the admin console, newest first, shaped like
  /// their admin_audit_log details (plus 'sent_at').
  final List<Map<String, Object?>> announcementLog = [];

  /// View counts by listing or advertisement id (`listing_stats`,
  /// `advert_stats`).
  final Map<String, int> views = {};

  /// Who was counted, as `id|viewer|day` (`view_receipts`).
  final Set<String> viewReceipts = {};

  /// Counts a view of [id] by [viewer] once a day, like the database's
  /// `first_view_today`. True if it was counted.
  bool recordView(String id, String viewer, DateTime now) {
    final day = now.toUtc().toIso8601String().substring(0, 10);
    if (!viewReceipts.add('$id|$viewer|$day')) return false;
    views[id] = (views[id] ?? 0) + 1;
    return true;
  }

  /// Reports about listings and agents, newest first.
  final List<ContentReport> reports = [];

  /// Listings and accounts taken down after repeated reports, by id, with
  /// when (the `high_risk_at` columns).
  final Map<String, DateTime> highRisk = {};

  /// When an admin last cleared a listing's or account's label; earlier
  /// reports no longer count (the `reports_cleared_at` columns).
  final Map<String, DateTime> reportsClearedAt = {};

  bool isHighRisk(String id) => highRisk.containsKey(id);

  /// Demo checkouts by reference. Nothing is charged in demo mode.
  final Map<String, DemoPayment> payments = {};
  PlatformSettings settings = const PlatformSettings(
    supportEmail: 'support@demo.landora.ng',
  );

  final _changes = StreamController<DemoTable>.broadcast(sync: true);

  /// Emits the table that changed.
  Stream<DemoTable> get changes => _changes.stream;

  void emit(DemoTable table) => _changes.add(table);

  /// Demo equivalent of a realtime query: emits [load] now and after every
  /// change to one of [tables].
  Stream<T> watch<T>(Set<DemoTable> tables, Future<T> Function() load) {
    late final StreamController<T> controller;
    StreamSubscription<DemoTable>? sub;
    Future<void> push() async {
      try {
        final value = await load();
        if (!controller.isClosed) controller.add(value);
      } catch (e, s) {
        if (!controller.isClosed) controller.addError(e, s);
      }
    }

    controller = StreamController<T>(
      onListen: () {
        sub = changes.where(tables.contains).listen((_) => push());
        push();
      },
      onCancel: () => sub?.cancel(),
    );
    return controller.stream;
  }

  int _counter = 0;

  Future<void> delay() => latency == Duration.zero
      ? Future<void>.value()
      : Future<void>.delayed(latency);

  String newId(String prefix) =>
      '$prefix-${++_counter}-${DateTime.now().microsecondsSinceEpoch}';

  bool isSuspended(String userId) => accounts[userId]?.isSuspended ?? false;

  /// A property as the public API would return it: with the agent's
  /// verification flag joined in (the database keeps this denormalised
  /// column in sync with a trigger).
  Property withAgentFlag(Property p) =>
      p.copyWith(agentVerified: agents[p.agentId]?.isVerified ?? false);

  Iterable<Property> get publishedProperties => properties.values
      .where((p) => p.status == ListingStatus.published)
      .map(withAgentFlag);

  /// Adds a notification, as the database triggers do.
  void notify(
    String userId,
    NotificationType type,
    String title, {
    String body = '',
    String? route,
  }) {
    notifications.insert(
      0,
      AppNotification(
        id: newId('ntf'),
        userId: userId,
        type: type,
        title: title,
        body: body,
        route: route,
        createdAt: DateTime.now(),
      ),
    );
    emit(DemoTable.notifications);
  }

  /// Recomputes a conversation's last-message fields (a trigger in the
  /// database).
  void _refreshConversation(String id) {
    final i = conversations.indexWhere((c) => c.id == id);
    if (i < 0) return;
    final last = messages
        .where((m) => m.conversationId == id)
        .fold<ChatMessage?>(
          null,
          (a, m) => a == null || m.createdAt.isAfter(a.createdAt) ? m : a,
        );
    conversations[i] = conversations[i].copyWith(
      lastMessage: last == null
          ? null
          : last.body.isEmpty && last.hasImage
          ? '📷 Photo'
          : last.body,
      lastMessageAt: last?.createdAt,
      lastSenderId: last?.senderId,
    );
  }

  void refreshConversation(String id) {
    _refreshConversation(id);
    emit(DemoTable.conversations);
  }
}

/// A checkout opened in demo mode.
class DemoPayment {
  DemoPayment({
    required this.reference,
    required this.userId,
    required this.purpose,
    required this.requestId,
    required this.amount,
    this.planId,
  });

  final String reference;
  final String userId;
  final PaymentPurpose purpose;
  final String requestId;
  final double amount;

  /// For a subscription: the plan this month is paid on.
  final String? planId;
  bool succeeded = false;
}
