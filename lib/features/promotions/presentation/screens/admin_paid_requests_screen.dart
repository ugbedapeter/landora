import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/models/paid_placement.dart';
import '../../../admin/domain/admin_repository.dart';
import '../../../admin/presentation/widgets/admin_property_details.dart';
import '../../../admin/presentation/widgets/admin_widgets.dart';
import '../../../platform/presentation/widgets/ad_slot.dart';
import '../../../../shared/models/advertisement.dart';
import '../../providers/promotions_providers.dart';
import '../widgets/paid_request_widgets.dart';

/// Admin: review listing promotion requests and advert applications.
/// Approval only unlocks payment; nothing goes live until it's paid.
class AdminPaidRequestsScreen extends ConsumerStatefulWidget {
  const AdminPaidRequestsScreen({super.key});

  @override
  ConsumerState<AdminPaidRequestsScreen> createState() =>
      _AdminPaidRequestsScreenState();
}

class _AdminPaidRequestsScreenState
    extends ConsumerState<AdminPaidRequestsScreen> {
  PaymentPurpose _purpose = PaymentPurpose.listingPromotion;
  PaidRequestStatus? _status = PaidRequestStatus.pendingReview;

  Future<void> _review(PaidRequest r, {required bool approve}) async {
    String? note;
    if (approve) {
      final ok = await confirmAdmin(
        context,
        title: 'Approve “${r.title}”?',
        message:
            'The requester can then pay ${Formatters.naira(r.amount)}. It '
            'goes live only once payment is confirmed.',
        confirm: 'Approve',
      );
      if (!ok) return;
    } else {
      note = await askReason(
        context,
        title: 'Decline “${r.title}”',
        label: 'Reason (sent to the requester)',
        confirm: 'Decline',
        validator: (v) =>
            AdminValidator.reason(v, what: 'the requester a reason'),
      );
      if (note == null) return;
    }
    if (!mounted) return;
    await runAdminAction(
      context,
      ref,
      () => ref
          .read(paidPlacementRepositoryProvider)
          .review(r.purpose, r.id, approve: approve, note: note),
      success: approve
          ? 'Approved. The requester has been notified to pay.'
          : 'Declined. The requester has been notified.',
      refresh: [adminPromotionsProvider, adminAdApplicationsProvider],
    );
  }

  /// Opens what's being paid for: the listing behind a boost, or a
  /// preview of the advert exactly as people will see it.
  void _view(PaidRequest r) => switch (r) {
    ListingPromotion(:final propertyId) => showAdminPropertyById(
      context,
      propertyId,
    ),
    final AdApplication ad => showDialog<void>(
      context: context,
      builder: (_) => _AdvertPreview(application: ad),
    ),
  };

  @override
  Widget build(BuildContext context) {
    final promos = _purpose == PaymentPurpose.listingPromotion;
    final AsyncValue<List<PaidRequest>> value = promos
        ? ref.watch(adminPromotionsProvider(_status))
        : ref.watch(adminAdApplicationsProvider(_status));
    final now = DateTime.now();
    // Every request of both kinds, to count what's in each filter.
    final allPromos = ref.watch(adminPromotionsProvider(null)).value;
    final allAds = ref.watch(adminAdApplicationsProvider(null)).value;
    final all = promos ? allPromos : allAds;
    final counts = all == null ? null : countBy(all, (r) => r.status);
    int? toReview(List<PaidRequest>? l) =>
        l?.where((r) => r.status == PaidRequestStatus.pendingReview).length;
    Widget status(String label, PaidRequestStatus? s, {bool alert = false}) =>
        FilterLabel(
          label,
          count: counts == null ? null : counts[s] ?? 0,
          alert: alert,
        );
    return AdminPage(
      title: 'Paid requests',
      subtitle:
          'Review listing boosts and advert applications. Approval lets the '
          'requester pay; it goes live only after a verified payment.',
      filters: Wrap(
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.md,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SegmentedButton<PaymentPurpose>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: PaymentPurpose.listingPromotion,
                  icon: const Icon(Icons.rocket_launch_outlined, size: 18),
                  label: FilterLabel(
                    'Listing boosts',
                    count: toReview(allPromos),
                    alert: true,
                  ),
                ),
                ButtonSegment(
                  value: PaymentPurpose.advertisement,
                  icon: const Icon(Icons.campaign_outlined, size: 18),
                  label: FilterLabel(
                    'Adverts',
                    count: toReview(allAds),
                    alert: true,
                  ),
                ),
              ],
              selected: {_purpose},
              onSelectionChanged: (s) => setState(() => _purpose = s.first),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SegmentedButton<PaidRequestStatus?>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: PaidRequestStatus.pendingReview,
                  label: status(
                    'To review',
                    PaidRequestStatus.pendingReview,
                    alert: true,
                  ),
                ),
                ButtonSegment(
                  value: PaidRequestStatus.approved,
                  label: status('Awaiting payment', PaidRequestStatus.approved),
                ),
                ButtonSegment(
                  value: PaidRequestStatus.active,
                  label: status('Paid', PaidRequestStatus.active),
                ),
                ButtonSegment(
                  value: PaidRequestStatus.rejected,
                  label: status('Declined', PaidRequestStatus.rejected),
                ),
                ButtonSegment(value: null, label: status('All', null)),
              ],
              selected: {_status},
              onSelectionChanged: (s) => setState(() => _status = s.first),
            ),
          ),
        ],
      ),
      child: SwitchFade(
        trigger: (_purpose, _status),
        child: AdminAsync<List<PaidRequest>>(
          value: value,
          onRetry: () => promos
              ? ref.invalidate(adminPromotionsProvider(_status))
              : ref.invalidate(adminAdApplicationsProvider(_status)),
          isEmpty: (l) => l.isEmpty,
          emptyTitle: 'All caught up',
          emptyMessage: 'No requests match these filters.',
          emptyIcon: promos
              ? Icons.rocket_launch_outlined
              : Icons.campaign_outlined,
          builder: (list) => Column(
            children: [
              for (final r in list)
                AdminRow(
                  key: Key('admin-paid-${r.id}'),
                  leading: _Thumb(request: r, onTap: () => _view(r)),
                  title: r.title,
                  subtitle: switch (r) {
                    ListingPromotion(:final kind, :final agentName) =>
                      '${kind.label} · by ${agentName.isEmpty ? 'agent' : agentName}',
                    AdApplication(
                      :final placement,
                      :final applicantName,
                      :final body,
                    ) =>
                      '${placement.label} · by '
                          '${applicantName.isEmpty ? 'user' : applicantName}'
                          '${body.isEmpty ? '' : '\n$body'}',
                  },
                  meta: [
                    PaidStatusChip(request: r, now: now),
                    StatusPill(
                      '${r.weeks} week${r.weeks == 1 ? '' : 's'} · '
                      '${Formatters.naira(r.amount)}',
                    ),
                    Text(
                      'Requested ${Formatters.date(r.createdAt)}',
                      style: context.text.labelSmall,
                    ),
                    if (r case AdApplication(:final targetUrl?))
                      Text(targetUrl, style: context.text.labelSmall),
                    if (r.reviewNote case final note?)
                      Text('Note: $note', style: context.text.labelSmall),
                  ],
                  actions: [
                    OutlinedButton.icon(
                      key: Key('view-${r.id}'),
                      onPressed: () => _view(r),
                      icon: Icon(
                        r is ListingPromotion
                            ? Icons.visibility_outlined
                            : Icons.preview_outlined,
                        size: 18,
                      ),
                      label: Text(
                        r is ListingPromotion ? 'View listing' : 'Preview',
                      ),
                    ),
                    if (r.status == PaidRequestStatus.pendingReview) ...[
                      TextButton(
                        key: Key('decline-${r.id}'),
                        onPressed: () => _review(r, approve: false),
                        child: const Text('Decline'),
                      ),
                      FilledButton(
                        key: Key('approve-${r.id}'),
                        onPressed: () => _review(r, approve: true),
                        child: const Text('Approve'),
                      ),
                    ],
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.request, required this.onTap});

  final PaidRequest request;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final url = switch (request) {
      ListingPromotion(:final propertyImageUrl) => propertyImageUrl,
      AdApplication(:final imageUrl) => imageUrl,
    };
    return Tooltip(
      message: request is ListingPromotion ? 'View listing' : 'Preview advert',
      child: Material(
        borderRadius: AppRadius.brSm,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 48,
            height: 48,
            child: url == null || url.isEmpty
                ? ColoredBox(
                    color: context.tokens.subtleSurface,
                    child: Icon(
                      request is ListingPromotion
                          ? Icons.home_work_outlined
                          : Icons.campaign_outlined,
                      color: context.colors.primary,
                    ),
                  )
                : AppNetworkImage(url),
          ),
        ),
      ),
    );
  }
}

