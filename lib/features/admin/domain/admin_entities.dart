import '../../../shared/enums/listing_status.dart';

/// Platform totals for the admin overview.
class AdminStats {
  const AdminStats({
    required this.totalUsers,
    required this.customers,
    required this.agents,
    required this.verifiedAgents,
    required this.suspendedUsers,
    required this.totalProperties,
    required this.publishedProperties,
    required this.pendingProperties,
    required this.pendingVerifications,
    required this.activeSubscriptions,
    required this.awaitingPayment,
    this.recent = const [],
  });

  final int totalUsers;
  final int customers;
  final int agents;
  final int verifiedAgents;
  final int suspendedUsers;
  final int totalProperties;
  final int publishedProperties;
  final int pendingProperties;
  final int pendingVerifications;
  final int activeSubscriptions;
  final int awaitingPayment;
  final List<AdminActivity> recent;

  factory AdminStats.fromJson(Map<String, dynamic> j) => AdminStats(
    totalUsers: _int(j['total_users']),
    customers: _int(j['customers']),
    agents: _int(j['agents']),
    verifiedAgents: _int(j['verified_agents']),
    suspendedUsers: _int(j['suspended_users']),
    totalProperties: _int(j['total_properties']),
    publishedProperties: _int(j['published_properties']),
    pendingProperties: _int(j['pending_properties']),
    pendingVerifications: _int(j['pending_verifications']),
    activeSubscriptions: _int(j['active_subscriptions']),
    awaitingPayment: _int(j['awaiting_payment']),
    recent: [
      for (final r in (j['recent'] as List? ?? const []))
        AdminActivity.fromJson(Map<String, dynamic>.from(r as Map)),
    ],
  );
}

enum AdminActivityKind {
  signup,
  listingSubmitted,
  verificationSubmitted,
  subscriptionCreated,
}

class AdminActivity {
  const AdminActivity({
    required this.kind,
    required this.at,
    required this.title,
    this.subtitle = '',
  });

  final AdminActivityKind kind;
  final DateTime at;
  final String title;
  final String subtitle;

  factory AdminActivity.fromJson(Map<String, dynamic> j) => AdminActivity(
    kind: switch (j['kind']) {
      'listing' => AdminActivityKind.listingSubmitted,
      'verification' => AdminActivityKind.verificationSubmitted,
      'subscription' => AdminActivityKind.subscriptionCreated,
      _ => AdminActivityKind.signup,
    },
    at: DateTime.parse(j['at'] as String),
    title: j['title'] as String? ?? '',
    subtitle: j['subtitle'] as String? ?? '',
  );
}

/// One month of sign-ups and new listings.
class GrowthPoint {
  const GrowthPoint({
    required this.month,
    required this.customers,
    required this.agents,
    required this.listings,
  });

  /// First day of the month (local).
  final DateTime month;
  final int customers;
  final int agents;
  final int listings;

  factory GrowthPoint.fromJson(Map<String, dynamic> j) => GrowthPoint(
    month: DateTime.parse(j['month'] as String),
    customers: _int(j['customers']),
    agents: _int(j['agents']),
    listings: _int(j['listings']),
  );
}

class AgentActivity {
  const AgentActivity({
    required this.agentId,
    required this.name,
    required this.isVerified,
    required this.listings,
    required this.published,
    required this.conversations,
    required this.inspections,
  });

  final String agentId;
  final String name;
  final bool isVerified;
  final int listings;
  final int published;
  final int conversations;
  final int inspections;

  factory AgentActivity.fromJson(Map<String, dynamic> j) => AgentActivity(
    agentId: j['agent_id'] as String,
    name: j['name'] as String? ?? '',
    isVerified: j['is_verified'] as bool? ?? false,
    listings: _int(j['listings']),
    published: _int(j['published']),
    conversations: _int(j['conversations']),
    inspections: _int(j['inspections']),
  );
}

class AdminReports {
  const AdminReports({
    required this.growth,
    required this.listingsByStatus,
    required this.listingsByState,
    required this.topAgents,
    required this.totalConversations,
    required this.totalInspections,
  });

  /// Last six months, oldest first.
  final List<GrowthPoint> growth;
  final Map<ListingStatus, int> listingsByStatus;

  /// Published listings per state, largest first.
  final List<(String, int)> listingsByState;
  final List<AgentActivity> topAgents;
  final int totalConversations;
  final int totalInspections;

