import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/adaptive_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/feedback_widgets.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../core/widgets/success_panel.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/enums/verification_enums.dart';
import '../../../../shared/models/paid_placement.dart';
import '../../../../shared/models/verification.dart';
import '../../domain/paid_placement_repository.dart';
import '../../providers/promotions_providers.dart';

/// Pays for an approved request. Resolves to true once the payment is
/// confirmed by the backend.
Future<bool> showPaymentSheet(BuildContext context, PaidRequest request) =>
    showCheckout(context, PaymentItem.request(request));

/// Pays for [item]. Resolves to true once the payment is confirmed by the
/// backend.
Future<bool> showCheckout(BuildContext context, PaymentItem item) async {
  var paid = false;
  await showAdaptiveSheet<void>(
    context,
    maxDialogWidth: 480,
    builder: (_) => PaymentSheet(item: item, onPaid: () => paid = true),
  );
  return paid;
}

/// What's being paid for, as the checkout shows it. The amount shown is
/// for information: the backend sets the real charge.
class PaymentItem {
  const PaymentItem({
    required this.purpose,
    required this.id,
    required this.title,
    required this.amount,
    required this.rows,
    required this.successTitle,
    required this.successMessage,
    this.planId,
  });

  factory PaymentItem.request(PaidRequest r) => PaymentItem(
    purpose: r.purpose,
    id: r.id,
    title: r.title,
    amount: r.amount,
    rows: [
      (
        'Placement',
        switch (r) {
          ListingPromotion(:final kind) => '${kind.label} listing',
          AdApplication(:final placement) => 'Advert · ${placement.label}',
        },
      ),
      ('Duration', '${r.weeks} week${r.weeks == 1 ? '' : 's'}'),
      ('Starts', 'As soon as payment is confirmed'),
    ],
    successTitle: 'You’re live',
    successMessage: switch (r) {
      ListingPromotion(:final kind, :final weeks) =>
        'Your listing is ${kind.label.toLowerCase()} for $weeks '
            'week${weeks == 1 ? '' : 's'}. You’ll find the details '
            'under Promotions.',
      AdApplication(:final weeks) =>
        'Your advert runs for $weeks week${weeks == 1 ? '' : 's'}. '
            'Track it under Account → Adverts.',
    },
  );

  /// One period (a month, three months…) of an agent's verification plan.
  factory PaymentItem.subscription(
    AgentSubscription subscription,
    SubscriptionPlan plan, {
    DateTime? now,
  }) {
    final at = now ?? DateTime.now();
    final running =
        subscription.effectiveStatus(at) == SubscriptionStatus.active &&
        subscription.currentPeriodEnd != null;
    final switching = plan.id != subscription.planId;
    return PaymentItem(
      purpose: PaymentPurpose.subscription,
      id: subscription.id,
      planId: plan.id,
      title: '${plan.name} · verification plan',
      amount: plan.monthlyPrice,
      rows: [
        ('Plan', '${plan.name} · ${Formatters.naira(plan.monthlyPrice)}'),
        if (switching) ('Change', 'Switches your plan from this month'),
        ('Covers', plan.coversLabel),
        (
          'Starts',
          running
              ? 'When your current period ends '
                    '(${Formatters.date(subscription.currentPeriodEnd!)})'
              : 'As soon as payment is confirmed',
        ),
      ],
      successTitle: running ? 'Subscription renewed' : 'Subscription active',
      successMessage: running
          ? 'You’ve added another ${plan.periodLabel}. Your verified badge stays on '
                'your profile and listings.'
          : 'Your verified badge shows on your profile and listings, and '
                'your listings rank higher in search.',
    );
  }

  final PaymentPurpose purpose;
  final String id;
  final String title;
  final double amount;

  /// Summary lines above the total.
  final List<(String, String)> rows;
  final String successTitle;
  final String successMessage;

  /// For a subscription: the plan being paid for.
  final String? planId;
}

enum _Stage { summary, starting, waiting, checking, done }

class PaymentSheet extends ConsumerStatefulWidget {
  const PaymentSheet({super.key, required this.item, this.onPaid});

  final PaymentItem item;

  /// Called once the payment is confirmed.
  final VoidCallback? onPaid;

  @override
  ConsumerState<PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState extends ConsumerState<PaymentSheet> {
  _Stage _stage = _Stage.summary;
  PaymentCheckout? _checkout;
  String? _error;
  String? _info;

  PaymentItem get _r => widget.item;

  Future<void> _start() async {
    final gateway = ref.read(paymentGatewayProvider);
    setState(() {
      _stage = _Stage.starting;
      _error = null;
      _info = null;
    });
    try {
      final checkout = await gateway.startCheckout(
        _r.purpose,
        _r.id,
        planId: _r.planId,
      );
      _checkout = checkout;
      if (gateway.isDemo || checkout.authorizationUrl == null) {
        await _check();
        return;
      }
      await _openCheckout();
      if (mounted) setState(() => _stage = _Stage.waiting);
    } catch (e) {
      if (mounted) {
        setState(() {
          _stage = _Stage.summary;
          _error = describeError(e);
        });
      }
    }
  }

  Future<void> _openCheckout() async {
    final url = _checkout?.authorizationUrl;
    if (url == null) return;
    final ok = await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      setState(() => _error = 'We couldn’t open the payment page.');
    }
  }

