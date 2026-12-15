import 'package:flutter_test/flutter_test.dart';
import 'package:landora/features/promotions/presentation/widgets/payment_sheet.dart';
import 'package:landora/features/verification/presentation/widgets/subscription_card.dart';
import 'package:landora/shared/data/demo/demo_store.dart';
import 'package:landora/shared/data/demo/demo_subscriptions.dart';
import 'package:landora/shared/enums/verification_enums.dart';
import 'package:landora/shared/models/verification.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/test_app.dart';

const _monthly = SubscriptionPlan(
  id: 'm',
  name: 'Monthly',
  monthlyPrice: 15000,
);
const _quarterly = SubscriptionPlan(
  id: 'q',
  name: '3 Months plan',
  monthlyPrice: 20000,
  periodMonths: 3,
);

void main() {
  group('plan periods', () {
    test('describe how long one payment lasts', () {
      expect(planPrice(_monthly), '₦15,000 / month');
      expect(planPrice(_quarterly), '₦20,000 / 3 months');
      expect(_quarterly.coversLabel, '3 months');
      expect(_monthly.coversLabel, '1 month');
      // Bad data never gives a zero-length plan.
      expect(_monthly.copyWith(periodMonths: 0).months, 1);
    });

    test('a 3-month period ends three calendar months later', () {
      expect(
        _quarterly.periodEnd(DateTime(2026, 12, 8, 12)),
        DateTime(2027, 3, 8, 12),
      );
      expect(
        _monthly.periodEnd(DateTime(2026, 12, 8, 12)),
        DateTime(2027, 1, 8, 12),
      );
    });

    test('checkout charges once for the whole period', () {
      const sub = AgentSubscription(
        id: 's',
        agentId: 'a',
        planId: 'q',
        status: SubscriptionStatus.pendingPayment,
      );
      final item = PaymentItem.subscription(sub, _quarterly);
      expect(item.amount, 20000);
      expect(item.rows, contains(('Covers', '3 months')));
    });

    test('in the demo, ₦20,000 pays for 3 months and renewals stack', () {
      final store = DemoStore(latency: Duration.zero);
      const agent = 'agt-1'; // Plan awaiting payment in the seed.
      final plan = store.plans.firstWhere((p) => p.id == 'plan-monthly-20000');
      expect(plan.monthlyPrice, 20000);
      expect(plan.periodMonths, 3);

      final now = DateTime(2026, 12, 8, 12);
      final id = store.subscriptions[agent]!.id;
      activateDemoSubscription(
        store,
        agent,
        id,
        now: now,
        planId: 'plan-monthly-20000',
      );
      var sub = store.subscriptions[agent]!;
      expect(sub.status, SubscriptionStatus.active);
      expect(sub.planId, 'plan-monthly-20000');
      expect(sub.currentPeriodEnd, DateTime(2027, 3, 8, 12));

      // Renewing early adds another 3 months after the current end.
      activateDemoSubscription(store, agent, id, now: now);
      sub = store.subscriptions[agent]!;
      expect(sub.currentPeriodEnd, DateTime(2027, 6, 8, 12));
    });
  });

  testWidgets('the 3-month plan reads as one payment for 3 months', (
    tester,
  ) async {
    final store = DemoStore(latency: Duration.zero);
    const agent = 'agt-2';
    store.applications[agent] = const VerificationApplication(
      id: 'ver-2',
      agentId: agent,
      status: VerificationStatus.approved,
      planId: 'plan-monthly-20000',
    );
    store.subscriptions[agent] = const AgentSubscription(
      id: 'sub-agt-2',
      agentId: agent,
      planId: 'plan-monthly-20000',
      status: SubscriptionStatus.pendingPayment,
    );
    await openAt(
      tester,
      '/agent/verification',
      size: desktop,
      signedInAs: agentEmail,
      store: store,
    );
    expect(find.text('3 months plan'), findsOneWidget);
    expect(find.textContaining('₦20,000 / 3 months'), findsWidgets);

    final pay = find.byKey(const Key('pay-subscription'));
    await tester.ensureVisible(pay);
    await tester.tap(pay);
    await settle(tester);
    expect(find.text('Covers'), findsOneWidget);
    expect(find.text('3 months'), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirm-payment')));
    await settle(tester);
    await tester.tap(find.text('Done'));
    await settle(tester);

    final sub = store.subscriptions[agent]!;
    expect(sub.status, SubscriptionStatus.active);
    final days = sub.currentPeriodEnd!.difference(DateTime.now()).inDays;
    expect(days, inInclusiveRange(88, 92));
    expect(tester.takeException(), isNull);
  });

  testWidgets('admins set how many months a plan covers', (tester) async {
    final store = DemoStore(latency: Duration.zero);
    await openAdminAt(tester, '/admin/settings', store: store);
    final edit = find.descendant(
      of: find.byKey(const Key('plan-plan-monthly-15000')),
      matching: find.text('Edit'),
    );
    await tester.ensureVisible(edit);
    await tester.tap(edit);
    await settle(tester);

    await tester.tap(find.byKey(const Key('plan-period')));
    await settle(tester);
    await tester.tap(find.text('6 months').last);
    await settle(tester);
    expect(find.text('Price for 6 months (₦)'), findsOneWidget);
    await tester.tap(find.byKey(const Key('save-plan')));
    await settle(tester);

    final saved = store.plans.firstWhere((p) => p.id == 'plan-monthly-15000');
    expect(saved.periodMonths, 6);
    expect(find.textContaining('₦15,000/6 months'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
