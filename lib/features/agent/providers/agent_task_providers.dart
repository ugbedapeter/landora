import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router/route_names.dart';
import '../../../shared/enums/inspection_status.dart';
import '../../../shared/enums/listing_status.dart';
import '../../../shared/enums/verification_enums.dart';
import '../../../shared/models/paid_placement.dart';
import '../../../shared/models/verification.dart';
import '../../authentication/providers/auth_providers.dart';
import '../../inspections/providers/inspection_providers.dart';
import '../../listings/providers/listing_providers.dart';
import '../../messaging/providers/messaging_providers.dart';
import '../../notifications/providers/notification_providers.dart';
import '../../promotions/providers/promotions_providers.dart';
import '../../verification/providers/verification_providers.dart';
import 'agent_providers.dart';

/// What's waiting on the signed-in agent, per workspace page.
class AgentTasks {
  const AgentTasks({
    this.messages = 0,
    this.inspections = 0,
    this.listings = 0,
    this.promotions = 0,
    this.verification = 0,
  });

  /// Unread messages.
  final int messages;

  /// Inspection requests waiting for a reply.
  final int inspections;

  /// Listings the review team sent back for changes.
  final int listings;

  /// Approved boosts waiting for payment.
  final int promotions;

  /// 1 when the plan needs paying or renewing, or the application needs
  /// changes.
  final int verification;

  /// Everything except messages, which have their own tab.
  int get workspace => inspections + listings + promotions + verification;

  int get total => messages + workspace;

  /// The count for an agent workspace page, by route name.
  int forRoute(String routeName) => switch (routeName) {
    RouteNames.agentMessages => messages,
    RouteNames.agentInspections => inspections,
    RouteNames.agentListings => listings,
    RouteNames.agentPromotions => promotions,
    RouteNames.agentVerification => verification,
    _ => 0,
  };
}

/// Live task counts for the agent's navigation badges.
///
/// Messages and promotions update through their own live streams. The
/// other sources reload whenever a new notification arrives, because every
/// change that creates a task (an inspection request, a listing sent back,
/// a plan about to end) also notifies the agent.
final agentTasksProvider = Provider.autoDispose<AgentTasks>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null || !user.isAgent) return const AgentTasks();

  ref.listen(notificationsProvider, (previous, next) {
    final before = previous?.value?.length;
    final after = next.value?.length;
    if (before != null && after != null && after > before) {
      ref
        ..invalidate(agentInspectionsProvider)
        ..invalidate(myListingsProvider)
        ..invalidate(mySubscriptionProvider)
        ..invalidate(myVerificationProvider)
        ..invalidate(myAgentProfileProvider);
    }
  });

  final now = DateTime.now();
  final inspections =
      ref
          .watch(agentInspectionsProvider)
          .value
          ?.where((i) => i.status == InspectionStatus.pending)
          .length ??
      0;
  final listings =
      ref
          .watch(myListingsProvider)
          .value
          ?.where((p) => p.status == ListingStatus.rejected)
          .length ??
      0;
  final promotions =
      ref
          .watch(myPromotionsProvider)
          .value
          ?.where((p) => p.status == PaidRequestStatus.approved)
          .length ??
      0;
  final subscription = ref.watch(mySubscriptionProvider).value;
  final application = ref.watch(myVerificationProvider).value;
  final verification =
      (subscription?.needsAttention(now) ?? false) ||
          application?.status == VerificationStatus.rejected
      ? 1
      : 0;

  return AgentTasks(
    messages: ref.watch(unreadMessagesProvider),
    inspections: inspections,
    listings: listings,
    promotions: promotions,
    verification: verification,
  );
});
