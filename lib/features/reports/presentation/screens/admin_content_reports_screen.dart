import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/models/content_report.dart';
import '../../../admin/domain/admin_repository.dart';
import '../../../admin/presentation/widgets/admin_widgets.dart';
import '../../providers/report_providers.dart';
import '../widgets/high_risk_widgets.dart';

/// Admin: listings, agents and customers users have reported. Anything
/// reported by [ReportRules.takedownThreshold] people was taken down
/// automatically and is listed first, labelled high risk, for review.
/// Closing a report tells the reporter it was looked at.
class AdminContentReportsScreen extends ConsumerStatefulWidget {
  const AdminContentReportsScreen({super.key});

  @override
  ConsumerState<AdminContentReportsScreen> createState() =>
      _AdminContentReportsScreenState();
}

class _AdminContentReportsScreenState
    extends ConsumerState<AdminContentReportsScreen> {
  ReportStatus? _status = ReportStatus.open;

  Future<void> _resolve(ContentReport r) async {
    final note = await askReason(
      context,
      title: 'Mark as action taken?',
      label: 'What did you do? (e.g. took the listing down)',
      confirm: 'Mark resolved',
      validator: (v) => AdminValidator.reason(v, what: 'a short note'),
    );
    if (note == null || !mounted) return;
    await runAdminAction(
      context,
      ref,
      () => ref
          .read(reportRepositoryProvider)
          .review(r.id, ReportStatus.resolved, note: note),
      success: 'Report resolved. The reporter has been told.',
      refresh: [adminContentReportsProvider, adminHighRiskProvider],
    );
  }

  Future<void> _dismiss(ContentReport r) async {
    final ok = await confirmAdmin(
      context,
      title: 'Dismiss this report?',
      message: 'Use this when nothing breaks Landora’s rules. The reporter will be told it was reviewed.',
      confirm: 'Dismiss',
    );
    if (!ok || !mounted) return;
    await runAdminAction(
      context,
      ref,
      () => ref
          .read(reportRepositoryProvider)
          .review(r.id, ReportStatus.dismissed),
      success: 'Report dismissed.',
      refresh: [adminContentReportsProvider, adminHighRiskProvider],
    );
  }

  @override
  Widget build(BuildContext context) {
    final reports = ref.watch(adminContentReportsProvider(_status));
    final highRisk = ref.watch(adminHighRiskProvider).value ?? const [];
    final risky = ref.watch(adminHighRiskIdsProvider);
    return AdminPage(
      title: 'User reports',
      subtitle:
          'Listings, agents and customers people have flagged. Anything reported by ${ReportRules.takedownThreshold} different people is taken down automatically and labelled high risk until you review it.',
      filters: DropdownMenu<ReportStatus?>(
        key: const Key('report-status-filter'),
        initialSelection: _status,
        label: const Text('Status'),
        onSelected: (s) => setState(() => _status = s),
        dropdownMenuEntries: [
          const DropdownMenuEntry(value: null, label: 'All'),
          for (final s in ReportStatus.values)
            DropdownMenuEntry(value: s, label: s.label),
        ],
      ),
      child: AdminAsync<List<ContentReport>>(
        value: reports,
        onRetry: () => ref.invalidate(adminContentReportsProvider),
        isEmpty: (l) => l.isEmpty && highRisk.isEmpty,
        emptyTitle: _status == ReportStatus.open
            ? 'No open reports'
            : 'No reports',
        emptyMessage: _status == ReportStatus.open
            ? 'Nothing is waiting for review.'
            : 'Nothing matches the current filter.',
        emptyIcon: Icons.flag_outlined,
        builder: (list) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (highRisk.isNotEmpty) _HighRiskSection(items: highRisk),
            for (final r in list)
              AdminRow(
                key: Key('report-${r.id}'),
                leading: CircleAvatar(
                  backgroundColor: context.colors.errorContainer,
                  foregroundColor: context.colors.onErrorContainer,
                  child: Icon(_iconFor(r.target), size: 20),
                ),
                title: r.subject,
                subtitle: [
                  r.target.label,
                  r.reason.label,
                  if (r.target == ReportTarget.listing && r.agentName != null)
                    'by ${r.agentName}',
                ].join(' · '),
                meta: [
                  if (risky.contains(r.subjectId)) const HighRiskPill(),
                  StatusPill(
                    r.status.label,
                    color: switch (r.status) {
                      ReportStatus.open => context.colors.error,
                      ReportStatus.resolved => context.colors.primary,
                      ReportStatus.dismissed => context.tokens.textSecondary,
                    },
                  ),
                  Text(
                    'Reported by ${r.reporterName ?? 'a user'} · '
                    '${Formatters.relativeDate(r.createdAt)}',
                    style: context.text.labelSmall,
                  ),
                  if (r.details.isNotEmpty)
                    Text('“${r.details}”', style: context.text.bodySmall),
                  if (r.resolutionNote != null)
                    Text(
                      'Note: ${r.resolutionNote}',
                      style: context.text.labelSmall,
                    ),
                ],
                actions: [
                  if (r.isOpen) ...[
                    FilledButton(
                      key: Key('resolve-report-${r.id}'),
                      onPressed: () => _resolve(r),
                      child: const Text('Action taken'),
                    ),
                    OutlinedButton(
                      key: Key('dismiss-report-${r.id}'),
                      onPressed: () => _dismiss(r),
                      child: const Text('Dismiss'),
                    ),
                  ],
                ],
              ),
          ],
        ),
      ),
    );
  }
}

IconData _iconFor(ReportTarget target) => switch (target) {
  ReportTarget.listing => Icons.home_work_outlined,
  ReportTarget.agent => Icons.badge_outlined,
  ReportTarget.customer => Icons.person_outline_rounded,
};

/// Everything taken down automatically, waiting for review.
class _HighRiskSection extends ConsumerWidget {
  const _HighRiskSection({required this.items});

  final List<HighRiskItem> items;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final error = context.colors.error;
    return Container(
      key: const Key('high-risk-section'),
      margin: const EdgeInsets.only(bottom: AppSpacing.lg),
      decoration: BoxDecoration(
        color: error.withValues(alpha: 0.04),
        borderRadius: AppRadius.brLg,
        border: Border.all(color: error.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.xs,
            ),
            child: Row(
              children: [
                Icon(Icons.gpp_maybe_outlined, color: error, size: 20),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'High risk · ${items.length} taken down',
                    style: context.text.titleSmall?.copyWith(color: error),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Text(
              'Hidden from Landora (accounts are suspended) until you clear the label. Close the reports below if the takedown was right.',
              style: context.text.bodySmall,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          for (final item in items)
            AdminRow(
              key: Key('high-risk-${item.subjectId}'),
              leading: CircleAvatar(
                backgroundColor: context.colors.errorContainer,
                foregroundColor: context.colors.onErrorContainer,
                child: Icon(_iconFor(item.target), size: 20),
              ),
              title: item.name.isEmpty ? item.target.label : item.name,
              subtitle:
                  '${item.target.label} · reported by ${item.reports} '
                  '${item.reports == 1 ? 'person' : 'people'}',
              meta: [
                const HighRiskPill(),
                Text(
                  'Taken down ${Formatters.relativeDate(item.flaggedAt)}',
                  style: context.text.labelSmall,
                ),
              ],
              actions: [
                OutlinedButton(
                  key: Key('clear-high-risk-${item.subjectId}'),
                  onPressed: () => clearHighRisk(
                    context,
                    ref,
                    target: item.target,
                    subjectId: item.subjectId,
                    name: item.name,
                  ),
                  child: const Text('Clear label'),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
