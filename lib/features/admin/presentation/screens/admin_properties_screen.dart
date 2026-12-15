import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../shared/enums/listing_status.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/models/content_report.dart';
import '../../../../shared/models/property.dart';
import '../../../listings/presentation/widgets/listing_status_chip.dart';
import '../../../reports/presentation/widgets/high_risk_widgets.dart';
import '../../../reports/providers/report_providers.dart';
import '../../domain/admin_repository.dart';
import '../../providers/admin_providers.dart';
import '../widgets/admin_property_details.dart';
import '../widgets/admin_widgets.dart';

class AdminPropertiesScreen extends ConsumerStatefulWidget {
  const AdminPropertiesScreen({super.key, this.initialStatus});

  final ListingStatus? initialStatus;

  @override
  ConsumerState<AdminPropertiesScreen> createState() =>
      _AdminPropertiesScreenState();
}

class _AdminPropertiesScreenState extends ConsumerState<AdminPropertiesScreen> {
  late ListingStatus? _status = widget.initialStatus;
  String _query = '';

  Future<void> _approve(Property p) async {
    final ok = await confirmAdmin(
      context,
      title: 'Publish this listing?',
      message: '“${p.title}” will be visible to everyone on Landora.',
      confirm: 'Publish',
    );
    if (!ok || !mounted) return;
    await runAdminAction(
      context,
      ref,
      () =>
          ref.read(adminRepositoryProvider).reviewProperty(p.id, approve: true),
      success: 'Listing published.',
      refresh: [adminPropertiesProvider, adminStatsProvider],
    );
  }

  Future<void> _reject(Property p) async {
    final reason = await askReason(
      context,
      title: p.status == ListingStatus.published
          ? 'Take down this listing?'
          : 'Reject this listing?',
      label: 'What should the agent change?',
      confirm: p.status == ListingStatus.published ? 'Take down' : 'Reject',
      validator: AdminValidator.reason,
    );
    if (reason == null || !mounted) return;
    await runAdminAction(
      context,
      ref,
      () => ref
          .read(adminRepositoryProvider)
          .reviewProperty(p.id, approve: false, reason: reason),
      success: 'Listing sent back to the agent.',
      refresh: [adminPropertiesProvider, adminStatsProvider],
    );
  }

  Future<void> _archive(Property p) async {
    final ok = await confirmAdmin(
      context,
      title: 'Archive this listing?',
      message:
          '“${p.title}” will be hidden from the marketplace. The agent can restore it as a draft.',
      confirm: 'Archive',
      destructive: true,
    );
    if (!ok || !mounted) return;
    await runAdminAction(
      context,
      ref,
      () => ref.read(adminRepositoryProvider).archiveProperty(p.id),
      success: 'Listing archived.',
      refresh: [adminPropertiesProvider, adminStatsProvider],
    );
  }

  Future<void> _feature(Property p) => runAdminAction(
    context,
    ref,
    () => ref
        .read(adminRepositoryProvider)
        .setFeatured(p.id, featured: !p.isFeatured),
    success: p.isFeatured ? 'Removed from featured.' : 'Listing featured.',
    refresh: [adminPropertiesProvider],
  );

  @override
  Widget build(BuildContext context) {
    final props = ref.watch(
      adminPropertiesProvider((query: _query, status: _status)),
    );
    final risky = ref.watch(adminHighRiskIdsProvider);
    return AdminPage(
      title: 'Properties',
      subtitle: 'Review submissions, take down problem listings and choose what’s featured.',
      filters: Wrap(
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.md,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          AdminSearchField(
            hint: 'Search title or location',
            onChanged: (v) => setState(() => _query = v),
          ),
          DropdownMenu<ListingStatus?>(
            key: const Key('status-filter'),
            initialSelection: _status,
            label: const Text('Status'),
            onSelected: (s) => setState(() => _status = s),
            dropdownMenuEntries: [
              const DropdownMenuEntry(value: null, label: 'All statuses'),
              for (final s in ListingStatus.values)
                DropdownMenuEntry(value: s, label: s.label),
            ],
          ),
        ],
      ),
      child: AdminAsync<List<Property>>(
        value: props,
        onRetry: () => ref.invalidate(adminPropertiesProvider),
        isEmpty: (l) => l.isEmpty,
        emptyTitle: 'No listings',
        emptyIcon: Icons.home_work_outlined,
        builder: (list) => Column(
          children: [
            for (final p in list)
              AdminRow(
                key: Key('property-${p.id}'),
                leading: ClipRRect(
                  borderRadius: AppRadius.brSm,
                  child: SizedBox(
                    width: 72,
                    height: 56,
                    child: p.coverImage.isEmpty
                        ? ColoredBox(
                            color: context.tokens.subtleSurface,
                            child: const Icon(
                              Icons.image_not_supported_outlined,
                            ),
                          )
                        : AppNetworkImage(p.coverImage),
                  ),
                ),
                title: p.title,
                subtitle:
                    '${Formatters.naira(p.price)} · ${p.locationLabel} · ${p.category.label}',
                meta: [
                  ListingStatusChip(status: p.status),
                  if (risky.contains(p.id)) const HighRiskPill(),
                  if (p.isFeatured)
                    StatusPill('Featured', color: context.colors.tertiary),
                  if (p.agentVerified)
                    StatusPill('Verified agent', color: context.colors.primary),
                  Text(
                    '${p.images.length} photos · updated ${Formatters.relativeDate(p.updatedAt ?? p.createdAt)}',
                    style: context.text.labelSmall,
                  ),
                  if (p.rejectionReason != null &&
                      p.status == ListingStatus.rejected)
                    Text(
                      'Reason: ${p.rejectionReason}',
                      style: context.text.labelSmall?.copyWith(
                        color: context.colors.error,
                      ),
                    ),
                ],
                actions: [
                  TextButton(
                    onPressed: () => showAdminPropertyDetails(context, p),
                    child: const Text('Details'),
                  ),
                  if (p.status == ListingStatus.pendingReview) ...[
                    FilledButton(
                      key: Key('approve-${p.id}'),
                      onPressed: () => _approve(p),
                      child: const Text('Publish'),
                    ),
                    OutlinedButton(
                      key: Key('reject-${p.id}'),
                      onPressed: () => _reject(p),
                      child: const Text('Reject'),
                    ),
                  ],
                  if (p.status == ListingStatus.published) ...[
                    OutlinedButton(
                      key: Key('feature-${p.id}'),
                      onPressed: () => _feature(p),
                      child: Text(p.isFeatured ? 'Unfeature' : 'Feature'),
                    ),
                    OutlinedButton(
                      onPressed: () => _reject(p),
                      child: const Text('Take down'),
                    ),
                  ],
                  if (risky.contains(p.id))
                    OutlinedButton(
                      key: Key('clear-high-risk-${p.id}'),
                      onPressed: () => clearHighRisk(
                        context,
                        ref,
                        target: ReportTarget.listing,
                        subjectId: p.id,
                        name: p.title,
                      ),
                      child: const Text('Clear high risk'),
                    ),
                  if (p.status != ListingStatus.archived)
                    IconButton(
                      tooltip: 'Archive',
                      onPressed: () => _archive(p),
                      icon: const Icon(Icons.archive_outlined),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
