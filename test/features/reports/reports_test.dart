import 'package:flutter_test/flutter_test.dart';
import 'package:landora/core/errors/failure.dart';
import 'package:landora/features/reports/data/report_repositories.dart';
import 'package:landora/shared/data/demo/demo_store.dart';
import 'package:landora/shared/enums/notification_type.dart';
import 'package:landora/shared/enums/user_role.dart';
import 'package:landora/shared/models/app_user.dart';
import 'package:landora/shared/models/content_report.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/test_app.dart';

const _admin = AppUser(
  id: 'adm-1',
  email: adminEmail,
  fullName: 'Admin',
  role: UserRole.admin,
);
const _customer = AppUser(
  id: 'cust-1',
  email: customerEmail,
  fullName: 'Customer',
);

void main() {
  group('DemoReportRepository', () {
    late DemoStore store;
    late AppUser? actor;
    late DemoReportRepository repo;

    setUp(() {
      store = DemoStore(latency: Duration.zero);
      actor = _customer;
      repo = DemoReportRepository(store, actor: () => actor);
    });

    test(
      'customers report a listing once; the agent comes from the listing',
      () async {
        final p = store.publishedProperties.first;
        await repo.submit(
          target: ReportTarget.listing,
          subjectId: p.id,
          reason: ReportReason.scam,
        );
        expect(store.reports.single.agentId, p.agentId);
        expect(store.reports.single.isOpen, isTrue);

        await expectLater(
          repo.submit(
            target: ReportTarget.listing,
            subjectId: p.id,
            reason: ReportReason.duplicate,
          ),
          throwsA(isA<ValidationFailure>()),
        );
      },
    );

    test(
      '"something else" needs details, guests and self-reports refused',
      () async {
        final agentId = store.agents.keys.first;
        await expectLater(
          repo.submit(
            target: ReportTarget.agent,
            subjectId: agentId,
            reason: ReportReason.other,
            details: 'short',
          ),
          throwsA(isA<ValidationFailure>()),
        );

        actor = null;
        await expectLater(
          repo.submit(
            target: ReportTarget.agent,
            subjectId: agentId,
            reason: ReportReason.scam,
          ),
          throwsA(isA<AuthFailure>()),
        );

        actor = AppUser(
          id: agentId,
          email: agentEmail,
          fullName: 'Agent',
          role: UserRole.agent,
        );
        await expectLater(
          repo.submit(
            target: ReportTarget.agent,
            subjectId: agentId,
            reason: ReportReason.scam,
          ),
          throwsA(isA<ValidationFailure>()),
        );
      },
    );

    test('only admins list and close reports; the reporter is told', () async {
      final agentId = store.agents.keys.first;
      await repo.submit(
        target: ReportTarget.agent,
        subjectId: agentId,
        reason: ReportReason.unresponsive,
        details: 'Never turned up.',
      );
      await expectLater(repo.list(), throwsA(isA<AuthFailure>()));

      actor = _admin;
      final open = await repo.list(status: ReportStatus.open);
      expect(open.single.agentName, store.agents[agentId]!.fullName);
      expect(open.single.reporterName, isNotNull);

      await repo.review(open.single.id, ReportStatus.dismissed);
      expect(await repo.list(status: ReportStatus.open), isEmpty);
      expect(
        store.notifications.first,
        isA<Object>().having(
          (n) => (n as dynamic).type,
          'type',
          NotificationType.system,
        ),
      );
      await expectLater(
        repo.review(open.single.id, ReportStatus.resolved),
        throwsA(isA<NotFoundFailure>()),
      );
    });
  });

  testWidgets('phones: copy link sits on the photo, and a listing can be '
      'reported from under the title', (tester) async {
    final store = DemoStore(latency: Duration.zero);
    final property = store.publishedProperties.firstWhere(
      (p) => p.agentId != 'cust-1',
    );
    await openAt(
      tester,
      '/property/${property.id}',
      signedInAs: customerEmail,
      store: store,
    );

    expect(find.byKey(const Key('gallery-copy-link')), findsOneWidget);

    final report = find.text('Report');
    await tester.ensureVisible(report);
    await tester.tap(report);
    await settle(tester);
    expect(find.text('Report this listing'), findsWidgets);

    // A reason is required.
    await tester.tap(find.byKey(const Key('send-report')));
    await tester.pump();
    expect(find.text('Choose what’s wrong.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('report-reason-misleading')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('send-report')));
    await settle(tester);

    expect(store.reports.single.propertyId, property.id);
    expect(store.reports.single.reason, ReportReason.misleading);
    expect(find.textContaining('review your report'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the admin console lists open reports and closes them', (
    tester,
  ) async {
    final store = DemoStore(latency: Duration.zero);
    final agentId = store.agents.keys.first;
    await DemoReportRepository(store, actor: () => _customer).submit(
      target: ReportTarget.agent,
      subjectId: agentId,
      reason: ReportReason.abusive,
      details: 'Shouted at me during the viewing.',
    );
    final id = store.reports.single.id;

    await openAdminAt(tester, '/admin/flagged', store: store);
    expect(find.text('User reports'), findsWidgets);
    expect(find.textContaining('Shouted at me'), findsOneWidget);

    await tester.tap(find.byKey(Key('dismiss-report-$id')));
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Dismiss'));
    await settle(tester);

    expect(store.reports.single.status, ReportStatus.dismissed);
    expect(find.text('No open reports'), findsOneWidget);
  });
}
