import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/feedback_widgets.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/models/paid_placement.dart';
import '../../../authentication/providers/auth_providers.dart';
import '../../providers/promotions_providers.dart';
import 'paid_request_widgets.dart';
import 'payment_sheet.dart';
import '../../../../core/widgets/adaptive.dart';

enum PaidRequestFilter {
  open('Open'),
  live('Live'),
  past('Past'),
  all('All');

  const PaidRequestFilter(this.label);
  final String label;

  bool matches(PaidRequest r, DateTime now) => switch (this) {
    open => r.status.isOpen,
    live => r.isLiveAt(now),
    past => !r.status.isOpen && !r.isLiveAt(now),
    all => true,
  };
}

/// A user's own paid requests with filters, and Pay / Cancel actions.
class PaidRequestList extends ConsumerStatefulWidget {
  const PaidRequestList({
    super.key,
    required this.items,
    required this.subtitleOf,
    this.imageOf,
    this.icon = Icons.campaign_outlined,
  });

  final List<PaidRequest> items;
  final String Function(PaidRequest) subtitleOf;
  final String? Function(PaidRequest)? imageOf;
  final IconData icon;

  @override
  ConsumerState<PaidRequestList> createState() => _PaidRequestListState();
}

class _PaidRequestListState extends ConsumerState<PaidRequestList> {
  late PaidRequestFilter _filter = PaidRequestFilter.values.firstWhere(
    (f) =>
        f != PaidRequestFilter.all &&
        widget.items.any((r) => f.matches(r, DateTime.now())),
    orElse: () => PaidRequestFilter.all,
  );
  String? _busy;

  Future<void> _pay(PaidRequest r) async {
    final paid = await showPaymentSheet(context, r);
    if (paid && mounted) setState(() => _filter = PaidRequestFilter.live);
  }

  Future<void> _cancel(PaidRequest r) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Cancel this request?',
      message:
          '“${r.title}” will be withdrawn. You can send a new request later.',
      confirmLabel: 'Cancel request',
      cancelLabel: 'Keep it',
      destructive: true,
      confirmKey: const Key('confirm-cancel-request'),
    );
    if (!ok || !mounted) return;
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    setState(() => _busy = r.id);
    try {
      await ref
          .read(paidPlacementRepositoryProvider)
          .cancel(user.id, r.purpose, r.id);
      refreshPaidPlacements(ref.invalidate);
      if (mounted) context.showSnack('Request cancelled');
    } catch (e) {
      if (mounted) context.showSnack(describeError(e), isError: true);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final shown = widget.items.where((r) => _filter.matches(r, now)).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final f in PaidRequestFilter.values)
              ChoiceChip(
                key: Key('paid-filter-${f.name}'),
                label: Text(
                  '${f.label} (${widget.items.where((r) => f.matches(r, now)).length})',
                ),
                selected: f == _filter,
                onSelected: (_) => setState(() => _filter = f),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        SwitchFade(
          trigger: _filter,
          child: shown.isEmpty
              ? const EmptyState(
                  icon: Icons.inbox_outlined,
                  title: 'Nothing here',
                  message: 'No requests match this filter.',
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, r) in shown.indexed)
                      Padding(
                        key: ValueKey(r.id),
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: Reveal(
                          delay: Duration(milliseconds: 60 * i.clamp(0, 6)),
                          child: PaidRequestCard(
                            request: r,
                            now: now,
                            subtitle: widget.subtitleOf(r),
                            imageUrl: widget.imageOf?.call(r),
                            icon: widget.icon,
                            busy: _busy == r.id,
                            onPay: () => _pay(r),
                            onCancel: () => _cancel(r),
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
