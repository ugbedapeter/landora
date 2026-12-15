import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/data/backend_providers.dart';
import '../../../shared/models/content_report.dart';
import '../../authentication/providers/auth_providers.dart';
import '../data/report_repositories.dart';
import '../domain/report_repository.dart';

final reportRepositoryProvider = Provider<ReportRepository>((ref) {
  if (ref.watch(useDemoBackendProvider)) {
    return DemoReportRepository(
      ref.watch(demoStoreProvider),
      actor: () => ref.read(currentUserProvider),
    );
  }
  return SupabaseReportRepository(ref.watch(supabaseClientProvider));
});

/// Admin: the report queue, filtered by status (null = all).
final adminContentReportsProvider = FutureProvider.autoDispose
    .family<List<ContentReport>, ReportStatus?>(
      (ref, status) => ref.watch(reportRepositoryProvider).list(status: status),
    );

/// Admin: listings and accounts taken down after repeated reports.
final adminHighRiskProvider = FutureProvider.autoDispose<List<HighRiskItem>>(
  (ref) => ref.watch(reportRepositoryProvider).highRisk(),
);

/// Admin: ids of everything labelled high risk, for the pills in the admin
/// lists. Empty while loading or if it fails.
final adminHighRiskIdsProvider = Provider.autoDispose<Set<String>>(
  (ref) => {
    for (final item
        in ref.watch(adminHighRiskProvider).value ?? const <HighRiskItem>[])
      item.subjectId,
  },
);
