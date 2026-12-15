import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../shared/enums/verification_enums.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/models/verification.dart';
import '../../../agent/providers/agent_providers.dart';
import '../../../platform/providers/platform_providers.dart';
import '../../../promotions/presentation/widgets/payment_sheet.dart';
import '../../providers/verification_providers.dart';

/// "₦20,000 / 3 months" or "₦15,000 / month".
String planPrice(SubscriptionPlan p) =>
    '${Formatters.naira(p.monthlyPrice)} / ${p.periodLabel}';

/// Opens checkout for one period of [subscription] on [plan] and refreshes the
/// agent's plan and badge once it's paid.
Future<void> paySubscription(
  BuildContext context,
  AgentSubscription subscription,
  SubscriptionPlan plan,
) async {
  // Paying can swap the page this card sits on (a paused badge comes
  // back), so hold the container rather than this widget's ref.
  final container = ProviderScope.containerOf(context, listen: false);
  final paid = await showCheckout(
    context,
    PaymentItem.subscription(subscription, plan),
  );
  if (!paid) return;
  container
    ..invalidate(mySubscriptionProvider)
    ..invalidate(myAgentProfileProvider)
    ..invalidate(myVerificationProvider);
}

Color subscriptionColor(BuildContext context, SubscriptionStatus s) =>
    switch (s) {
      SubscriptionStatus.active => AppColors.success,
      SubscriptionStatus.pendingPayment => AppColors.warning,
      SubscriptionStatus.expired => context.colors.error,
      _ => context.tokens.textSecondary,
    };

/// The agent's plan: status, how much of the paid period is left, and a
/// button to pay, renew or continue for another period. When more than one
/// plan is on offer, the agent picks which one the next payment is on.
class SubscriptionCard extends ConsumerStatefulWidget {
  const SubscriptionCard({super.key, required this.subscription});

  final AgentSubscription subscription;

  @override
  ConsumerState<SubscriptionCard> createState() => _SubscriptionCardState();
}

class _SubscriptionCardState extends ConsumerState<SubscriptionCard> {
  /// The plan picked for the next payment; null keeps the current one.
  String? _pickedPlanId;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final sub = widget.subscription;
    final status = sub.effectiveStatus(now);
    final plans = ref.watch(subscriptionPlansProvider).value ?? const [];
    final plan = plans.where((p) => p.id == sub.planId).firstOrNull;
    // What the next payment is on: the agent's pick, else the current
    // plan, else (if it was withdrawn) the first plan on offer.
    final payPlan =
        plans.where((p) => p.id == _pickedPlanId).firstOrNull ??
        plan ??
        plans.firstOrNull;
    final support = ref.watch(platformSettingsProvider).value?.supportEmail;
    final color = subscriptionColor(context, status);
    final left = sub.daysLeft(now);
    final start = sub.currentPeriodStart;
    final end = sub.currentPeriodEnd;
    final progress =
        status == SubscriptionStatus.active &&
            start != null &&
            end != null &&
            end.isAfter(start)
        ? (now.difference(start).inMinutes / end.difference(start).inMinutes)
              .clamp(0.0, 1.0)
        : null;

    final message = switch (status) {
      SubscriptionStatus.pendingPayment =>
        'Pay for your plan to keep your verified badge and the '
            'higher ranking it gives your listings.',
      SubscriptionStatus.active when sub.endsSoon(now) =>
        'Your plan ends ${left == 1 ? 'tomorrow' : 'in $left days'}. Renew '
            'now to keep your badge without a break.',
      SubscriptionStatus.active =>
        end == null
            ? 'Your plan is active.'
            : 'Paid until ${Formatters.date(end)}. If you renew early, '
                  'the new period starts after that date.',
      SubscriptionStatus.expired =>
        'Your plan has ended, so your verified badge is paused. Renew to '
            'bring it back straight away.',
      SubscriptionStatus.cancelled =>
        'This plan was cancelled by the Landora team. Contact support to '
            'reopen it.',
      SubscriptionStatus.none => 'No plan yet.',
    };

    final canPay = payPlan != null && sub.canPay(now);
    final choosePlan = canPay && (plans.length > 1 || payPlan.id != sub.planId);
    final label = switch (status) {
      SubscriptionStatus.pendingPayment => 'Pay',
      SubscriptionStatus.expired => 'Renew',
      _ => 'Continue for another ${payPlan?.periodLabel ?? 'month'} ·',
    };

