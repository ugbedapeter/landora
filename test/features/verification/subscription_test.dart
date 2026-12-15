import 'package:flutter_test/flutter_test.dart';
import 'package:landora/core/errors/failure.dart';
import 'package:landora/features/promotions/data/paid_placement_repositories.dart';
import 'package:landora/features/promotions/domain/paid_placement_repository.dart';
import 'package:landora/shared/data/demo/demo_store.dart';
import 'package:landora/shared/data/demo/demo_subscriptions.dart';
import 'package:landora/shared/enums/user_role.dart';
import 'package:landora/shared/enums/verification_enums.dart';
import 'package:landora/shared/models/app_user.dart';
import 'package:landora/shared/models/paid_placement.dart';
import 'package:landora/shared/models/verification.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/test_app.dart';

const _agent = 'agt-1'; // Verified in the demo seed, plan awaiting payment.
const _user = AppUser(
  id: _agent,
  email: 'amaka@example.com',
  fullName: 'Amaka',
  role: UserRole.agent,
);

void main() {
  group('subscription terms', () {
    final now = DateTime(2026, 12, 8, 12);
    AgentSubscription sub(SubscriptionStatus s, {DateTime? end}) =>
        AgentSubscription(
          id: 's',
          agentId: _agent,
          planId: 'p',
          status: s,
          currentPeriodStart: end?.subtract(const Duration(days: 30)),
          currentPeriodEnd: end,
        );

    test('an active plan past its end reads as expired', () {
      final s = sub(
        SubscriptionStatus.active,
        end: now.subtract(const Duration(minutes: 1)),
      );
      expect(s.effectiveStatus(now), SubscriptionStatus.expired);
      expect(s.canPay(now), isTrue);
      expect(s.needsAttention(now), isTrue);
    });

    test('a plan ending within a week needs attention', () {
      final soon = sub(
        SubscriptionStatus.active,
        end: now.add(const Duration(days: 3)),
      );
      expect(soon.daysLeft(now), 3);
      expect(soon.endsSoon(now), isTrue);
      expect(soon.needsAttention(now), isTrue);
      expect(soon.canPay(now), isTrue);
    });

    test('a plan paid well ahead can’t be paid again yet', () {
      final ahead = sub(
        SubscriptionStatus.active,
        end: now.add(const Duration(days: 50)),
      );
      expect(ahead.needsAttention(now), isFalse);
      expect(ahead.canPay(now), isFalse);
    });

    test('cancelled plans are reopened by the team, not by paying', () {
      expect(sub(SubscriptionStatus.cancelled).canPay(now), isFalse);
    });
  });

  group('demo payments', () {
    late DemoStore store;
    late DemoPaymentGateway gateway;

    setUp(() {
      store = DemoStore(latency: Duration.zero);
      gateway = DemoPaymentGateway(store, actor: () => _user);
    });

    Future<void> pay() async {
      final sub = store.subscriptions[_agent]!;
      final checkout = await gateway.startCheckout(
        PaymentPurpose.subscription,
        sub.id,
      );
      expect(checkout.amount, 15000, reason: 'the plan’s monthly price');
      expect(
        await gateway.confirm(checkout.reference),
        PaymentOutcome.succeeded,
      );
    }

    test('paying activates the plan for a month', () async {
      await pay();
      final sub = store.subscriptions[_agent]!;
      expect(sub.status, SubscriptionStatus.active);
      final days = sub.currentPeriodEnd!.difference(DateTime.now()).inDays;
      expect(days, inInclusiveRange(27, 31));
      expect(store.agents[_agent]!.isVerified, isTrue);
    });

    test('renewing early adds a month to the end', () async {
      final end = DateTime.now().add(const Duration(days: 5));
      store.subscriptions[_agent] = store.subscriptions[_agent]!.copyWith(
        status: SubscriptionStatus.active,
        currentPeriodStart: end.subtract(const Duration(days: 30)),
        currentPeriodEnd: end,
      );
      await pay();
      final sub = store.subscriptions[_agent]!;
      expect(
        sub.currentPeriodEnd!.difference(end).inDays,
        inInclusiveRange(28, 31),
      );
      expect(store.notifications.first.title, 'Your subscription is renewed');
    });

    test('expiry pauses the badge and paying again restores it', () async {
      store.subscriptions[_agent] = store.subscriptions[_agent]!.copyWith(
        status: SubscriptionStatus.active,
        currentPeriodEnd: DateTime.now().subtract(const Duration(hours: 1)),
      );
      expect(expireDemoSubscriptions(store), 1);
      expect(store.subscriptions[_agent]!.status, SubscriptionStatus.expired);
      expect(store.agents[_agent]!.isVerified, isFalse);

      await pay();
      expect(store.subscriptions[_agent]!.status, SubscriptionStatus.active);
      expect(store.agents[_agent]!.isVerified, isTrue);
    });

    test('cancelled plans can’t be paid for', () async {
      store.subscriptions[_agent] = store.subscriptions[_agent]!.copyWith(
        status: SubscriptionStatus.cancelled,
      );
      await expectLater(
        gateway.startCheckout(
          PaymentPurpose.subscription,
          store.subscriptions[_agent]!.id,
        ),
        throwsA(isA<ValidationFailure>()),
      );
    });

    test('renewing on another plan charges and switches to it', () async {
      final sub = store.subscriptions[_agent]!;
      expect(sub.planId, 'plan-monthly-15000');
      final checkout = await gateway.startCheckout(
        PaymentPurpose.subscription,
        sub.id,
        planId: 'plan-monthly-20000',
      );
      expect(checkout.amount, 20000);
      // Nothing changes until the payment is confirmed.
      expect(store.subscriptions[_agent]!.planId, 'plan-monthly-15000');
      await gateway.confirm(checkout.reference);
      final after = store.subscriptions[_agent]!;
      expect(after.planId, 'plan-monthly-20000');
      expect(after.status, SubscriptionStatus.active);
    });

    test('a withdrawn plan can’t be picked', () async {
      final i = store.plans.indexWhere((p) => p.id == 'plan-monthly-20000');
      store.plans[i] = store.plans[i].copyWith(isActive: false);
      await expectLater(
        gateway.startCheckout(
          PaymentPurpose.subscription,
          store.subscriptions[_agent]!.id,
          planId: 'plan-monthly-20000',
        ),
        throwsA(isA<ValidationFailure>()),
      );
    });

    test('agents can only pay for their own plan', () async {
      await expectLater(
        gateway.startCheckout(PaymentPurpose.subscription, 'sub-agt-3'),
        throwsA(isA<NotFoundFailure>()),
      );
    });
  });

  testWidgets('an agent pays for their plan from the verification page', (
    tester,
  ) async {
    final store = DemoStore(latency: Duration.zero);
    const agent = 'agt-2'; // The signed-in demo agent.
    store.agents[agent] = store.agents[agent]!.copyWith(
      isVerified: true,
      verifiedAt: DateTime(2026, 12, 1),
    );
    store.applications[agent] = const VerificationApplication(
      id: 'ver-2',
      agentId: agent,
      status: VerificationStatus.approved,
      planId: 'plan-monthly-15000',
    );
    store.subscriptions[agent] = const AgentSubscription(
      id: 'sub-agt-2',
      agentId: agent,
      planId: 'plan-monthly-15000',
      status: SubscriptionStatus.pendingPayment,
    );

    await openAt(
      tester,
      '/agent/verification',
      size: desktop,
      signedInAs: agentEmail,
      store: store,
    );
    expect(find.byKey(const Key('subscription-card')), findsOneWidget);
    expect(find.text('Awaiting payment'), findsOneWidget);

    final pay = find.byKey(const Key('pay-subscription'));
    await tester.ensureVisible(pay);
    await tester.tap(pay);
    await settle(tester);
    expect(find.text('Checkout'), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirm-payment')));
    await settle(tester);
    expect(find.text('Subscription active'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await settle(tester);

    expect(store.subscriptions[agent]!.status, SubscriptionStatus.active);
    expect(find.text('Active'), findsOneWidget);
    // The next month can be added any time before this one ends.
    expect(find.textContaining('Continue for another month'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an expired agent renews on a different plan', (tester) async {
    final store = DemoStore(latency: Duration.zero);
    const agent = 'agt-2';
    store.applications[agent] = const VerificationApplication(
      id: 'ver-2',
      agentId: agent,
      status: VerificationStatus.approved,
      planId: 'plan-monthly-20000',
    );
    store.subscriptions[agent] = AgentSubscription(
      id: 'sub-agt-2',
      agentId: agent,
      planId: 'plan-monthly-20000',
      status: SubscriptionStatus.expired,
      currentPeriodEnd: DateTime.now().subtract(const Duration(days: 2)),
    );

    await openAt(
      tester,
      '/agent/verification',
      size: desktop,
      signedInAs: agentEmail,
      store: store,
    );
    expect(find.textContaining('Renew ₦20,000'), findsOneWidget);

    final cheaper = find.byKey(const Key('renew-plan-plan-monthly-15000'));
    await tester.ensureVisible(cheaper);
    await tester.tap(cheaper);
    await settle(tester);
    expect(find.textContaining('Renew ₦15,000'), findsOneWidget);
    expect(find.textContaining('Your plan switches to'), findsOneWidget);

    final pay = find.byKey(const Key('pay-subscription'));
    await tester.ensureVisible(pay);
    await tester.tap(pay);
    await settle(tester);
    expect(find.text('Pay ₦15,000'), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirm-payment')));
    await settle(tester);
    await tester.tap(find.text('Done'));
    await settle(tester);

    expect(store.subscriptions[agent]!.planId, 'plan-monthly-15000');
    expect(store.agents[agent]!.isVerified, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an expired agent can renew from the paused view', (
    tester,
  ) async {
    final store = DemoStore(latency: Duration.zero);
    const agent = 'agt-2';
    store.applications[agent] = const VerificationApplication(
      id: 'ver-2',
      agentId: agent,
      status: VerificationStatus.approved,
      planId: 'plan-monthly-15000',
    );
    store.subscriptions[agent] = AgentSubscription(
      id: 'sub-agt-2',
      agentId: agent,
      planId: 'plan-monthly-15000',
      status: SubscriptionStatus.expired,
      currentPeriodEnd: DateTime.now().subtract(const Duration(days: 2)),
    );

    await openAt(
      tester,
      '/agent/verification',
      size: desktop,
      signedInAs: agentEmail,
      store: store,
    );
    expect(find.byKey(const Key('verification-paused')), findsOneWidget);
    expect(find.textContaining('Renew ₦15,000'), findsOneWidget);

    final pay = find.byKey(const Key('pay-subscription'));
    await tester.ensureVisible(pay);
    await tester.tap(pay);
    await settle(tester);
    await tester.tap(find.byKey(const Key('confirm-payment')));
    await settle(tester);
    await tester.tap(find.text('Done'));
    await settle(tester);

    expect(store.agents[agent]!.isVerified, isTrue);
    expect(find.text('You’re a verified agent'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the plan card fits a phone while a renewal is due', (
    tester,
  ) async {
    final store = DemoStore(latency: Duration.zero);
    const agent = 'agt-2';
    store.agents[agent] = store.agents[agent]!.copyWith(isVerified: true);
    store.applications[agent] = const VerificationApplication(
      id: 'ver-2',
      agentId: agent,
      status: VerificationStatus.approved,
      planId: 'plan-monthly-20000',
    );
    store.subscriptions[agent] = AgentSubscription(
      id: 'sub-agt-2',
      agentId: agent,
      planId: 'plan-monthly-20000',
      status: SubscriptionStatus.active,
      currentPeriodStart: DateTime.now().subtract(const Duration(days: 27)),
      currentPeriodEnd: DateTime.now().add(const Duration(days: 3)),
    );
    await openAt(
      tester,
      '/agent/verification',
      signedInAs: agentEmail,
      store: store,
    );
    final card = find.byKey(const Key('subscription-card'));
    await tester.ensureVisible(card);
    await settle(tester);
    expect(find.text('3 days left'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('pay-subscription')),
        matching: find.textContaining('Continue for another 3 months'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
