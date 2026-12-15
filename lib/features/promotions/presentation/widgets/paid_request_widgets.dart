import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/models/paid_placement.dart';

/// Colour for a request's status, shared by chips and timelines.
Color paidStatusColor(BuildContext context, PaidRequest r, DateTime now) {
  if (r.hasEndedAt(now)) return context.tokens.textSecondary;
  return switch (r.status) {
    PaidRequestStatus.pendingReview => AppColors.warning,
    PaidRequestStatus.approved => context.colors.primary,
    PaidRequestStatus.active => context.tokens.success,
    PaidRequestStatus.rejected => context.colors.error,
    PaidRequestStatus.cancelled => context.tokens.textSecondary,
  };
}

/// Small rounded status label with a dot that pulses while live.
class PaidStatusChip extends StatelessWidget {
  const PaidStatusChip({super.key, required this.request, required this.now});

  final PaidRequest request;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final c = paidStatusColor(context, request, now);
    return AnimatedContainer(
      duration: AppDurations.medium,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        borderRadius: AppRadius.brPill,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: c, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            request.statusLabel(now),
            style: context.text.labelSmall?.copyWith(
              color: c,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// A naira amount that counts to its new value when it changes.
class AnimatedNaira extends StatelessWidget {
  const AnimatedNaira(this.amount, {super.key, this.style});

  final double amount;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: amount),
      duration: reduceMotion(context)
          ? Duration.zero
          : const Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text(Formatters.naira(v), style: style),
    );
  }
}

/// Review → Pay → Live, with the current step highlighted.
class PaidRequestTimeline extends StatelessWidget {
  const PaidRequestTimeline({
    super.key,
    required this.request,
    required this.now,
  });

  final PaidRequest request;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final s = request.status;
    final stopped =
        s == PaidRequestStatus.rejected || s == PaidRequestStatus.cancelled;
    // How many steps are complete.
    final done = switch (s) {
      PaidRequestStatus.pendingReview => 0,
      PaidRequestStatus.approved => 1,
      PaidRequestStatus.active => request.hasEndedAt(now) ? 3 : 2,
      PaidRequestStatus.rejected || PaidRequestStatus.cancelled => 0,
    };
    final steps = [
      stopped ? s.label : 'Review',
      'Payment',
      request.hasEndedAt(now) ? 'Ended' : 'Live',
    ];
    final accent = stopped
        ? paidStatusColor(context, request, now)
        : context.colors.primary;
    return Row(
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          _Step(
            label: steps[i],
            state: stopped
                ? (i == 0 ? _StepState.current : _StepState.todo)
                : i < done
                ? _StepState.done
                : i == done
                ? _StepState.current
                : _StepState.todo,
            color: accent,
            failed: stopped && i == 0,
          ),
          if (i < steps.length - 1)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: _Connector(
                  filled: !stopped && i < done,
                  color: accent,
                  delay: Duration(milliseconds: 120 * i),
                ),
              ),
            ),
        ],
      ],
    );
  }
}

enum _StepState { done, current, todo }

class _Step extends StatelessWidget {
  const _Step({
    required this.label,
    required this.state,
    required this.color,
    this.failed = false,
  });

  final String label;
  final _StepState state;
  final Color color;
  final bool failed;

  @override
  Widget build(BuildContext context) {
    final todo = state == _StepState.todo;
    final fill = todo ? context.tokens.border : color;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: AppDurations.slow,
          curve: Curves.easeOutCubic,
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: state == _StepState.done ? fill : Colors.transparent,
            border: Border.all(color: fill, width: 2),
          ),
          child: state == _StepState.done
              ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
              : state == _StepState.current
              ? Center(
                  child: failed
                      ? Icon(Icons.close_rounded, size: 13, color: color)
                      : Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                          ),
                        ),
                )
              : null,
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: context.text.labelSmall?.copyWith(
            color: todo ? context.tokens.textSecondary : color,
            fontWeight: todo ? FontWeight.w500 : FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _Connector extends StatelessWidget {
  const _Connector({
    required this.filled,
    required this.color,
    required this.delay,
  });

  final bool filled;
  final Color color;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 2,
      margin: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: context.tokens.border,
        borderRadius: AppRadius.brPill,
      ),
      alignment: Alignment.centerLeft,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: filled ? 1 : 0),
        duration: reduceMotion(context)
            ? Duration.zero
            : const Duration(milliseconds: 600) + delay,
        curve: Curves.easeOutCubic,
        builder: (context, t, _) => FractionallySizedBox(
          widthFactor: t,
          child: Container(
            decoration: BoxDecoration(
              color: color,
              borderRadius: AppRadius.brPill,
            ),
          ),
        ),
      ),
    );
  }
}

/// One promotion request or advert application, with its status timeline,
/// paid-window progress, the reviewer's note and the next action.
class PaidRequestCard extends StatelessWidget {
  const PaidRequestCard({
    super.key,
    required this.request,
    required this.now,
    required this.subtitle,
    this.imageUrl,
    this.icon = Icons.campaign_outlined,
    this.onPay,
    this.onCancel,
    this.busy = false,
  });

