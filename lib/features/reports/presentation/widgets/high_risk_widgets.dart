import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/models/content_report.dart';
import '../../../admin/domain/admin_repository.dart';
import '../../../admin/presentation/widgets/admin_widgets.dart';
import '../../../admin/providers/admin_providers.dart';
import '../../providers/report_providers.dart';

/// The label on a listing or account taken down after repeated reports.
class HighRiskPill extends StatelessWidget {
  const HighRiskPill({super.key});

  @override
  Widget build(BuildContext context) => Tooltip(
    message:
        'Reported by ${ReportRules.takedownThreshold} or more people and taken down automatically.',
    child: StatusPill('High risk', color: context.colors.error),
  );
}

/// Admin: asks what the review found, then clears the high-risk label on
/// [subjectId], which restores what the takedown hid.
Future<void> clearHighRisk(
  BuildContext context,
  WidgetRef ref, {
  required ReportTarget target,
  required String subjectId,
  required String name,
}) async {
  final isListing = target == ReportTarget.listing;
  final note = await askReason(
    context,
    title: 'Clear the high-risk label?',
    label: isListing
        ? 'What did you find? The listing goes back on Landora.'
        : 'What did you find? $name can sign in again.',
    confirm: 'Clear label',
    validator: (v) => AdminValidator.reason(v, what: 'a short note'),
  );
  if (note == null || !context.mounted) return;
  await runAdminAction(
    context,
    ref,
    () => ref
        .read(reportRepositoryProvider)
        .clearHighRisk(target, subjectId, note: note),
    success: isListing
        ? 'Label cleared. The listing is back on Landora.'
        : 'Label cleared. The account has been restored.',
    refresh: [
      adminHighRiskProvider,
      adminContentReportsProvider,
      adminPropertiesProvider,
      adminUsersProvider,
      adminAgentsProvider,
      adminStatsProvider,
    ],
  );
}