/// The advert as it will appear in the app, plus its full image and link.
class _AdvertPreview extends StatelessWidget {
  const _AdvertPreview({required this.application});
  final AdApplication application;

  @override
  Widget build(BuildContext context) {
    final a = application;
    final now = DateTime.now();
    final image = a.imageUrl ?? '';
    return Dialog(
      key: const Key('advert-preview'),
      insetPadding: const EdgeInsets.all(AppSpacing.lg),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 760),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Advert preview',
                      style: context.text.titleLarge,
                    ),
                  ),
                  IconButton(
                    key: const Key('close-advert-preview'),
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              Text(
                '${a.placement.label} — ${a.placement.description.toLowerCase()}.',
                style: context.text.bodySmall?.copyWith(
                  color: context.tokens.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Reveal(
                child: AdCard(
                  ad: Advertisement(
                    id: a.id,
                    title: a.adTitle,
                    body: a.body,
                    imageUrl: a.imageUrl,
                    targetUrl: a.targetUrl,
                    placement: a.placement,
                    startsAt: now,
                    endsAt: now.add(Duration(days: 7 * a.weeks)),
                  ),
                ),
              ),
              if (image.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xl),
                Text('Full image', style: context.text.titleSmall),
                const SizedBox(height: AppSpacing.sm),
                ClipRRect(
                  borderRadius: AppRadius.brMd,
                  child: AppNetworkImage(image, fit: BoxFit.contain),
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              _Fact(
                'Requested by',
                a.applicantName.isEmpty ? 'User' : a.applicantName,
              ),
              _Fact('Placement', a.placement.label),
              _Fact(
                'Length',
                '${a.weeks} week${a.weeks == 1 ? '' : 's'} · '
                    '${Formatters.naira(a.amount)}',
              ),
              _Fact('Link', a.targetUrl ?? 'None'),
              _Fact('Status', a.statusLabel(now)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: context.text.labelMedium?.copyWith(
              color: context.tokens.textSecondary,
            ),
          ),
        ),
        Expanded(child: SelectableText(value, style: context.text.bodyMedium)),
      ],
    ),
  );
}