  factory AdminReports.fromJson(Map<String, dynamic> j) {
    final byStatus = Map<String, dynamic>.from(
      j['listings_by_status'] as Map? ?? const {},
    );
    return AdminReports(
      growth: [
        for (final g in (j['growth'] as List? ?? const []))
          GrowthPoint.fromJson(Map<String, dynamic>.from(g as Map)),
      ],
      listingsByStatus: {
        for (final s in ListingStatus.values)
          if (byStatus[s.dbValue] != null) s: _int(byStatus[s.dbValue]),
      },
      listingsByState: [
        for (final r in (j['listings_by_state'] as List? ?? const []))
          ((r as Map)['state'] as String? ?? '', _int(r['count'])),
      ],
      topAgents: [
        for (final a in (j['top_agents'] as List? ?? const []))
          AgentActivity.fromJson(Map<String, dynamic>.from(a as Map)),
      ],
      totalConversations: _int(j['total_conversations']),
      totalInspections: _int(j['total_inspections']),
    );
  }
}

int _int(Object? v) => switch (v) {
  final int i => i,
  final num n => n.toInt(),
  final String s => int.tryParse(s) ?? 0,
  _ => 0,
};

/// Work waiting for the Landora team, for the console's badges.
class AdminTaskCounts {
  const AdminTaskCounts({
    this.listingsToReview = 0,
    this.applicationsToReview = 0,
    this.paidRequestsToReview = 0,
    this.reportsToReview = 0,
  });

  final int listingsToReview;
  final int applicationsToReview;
  final int paidRequestsToReview;

  /// Open user reports about listings and agents.
  final int reportsToReview;

  int get total =>
      listingsToReview +
      applicationsToReview +
      paidRequestsToReview +
      reportsToReview;
}

/// Who an announcement goes to. Admins and suspended accounts never get
/// one.
enum AnnouncementAudience {
  everyone('Everyone'),
  customers('Customers'),
  agents('Agents');

  const AnnouncementAudience(this.label);
  final String label;

  static AnnouncementAudience fromName(Object? name) => values.firstWhere(
    (a) => a.name == name,
    orElse: () => AnnouncementAudience.everyone,
  );
}

/// Where tapping an announcement leads. A fixed list, so every link is a
/// real screen in the app.
enum AnnouncementLink {
  none(null, 'Nothing (just the message)'),
  home('/', 'Home'),
  explore('/properties', 'Explore listings'),
  saved('/saved', 'Saved listings'),
  help('/help', 'Help centre'),
  safety('/safety', 'Safety tips'),
  agentDashboard('/agent', 'Agent dashboard', agentsOnly: true),
  newListing('/agent/listings/new', 'Add a listing', agentsOnly: true),
  promotions('/agent/promotions', 'Boost a listing', agentsOnly: true),
  verification('/agent/verification', 'Get verified', agentsOnly: true);

  const AnnouncementLink(this.route, this.label, {this.agentsOnly = false});
  final String? route;
  final String label;

  /// Screens only agents can open.
  final bool agentsOnly;

  static List<AnnouncementLink> forAudience(AnnouncementAudience a) => [
    for (final l in values)
      if (!l.agentsOnly || a == AnnouncementAudience.agents) l,
  ];

  static AnnouncementLink fromRoute(String? route) => values.firstWhere(
    (l) => l.route == route,
    orElse: () => AnnouncementLink.none,
  );
}

/// How many people an announcement reached.
class AnnouncementResult {
  const AnnouncementResult({required this.recipients, required this.phones});

  /// Accounts that got it in their notifications.
  final int recipients;

  /// Of those, accounts with the Android app registered for pushes.
  final int phones;

  factory AnnouncementResult.fromJson(Map<String, dynamic> j) =>
      AnnouncementResult(
        recipients: _int(j['recipients']),
        phones: _int(j['phones']),
      );
}

/// A sent announcement, from the admin audit log.
class Announcement {
  const Announcement({
    required this.audience,
    required this.title,
    required this.body,
    required this.result,
    required this.sentAt,
    this.route,
  });

  final AnnouncementAudience audience;
  final String title;
  final String body;
  final String? route;
  final AnnouncementResult result;
  final DateTime sentAt;

  /// [details] is the audit log entry's details; [sentAt] its time.
  factory Announcement.fromLog(Map<String, dynamic> details, DateTime sentAt) =>
      Announcement(
        audience: AnnouncementAudience.fromName(details['audience']),
        title: details['title'] as String? ?? '',
        body: details['body'] as String? ?? '',
        route: details['route'] as String?,
        result: AnnouncementResult.fromJson(details),
        sentAt: sentAt,
      );
}
