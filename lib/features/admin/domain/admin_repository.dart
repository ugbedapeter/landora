import '../../../shared/enums/listing_status.dart';
import '../../../shared/enums/user_role.dart';
import '../../../shared/enums/verification_enums.dart';
import '../../../shared/models/advertisement.dart';
import '../../../shared/models/agent_profile.dart';
import '../../../shared/models/platform_settings.dart';
import '../../../shared/models/property.dart';
import '../../../shared/models/user_account.dart';
import '../../../shared/models/verification.dart';
import 'admin_entities.dart';

/// Everything the admin console can do. Every call is authorised by the
/// backend (admin role in the signed JWT, enforced by row-level security,
/// triggers, database functions and the `admin-users` Edge Function).
/// The client-side checks here are only for a fast, clear error.
abstract interface class AdminRepository {
  Future<AdminStats> stats();

  /// Listings, verification applications and paid requests waiting for
  /// review.
  Future<AdminTaskCounts> taskCounts();
  Future<AdminReports> reports();

  Future<List<UserAccount>> users({String query = '', UserRole? role});

  /// Suspends or reactivates an account. Admins can't suspend themselves
  /// or other admins.
  Future<UserAccount> setSuspended(String userId, {required bool suspended});

  Future<List<AgentProfile>> agents({String query = ''});

  /// Removes an agent's verified badge (e.g. after a complaint).
  /// Verification is only ever granted by approving an application.
  Future<AgentProfile> revokeVerification(
    String agentId, {
    required String reason,
  });

  Future<List<Property>> properties({ListingStatus? status, String query = ''});

  /// One listing in any status (e.g. the listing behind a boost request).
  Future<Property> property(String id);

  /// Publishes a listing awaiting review, or rejects it with a reason.
  Future<Property> reviewProperty(
    String id, {
    required bool approve,
    String? reason,
  });
  Future<Property> archiveProperty(String id);
  Future<Property> setFeatured(String id, {required bool featured});

  Future<List<VerificationApplication>> applications({
    VerificationStatus? status,
  });

  /// Moves an application to under review, approved or rejected (with a
  /// note). Approval verifies the agent and opens a subscription that
  /// awaits payment.
  Future<VerificationApplication> reviewApplication(
    String agentId,
    VerificationStatus to, {
    String? note,
  });

  /// Short-lived link to a private verification document.
  Future<Uri> documentUrl(VerificationDocument document);

  Future<List<AgentSubscription>> subscriptions();

  /// Admins may mark a subscription awaiting payment, expired or cancelled.
  /// Activation only follows a verified payment recorded by the backend.
  Future<AgentSubscription> setSubscriptionStatus(
    String id,
    SubscriptionStatus status,
  );

  Future<List<SubscriptionPlan>> plans();
  Future<SubscriptionPlan> savePlan(SubscriptionPlan plan);

  Future<List<Advertisement>> ads();
  Future<Advertisement> saveAd(Advertisement ad);
  Future<void> deleteAd(String id);

  Future<PlatformSettings> settings();
  Future<PlatformSettings> saveSettings(PlatformSettings settings);

  /// Sends a notification to every active account in [audience]: it shows
  /// in their notifications and, on Android, as a push. Not emailed. The
  /// same title can't go to the same audience twice within 10 minutes.
  Future<AnnouncementResult> sendAnnouncement({
    required AnnouncementAudience audience,
    required String title,
    required String body,
    AnnouncementLink link = AnnouncementLink.none,
  });

  /// Recently sent announcements, newest first.
  Future<List<Announcement>> announcements();
}

/// Statuses an admin can set by hand.
const adminSettableSubscriptionStatuses = {
  SubscriptionStatus.pendingPayment,
  SubscriptionStatus.expired,
  SubscriptionStatus.cancelled,
};

/// Validation shared by the admin forms and repositories.
abstract final class AdminValidator {
  static String? reason(String? v, {String what = 'a reason'}) {
    final t = v?.trim() ?? '';
    if (t.length < 5) return 'Give $what (at least 5 characters)';
    if (t.length > 500) return 'Keep it under 500 characters';
    return null;
  }

  static String? planName(String? v) {
    final t = v?.trim() ?? '';
    if (t.length < 2 || t.length > 60) return 'Use 2–60 characters';
    return null;
  }

  static String? planPeriod(int months) =>
      months < 1 || months > 12 ? 'Choose 1 to 12 months' : null;

  static String? planPrice(String? v) {
    final n = double.tryParse((v ?? '').replaceAll(',', '').trim());
    if (n == null || n <= 0) return 'Enter a price above zero';
    if (n > 100000000) return 'That price looks too high';
    return null;
  }

  static String? httpsUrl(String? v, {bool required = false}) {
    final t = v?.trim() ?? '';
    if (t.isEmpty) return required ? 'Enter a link' : null;
    final uri = Uri.tryParse(t);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      return 'Use a full https:// link';
    }
    return null;
  }

  static String? adTitle(String? v) {
    final t = v?.trim() ?? '';
    if (t.length < 3 || t.length > 80) return 'Use 3–80 characters';
    return null;
  }

  static String? adBody(String? v) =>
      (v?.trim().length ?? 0) > 200 ? 'Keep it under 200 characters' : null;

  static List<String> adErrors(Advertisement ad) => [
    ?adTitle(ad.title),
    ?adBody(ad.body),
    ?httpsUrl(ad.imageUrl),
    ?httpsUrl(ad.targetUrl),
    if (!ad.endsAt.isAfter(ad.startsAt))
      'The campaign must end after it starts',
  ];

  static String? announcement(String? v) =>
      (v?.trim().length ?? 0) > 200 ? 'Keep it under 200 characters' : null;

  /// Push announcement title (matches admin_send_announcement()).
  static String? announcementTitle(String? v) {
    final t = v?.trim() ?? '';
    if (t.length < 3 || t.length > 80) return 'Use 3–80 characters';
    return null;
  }

  static String? announcementBody(String? v) {
    final t = v?.trim() ?? '';
    if (t.isEmpty) return 'Write a message';
    if (t.length > 300) return 'Keep it under 300 characters';
    return null;
  }

  static List<String> announcementErrors({
    required AnnouncementAudience audience,
    required String title,
    required String body,
    required AnnouncementLink link,
  }) => [
    ?announcementTitle(title),
    ?announcementBody(body),
    if (link.agentsOnly && audience != AnnouncementAudience.agents)
      'That screen is only for agents',
  ];
}