    return AnimatedContainer(
      key: const Key('subscription-card'),
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: AppRadius.brLg,
        border: Border.all(
          color: sub.needsAttention(now)
              ? color.withValues(alpha: 0.5)
              : context.tokens.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: AppRadius.brMd,
                ),
                child: Icon(Icons.workspace_premium_outlined, color: color),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      plan == null || plan.months == 1
                          ? 'Monthly plan'
                          : '${plan.coversLabel} plan',
                      style: context.text.titleMedium,
                    ),
                    Text(
                      plan == null
                          ? 'Verification subscription'
                          : '${plan.name} · ${planPrice(plan)}',
                      style: context.text.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Container(
                key: const Key('subscription-status'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: AppRadius.brPill,
                ),
                child: Text(
                  status.label,
                  style: context.text.labelSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (progress != null) ...[
            const SizedBox(height: AppSpacing.lg),
            ClipRRect(
              borderRadius: AppRadius.brPill,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: progress),
                duration: reduceMotion(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 900),
                curve: Curves.easeOutCubic,
                builder: (_, v, _) => LinearProgressIndicator(
                  value: v,
                  minHeight: 8,
                  color: color,
                  backgroundColor: context.tokens.subtleSurface,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Expanded(
                  child: Text(
                    left == null ? '' : '$left day${left == 1 ? '' : 's'} left',
                    style: context.text.labelSmall,
                  ),
                ),
                if (end != null)
                  Text(
                    'Ends ${Formatters.date(end)}',
                    style: context.text.labelSmall,
                  ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Text(message, style: context.text.bodyMedium),
          if (status == SubscriptionStatus.cancelled &&
              support != null &&
              support.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            SelectableText(support, style: context.text.labelLarge),
          ],
          if (canPay) ...[
            if (choosePlan) ...[
              const SizedBox(height: AppSpacing.lg),
              Text(
                status == SubscriptionStatus.active
                    ? 'Plan for your next payment'
                    : 'Choose your plan',
                style: context.text.titleSmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final p in plans)
                    _PlanOption(
                      key: Key('renew-plan-${p.id}'),
                      plan: p,
                      current: p.id == sub.planId,
                      selected: p.id == payPlan.id,
                      onTap: () => setState(() => _pickedPlanId = p.id),
                    ),
                ],
              ),
              if (payPlan.id != sub.planId) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Your plan switches to ${planPrice(payPlan)} once this '
                  'payment is confirmed.',
                  style: context.text.bodySmall,
                ),
              ],
            ],
            const SizedBox(height: AppSpacing.lg),
            Align(
              alignment: Alignment.centerLeft,
              child: _PayButton(
                key: const Key('pay-subscription'),
                emphasised: sub.needsAttention(now),
                label: '$label ${Formatters.naira(payPlan.monthlyPrice)}',
                onPressed: () => paySubscription(context, sub, payPlan),
              ),
            ),
          ] else if (status == SubscriptionStatus.active && end != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'You can renew from '
              '${Formatters.date(end.subtract(subscriptionMaxPaidAhead))}.',
              style: context.text.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}

/// One plan the agent can renew on: its price, name and description.
class _PlanOption extends StatelessWidget {
  const _PlanOption({
    super.key,
    required this.plan,
    required this.current,
    required this.selected,
    required this.onTap,
  });

  final SubscriptionPlan plan;
  final bool current;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primary = context.colors.primary;
    return Semantics(
      selected: selected,
      button: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 180, maxWidth: 280),
        child: Material(
          color: selected
              ? primary.withValues(alpha: 0.08)
              : context.colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.brMd,
            side: BorderSide(
              color: selected ? primary : context.tokens.border,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: InkWell(
            borderRadius: AppRadius.brMd,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    selected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    size: 20,
                    color: selected ? primary : context.tokens.textSecondary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(planPrice(plan), style: context.text.titleSmall),
                        Text(
                          current ? '${plan.name} · current' : plan.name,
                          style: context.text.bodySmall,
                        ),
                        if (plan.description case final d?
                            when d.trim().isNotEmpty)
                          Text(
                            d,
                            style: context.text.bodySmall?.copyWith(
                              color: context.tokens.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PayButton extends StatelessWidget {
  const _PayButton({
    super.key,
    required this.emphasised,
    required this.label,
    required this.onPressed,
  });

  final bool emphasised;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    const icon = Icon(Icons.lock_outline_rounded, size: 18);
    final text = Text(label, maxLines: 2, textAlign: TextAlign.center);
    return emphasised
        ? FilledButton.icon(onPressed: onPressed, icon: icon, label: text)
        : FilledButton.tonalIcon(onPressed: onPressed, icon: icon, label: text);
  }
}

/// A slim prompt for the dashboard when the plan needs paying or renewing.
class SubscriptionReminder extends ConsumerWidget {
  const SubscriptionReminder({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sub = ref.watch(mySubscriptionProvider).value;
    final now = DateTime.now();
    final show = sub != null && sub.needsAttention(now);
    return AnimatedSize(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: !show
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xl),
              child: Reveal(child: _ReminderBody(subscription: sub)),
            ),
    );
  }
}

class _ReminderBody extends StatelessWidget {
  const _ReminderBody({required this.subscription});
  final AgentSubscription subscription;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final status = subscription.effectiveStatus(now);
    final left = subscription.daysLeft(now);
    final color = subscriptionColor(context, status);
    final (title, body) = switch (status) {
      SubscriptionStatus.pendingPayment => (
        'Activate your plan',
        'Pay for your plan to keep your verified badge.',
      ),
      SubscriptionStatus.expired => (
        'Your plan has ended',
        'Your verified badge is paused until you renew.',
      ),
      _ => (
        'Your plan ends ${left == 1 ? 'tomorrow' : 'in $left days'}',
        'Renew now to keep your badge and ranking.',
      ),
    };
    return Material(
      key: const Key('subscription-reminder'),
      color: color.withValues(alpha: 0.1),
      borderRadius: AppRadius.brLg,
      child: InkWell(
        borderRadius: AppRadius.brLg,
        onTap: () => context.goNamed(RouteNames.agentVerification),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            children: [
              Icon(Icons.workspace_premium_outlined, color: color),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: context.text.titleSmall),
                    Text(body, style: context.text.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Icon(Icons.chevron_right_rounded, color: color),
            ],
          ),
        ),
      ),
    );
  }
}