  Future<void> _check() async {
    final reference = _checkout?.reference;
    if (reference == null) return;
    setState(() {
      _stage = _Stage.checking;
      _error = null;
      _info = null;
    });
    try {
      final outcome = await ref.read(paymentGatewayProvider).confirm(reference);
      if (!mounted) return;
      switch (outcome) {
        case PaymentOutcome.succeeded:
          refreshPaidPlacements(ref.invalidate);
          widget.onPaid?.call();
          setState(() => _stage = _Stage.done);
        case PaymentOutcome.pending:
          setState(() {
            _stage = _Stage.waiting;
            _info =
                'We haven’t received confirmation from Paystack yet. '
                'If you’ve finished paying, give it a moment and check again.';
          });
        case PaymentOutcome.failed:
          setState(() {
            _stage = _Stage.summary;
            _checkout = null;
            _error = 'The payment didn’t go through. You haven’t been charged.';
          });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _stage = _checkout?.authorizationUrl == null
              ? _Stage.summary
              : _Stage.waiting;
          _error = describeError(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final demo = ref.watch(paymentGatewayProvider).isDemo;
    return SheetScaffold(
      title: switch (_stage) {
        _Stage.done => 'Payment received',
        _Stage.waiting || _Stage.checking => 'Finish paying',
        _ => 'Checkout',
      },
      subtitle: _stage == _Stage.done ? null : _r.title,
      footer: _footer(demo),
      child: AnimatedSwitcher(
        duration: reduceMotion(context) ? Duration.zero : AppDurations.slow,
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, a) => FadeTransition(
          opacity: a,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, 0.04),
              end: Offset.zero,
            ).animate(a),
            child: child,
          ),
        ),
        child: KeyedSubtree(
          key: ValueKey(_stage == _Stage.checking ? _Stage.waiting : _stage),
          child: _body(demo),
        ),
      ),
    );
  }

  Widget? _footer(bool demo) {
    switch (_stage) {
      case _Stage.done:
        // The success panel has its own Done button.
        return null;
      case _Stage.waiting:
      case _Stage.checking:
        return AppButton(
          key: const Key('check-payment'),
          label: 'I’ve paid, check now',
          icon: Icons.refresh_rounded,
          expand: true,
          isLoading: _stage == _Stage.checking,
          onPressed: _stage == _Stage.checking ? null : _check,
        );
      case _Stage.summary:
      case _Stage.starting:
        return AppButton(
          key: const Key('confirm-payment'),
          label: 'Pay ${Formatters.naira(_r.amount)}',
          icon: Icons.lock_outline_rounded,
          expand: true,
          isLoading: _stage == _Stage.starting,
          onPressed: _stage == _Stage.starting ? null : _start,
        );
    }
  }

  Widget _body(bool demo) {
    final banners = [
      if (_error != null) ...[
        ErrorBanner(message: _error!),
        const SizedBox(height: AppSpacing.md),
      ],
      if (_info != null) ...[
        _Notice(icon: Icons.hourglass_top_rounded, message: _info!),
        const SizedBox(height: AppSpacing.md),
      ],
    ];
    switch (_stage) {
      case _Stage.done:
        return SuccessPanel(title: _r.successTitle, message: _r.successMessage);
      case _Stage.waiting:
      case _Stage.checking:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ...banners,
            const SizedBox(height: AppSpacing.md),
            Center(
              child: SizedBox(
                width: 84,
                height: 84,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    PulseRing(color: context.colors.primary, size: 84),
                    Icon(
                      Icons.credit_card_rounded,
                      size: 30,
                      color: context.colors.primary,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Complete the payment on Paystack',
              textAlign: TextAlign.center,
              style: context.text.titleMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'We opened Paystack’s secure page in your browser. When '
              'you’re done, come back here and check your payment.',
              textAlign: TextAlign.center,
              style: context.text.bodyMedium?.copyWith(
                color: context.tokens.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Center(
              child: TextButton.icon(
                onPressed: _stage == _Stage.checking ? null : _openCheckout,
                icon: const Icon(Icons.open_in_new_rounded, size: 16),
                label: const Text('Reopen payment page'),
              ),
            ),
          ],
        );
      case _Stage.summary:
      case _Stage.starting:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ...banners,
            Reveal(
              offset: const Offset(0, 12),
              child: _Summary(item: _r),
            ),
            const SizedBox(height: AppSpacing.lg),
            _Notice(
              icon: demo ? Icons.science_outlined : Icons.lock_outline_rounded,
              message: demo
                  ? 'Demo checkout: no card is charged. Confirming activates '
                        'it straight away.'
                  : 'You’ll pay on Paystack’s secure page. Landora never '
                        'sees your card details.',
            ),
          ],
        );
    }
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.item});

  final PaymentItem item;

  @override
  Widget build(BuildContext context) {
    final r = item;
    Widget row(String label, String value, {bool strong = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: strong
                  ? context.text.titleSmall
                  : context.text.bodyMedium?.copyWith(
                      color: context.tokens.textSecondary,
                    ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Flexible(
            flex: 2,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: strong
                  ? context.text.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    )
                  : context.text.bodyMedium,
            ),
          ),
        ],
      ),
    );
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: AppRadius.brLg,
        border: Border.all(color: context.tokens.border),
      ),
      child: Column(
        children: [
          for (final (label, value) in r.rows) row(label, value),
          const Divider(height: AppSpacing.xl),
          row('Total', Formatters.naira(r.amount), strong: true),
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: context.tokens.subtleSurface,
        borderRadius: AppRadius.brMd,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: context.colors.primary),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: Text(message, style: context.text.bodySmall)),
        ],
      ),
    );
  }
}