  final PaidRequest request;
  final DateTime now;
  final String subtitle;
  final String? imageUrl;
  final IconData icon;
  final VoidCallback? onPay;
  final VoidCallback? onCancel;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final r = request;
    final live = r.isLiveAt(now);
    final note = r.reviewNote;
    return Container(
      key: Key('paid-request-${r.id}'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: AppRadius.brLg,
        border: Border.all(
          color: r.canPay
              ? context.colors.primary.withValues(alpha: 0.45)
              : context.tokens.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Thumb(imageUrl: imageUrl, icon: icon),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  PaidStatusChip(request: r, now: now),
                  const SizedBox(height: 6),
                  Text(
                    Formatters.naira(r.amount),
                    style: context.text.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          PaidRequestTimeline(request: r, now: now),
          if (live) ...[
            const SizedBox(height: AppSpacing.md),
            _LiveProgress(request: r, now: now),
          ],
          if (r is AdApplication && r.status == PaidRequestStatus.active) ...[
            const SizedBox(height: AppSpacing.sm),
            _ViewCount(key: Key('advert-views-${r.id}'), count: r.viewCount),
          ],
          if (note != null && note.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: r.status == PaidRequestStatus.rejected
                    ? context.colors.error.withValues(alpha: 0.07)
                    : context.tokens.subtleSurface,
                borderRadius: AppRadius.brMd,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.format_quote_rounded,
                    size: 18,
                    color: context.tokens.textSecondary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: Text(note, style: context.text.bodySmall)),
                ],
              ),
            ),
          ],
          if (r.canPay || r.canCancel) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: Text(
                    r.canPay
                        ? 'Approved. Pay to start your ${r.weeks}-week run.'
                        : 'We’ll review it shortly. You only pay once it’s approved.',
                    style: context.text.bodySmall,
                  ),
                ),
                if (r.canCancel)
                  TextButton(
                    key: Key('cancel-request-${r.id}'),
                    onPressed: busy ? null : onCancel,
                    child: const Text('Cancel'),
                  ),
                if (r.canPay) ...[
                  const SizedBox(width: AppSpacing.xs),
                  PressScale(
                    child: FilledButton.icon(
                      key: Key('pay-request-${r.id}'),
                      onPressed: busy ? null : onPay,
                      icon: const Icon(Icons.lock_outline_rounded, size: 16),
                      label: const Text('Pay now'),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.imageUrl, required this.icon});

  final String? imageUrl;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final url = imageUrl;
    return ClipRRect(
      borderRadius: AppRadius.brMd,
      child: SizedBox(
        width: 52,
        height: 52,
        child: url != null && url.isNotEmpty
            ? AppNetworkImage(url)
            : ColoredBox(
                color: context.tokens.subtleSurface,
                child: Icon(icon, color: context.colors.primary),
              ),
      ),
    );
  }
}

class _LiveProgress extends StatelessWidget {
  const _LiveProgress({required this.request, required this.now});

  final PaidRequest request;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final end = request.endsAt!;
    final left = end.difference(now);
    final days = (left.inHours / 24).ceil();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: request.progressAt(now)),
          duration: reduceMotion(context)
              ? Duration.zero
              : const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => ClipRRect(
            borderRadius: AppRadius.brPill,
            child: LinearProgressIndicator(
              value: v,
              minHeight: 6,
              backgroundColor: context.tokens.border,
              color: context.tokens.success,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${days <= 1 ? 'Ends within a day' : '$days days left'} · '
          'until ${Formatters.date(end)}',
          style: context.text.bodySmall,
        ),
      ],
    );
  }
}

/// How many people have seen a running or finished advert.
class _ViewCount extends StatelessWidget {
  const _ViewCount({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final color = context.tokens.textSecondary;
    return Tooltip(
      message: 'People who saw your advert, counted once a day each',
      child: Row(
        children: [
          Icon(Icons.visibility_outlined, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            count == 0 ? 'No views yet' : '${Formatters.views(count)} so far',
            style: context.text.bodySmall?.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

/// Selectable 1 / 2 / 4 week chips.
class WeekPicker extends StatelessWidget {
  const WeekPicker({super.key, required this.weeks, required this.onChanged});

  final int weeks;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final w in placementWeekOptions) ...[
          Expanded(
            child: PressScale(
              child: AnimatedContainer(
                duration: AppDurations.medium,
                curve: Curves.easeOutCubic,
                decoration: BoxDecoration(
                  color: w == weeks
                      ? context.colors.primary
                      : context.colors.surface,
                  borderRadius: AppRadius.brMd,
                  border: Border.all(
                    color: w == weeks
                        ? context.colors.primary
                        : context.tokens.border,
                  ),
                ),
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    key: Key('weeks-$w'),
                    borderRadius: AppRadius.brMd,
                    onTap: () => onChanged(w),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Center(
                        child: Text(
                          '$w week${w == 1 ? '' : 's'}',
                          style: context.text.labelLarge?.copyWith(
                            color: w == weeks
                                ? context.colors.onPrimary
                                : context.tokens.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (w != placementWeekOptions.last)
            const SizedBox(width: AppSpacing.sm),
        ],
      ],
    );
  }
}

/// Explains the review-then-pay flow.
class ReviewFirstNote extends StatelessWidget {
  const ReviewFirstNote({super.key, required this.message});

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
          Icon(
            Icons.verified_user_outlined,
            size: 20,
            color: context.colors.primary,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: Text(message, style: context.text.bodySmall)),
        ],
      ),
    );
  }
}
