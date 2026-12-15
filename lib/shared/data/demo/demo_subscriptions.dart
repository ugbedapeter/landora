import '../../../core/errors/failure.dart';
import '../../enums/notification_type.dart';
import '../../enums/verification_enums.dart';
import '../../models/verification.dart';
import 'demo_store.dart';

/// The verified badge needs an open subscription (mirrors the
/// `sync_verified_badge` trigger): ending it hides the badge, and
/// reopening or paying for it brings the badge back if the application was
/// approved.
void syncDemoVerifiedBadge(
  DemoStore store,
  String agentId, {
  required SubscriptionStatus from,
  required SubscriptionStatus to,
  DateTime? now,
}) {
  final agent = store.agents[agentId];
  if (agent == null || from == to) return;
  if (!to.isOpen && agent.isVerified) {
    store.agents[agentId] = agent.copyWith(isVerified: false, verifiedAt: null);
    store.emit(DemoTable.properties);
    store.notify(
      agentId,
      NotificationType.verification,
      'Your verified badge is paused',
      body: to == SubscriptionStatus.expired
          ? 'Your subscription expired. The badge returns when your plan is renewed.'
          : 'Your subscription was cancelled. The badge returns if your plan is reopened.',
      route: '/agent/verification',
    );
  } else if (to.isOpen &&
      !from.isOpen &&
      !agent.isVerified &&
      // Seeded demo agents were verified without an application on file.
      (store.applications[agentId]?.status ?? VerificationStatus.approved) ==
          VerificationStatus.approved) {
    store.agents[agentId] = agent.copyWith(
      isVerified: true,
      verifiedAt: now ?? DateTime.now(),
    );
    store.emit(DemoTable.properties);
    store.notify(
      agentId,
      NotificationType.verification,
      'Your verified badge is back',
      body: 'Your subscription was reopened.',
      route: '/agent/verification',
    );
  }
}

/// The agent's own subscription with [id] and one period's price on
/// [planId] (default: its current plan), if it can be paid for now
/// (mirrors the `payments` function's checks).
({AgentSubscription subscription, SubscriptionPlan plan, double amount})
demoSubscriptionDue(
  DemoStore store,
  String userId,
  String id, {
  DateTime? now,
  String? planId,
}) {
  final at = now ?? DateTime.now();
  final sub = store.subscriptions[userId];
  if (sub == null || sub.id != id) {
    throw const NotFoundFailure('Subscription not found.');
  }
  if (sub.status == SubscriptionStatus.cancelled) {
    throw const ValidationFailure(
      'This subscription was cancelled. Contact Landora support to reopen it.',
    );
  }
  if (!sub.canPay(at)) {
    throw const ValidationFailure(
      'You’re already paid ahead. You can renew closer to your end date.',
    );
  }
  final switching = planId != null && planId != sub.planId;
  final plan = store.plans
      .where((p) => p.id == (planId ?? sub.planId))
      .firstOrNull;
  // Agents can switch to any plan on offer, never to a withdrawn one.
  if (switching && (plan == null || !plan.isActive)) {
    throw const ValidationFailure('That plan isn’t available any more.');
  }
  if (plan == null || plan.monthlyPrice <= 0) {
    throw const ValidationFailure('This plan has no price set yet.');
  }
  return (subscription: sub, plan: plan, amount: plan.monthlyPrice);
}

/// Records a verified payment (mirrors `activate_subscription_payment`):
/// activates the plan, or adds the paid plan's period (one month, three
/// months…) to the end of a plan that is still running.
void activateDemoSubscription(
  DemoStore store,
  String agentId,
  String subscriptionId, {
  DateTime? now,
  String? planId,
}) {
  final at = now ?? DateTime.now();
  final sub = store.subscriptions[agentId];
  if (sub == null ||
      sub.id != subscriptionId ||
      !{
        SubscriptionStatus.pendingPayment,
        SubscriptionStatus.active,
        SubscriptionStatus.expired,
      }.contains(sub.status)) {
    return;
  }
  final wasActive = sub.effectiveStatus(at) == SubscriptionStatus.active;
  final start = wasActive && sub.currentPeriodEnd != null
      ? sub.currentPeriodEnd!
      : at;
  final paidPlanId = planId ?? sub.planId;
  final plan = store.plans.where((p) => p.id == paidPlanId).firstOrNull;
  final end =
      plan?.periodEnd(start) ??
      DateTime(
        start.year,
        start.month + 1,
        start.day,
        start.hour,
        start.minute,
        start.second,
      );
  store.subscriptions[agentId] = sub.copyWith(
    planId: paidPlanId,
    status: SubscriptionStatus.active,
    currentPeriodStart: wasActive ? (sub.currentPeriodStart ?? start) : start,
    currentPeriodEnd: end,
  );
  store.emit(DemoTable.subscriptions);
  final from = sub.status == SubscriptionStatus.active && !wasActive
      ? SubscriptionStatus.expired
      : sub.status;
  if (from == SubscriptionStatus.active) {
    store.notify(
      agentId,
      NotificationType.subscription,
      'Your subscription is renewed',
      body: 'You’re paid up for another ${plan?.periodLabel ?? 'month'}.',
      route: '/agent/verification',
    );
  } else {
    store.notify(
      agentId,
      NotificationType.subscription,
      'Your subscription is active',
      route: '/agent/verification',
    );
    syncDemoVerifiedBadge(
      store,
      agentId,
      from: from,
      to: SubscriptionStatus.active,
      now: at,
    );
  }
}

/// Expires plans whose paid month has ended (mirrors
/// `expire_due_subscriptions`). Returns how many expired.
int expireDemoSubscriptions(DemoStore store, {DateTime? now}) {
  final at = now ?? DateTime.now();
  var expired = 0;
  for (final entry in store.subscriptions.entries.toList()) {
    final sub = entry.value;
    if (sub.status == SubscriptionStatus.active &&
        sub.effectiveStatus(at) == SubscriptionStatus.expired) {
      store.subscriptions[entry.key] = sub.copyWith(
        status: SubscriptionStatus.expired,
      );
      expired++;
      store.notify(
        entry.key,
        NotificationType.subscription,
        'Your subscription has expired',
        route: '/agent/verification',
      );
      syncDemoVerifiedBadge(
        store,
        entry.key,
        from: SubscriptionStatus.active,
        to: SubscriptionStatus.expired,
        now: at,
      );
    }
  }
  if (expired > 0) store.emit(DemoTable.subscriptions);
  return expired;
}
