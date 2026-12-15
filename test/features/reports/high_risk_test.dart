import 'package:flutter_test/flutter_test.dart';
import 'package:landora/core/errors/failure.dart';
import 'package:landora/features/listings/data/repositories/demo_agent_listing_repository.dart';
import 'package:landora/features/reports/data/report_repositories.dart';
import 'package:landora/shared/data/demo/demo_seed.dart';
import 'package:landora/shared/data/demo/demo_store.dart';
import 'package:landora/shared/enums/listing_status.dart';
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

AppUser _reporter(int i) =>
    AppUser(id: 'reporter-$i', email: 'r$i@test.ng', fullName: 'Reporter $i');

void main() {
  late DemoStore store;
  late AppUser? actor;
  late DemoReportRepository repo;

  setUp(() {
    store = DemoStore(latency: Duration.zero);
    actor = null;
    var now = DateTime(2026, 12, 1, 9);
    repo = DemoReportRepository(
      store,
      actor: () => actor,
      // Each call is a second later, so "before the label was cleared" is
      // unambiguous.
      clock: () => now = now.add(const Duration(seconds: 1)),
    );
  });

  /// [count] different people report [subjectId].
  Future<void> reportBy(
    Iterable<int> reporters,
    ReportTarget target,
    String subjectId,
  ) async {
    for (final i in reporters) {
      actor = _reporter(i);
      await repo.submit(
        target: target,
        subjectId: subjectId,
        reason: ReportReason.scam,
      );
    }
  }

  group('listings', () {
    test('five different people take a listing down as high risk', () async {
      final p = store.publishedProperties.first;

      await reportBy([1, 2, 3, 4], ReportTarget.listing, p.id);
      expect(store.properties[p.id]!.status, ListingStatus.published);
      expect(store.isHighRisk(p.id), isFalse);

      await reportBy([5], ReportTarget.listing, p.id);
      final down = store.properties[p.id]!;
      expect(down.status, ListingStatus.rejected);
      expect(down.rejectionReason, ReportRules.listingTakedownReason);
      expect(store.isHighRisk(p.id), isTrue);
      expect(store.publishedProperties.map((x) => x.id), isNot(contains(p.id)));
      expect(store.notifications.first.userId, p.agentId);
    });

    test('dismissed reports and repeat reporters don\'t count', () async {
      final p = store.publishedProperties.first;
      await reportBy([1, 2, 3, 4], ReportTarget.listing, p.id);

      actor = _admin;
      final first = (await repo.list()).last;
      await repo.review(first.id, ReportStatus.dismissed);

      // The dismissed reporter reports again: still only four people count.
      await reportBy([1], ReportTarget.listing, p.id);
      expect(store.isHighRisk(p.id), isFalse);
      await reportBy([5], ReportTarget.listing, p.id);
      expect(store.isHighRisk(p.id), isTrue);
    });

    test(
      'the agent can archive a high-risk listing but not resubmit it',
      () async {
        final p = store.publishedProperties.first;
        await reportBy([1, 2, 3, 4, 5], ReportTarget.listing, p.id);

        final listings = DemoAgentListingRepository(store);
        await expectLater(
          listings.changeStatus(p.agentId, p.id, ListingStatus.draft),
          throwsA(
            isA<ValidationFailure>().having(
              (f) => f.message,
              'message',
              ReportRules.highRiskListingError,
            ),
          ),
        );
        final archived = await listings.changeStatus(
          p.agentId,
          p.id,
          ListingStatus.archived,
        );
        expect(archived.status, ListingStatus.archived);
      },
    );

    test('clearing the label restores the listing and starts the count '
        'again', () async {
      final p = store.publishedProperties.firstWhere(
        (x) => x.images.length >= 3,
      );
      await reportBy([1, 2, 3, 4, 5], ReportTarget.listing, p.id);

      actor = _reporter(1);
      await expectLater(repo.highRisk(), throwsA(isA<AuthFailure>()));

      actor = _admin;
      final flagged = await repo.highRisk();
      expect(flagged.single.subjectId, p.id);
      expect(flagged.single.reports, 5);

      await repo.clearHighRisk(ReportTarget.listing, p.id, note: 'Checked.');
      expect(store.isHighRisk(p.id), isFalse);
      expect(store.properties[p.id]!.status, ListingStatus.published);
      expect(store.properties[p.id]!.rejectionReason, isNull);
      expect(await repo.list(status: ReportStatus.open), isEmpty);
      await expectLater(
        repo.clearHighRisk(ReportTarget.listing, p.id),
        throwsA(isA<NotFoundFailure>()),
      );

      // Reports from before the review no longer count.
      await reportBy([6, 7, 8, 9], ReportTarget.listing, p.id);
      expect(store.isHighRisk(p.id), isFalse);
    });
  });

  group('accounts', () {
    test('five reports suspend an agent and hide their listings; clearing '
        'restores both', () async {
      const agentId = 'agt-1';
      final live = store.publishedProperties
          .where((p) => p.agentId == agentId)
          .map((p) => p.id)
          .toList();
      expect(live, isNotEmpty);

      await reportBy([1, 2, 3, 4, 5], ReportTarget.agent, agentId);
      expect(store.isHighRisk(agentId), isTrue);
      expect(store.isSuspended(agentId), isTrue);
      for (final id in live) {
        expect(store.properties[id]!.status, ListingStatus.rejected);
        expect(
          store.properties[id]!.rejectionReason,
          ReportRules.accountTakedownReason,
        );
      }

      actor = _admin;
      expect((await repo.highRisk()).single.target, ReportTarget.agent);
      await repo.clearHighRisk(ReportTarget.agent, agentId);
      expect(store.isHighRisk(agentId), isFalse);
      expect(store.isSuspended(agentId), isFalse);
      for (final id in live) {
        expect(store.properties[id]!.status, isNot(ListingStatus.rejected));
      }
    });

    test('agents report only customers they\'ve dealt with; five agents '
        'suspend the customer', () async {
      final conv = store.conversations.first;
      final customerId = conv.customerId;

      actor = const AppUser(
        id: 'agt-stranger',
        email: 'stranger@test.ng',
        fullName: 'Stranger',
        role: UserRole.agent,
      );
      await expectLater(
        repo.submit(
          target: ReportTarget.customer,
          subjectId: customerId,
          reason: ReportReason.abusive,
        ),
        throwsA(isA<ValidationFailure>()),
      );

      for (var i = 1; i <= 5; i++) {
        store.conversations.add(
          conv.copyWith(id: 'conv-x$i', agentId: 'agt-x$i'),
        );
        actor = AppUser(
          id: 'agt-x$i',
          email: 'x$i@test.ng',
          fullName: 'Agent $i',
          role: UserRole.agent,
        );
        await repo.submit(
          target: ReportTarget.customer,
          subjectId: customerId,
          reason: ReportReason.abusive,
        );
      }
      expect(store.isHighRisk(customerId), isTrue);
      expect(store.isSuspended(customerId), isTrue);

      actor = _admin;
      final flagged = await repo.highRisk();
      expect(flagged.single.target, ReportTarget.customer);
      expect((await repo.list()).first.customerName, isNotNull);
    });
  });

  testWidgets('the admin console shows high-risk items first and clears '
      'them', (tester) async {
    final p = store.publishedProperties.firstWhere((x) => x.images.length >= 3);
    await reportBy([1, 2, 3, 4, 5], ReportTarget.listing, p.id);

    await openAdminAt(tester, '/admin/flagged', store: store);
    expect(find.byKey(const Key('high-risk-section')), findsOneWidget);
    expect(find.text('High risk'), findsWidgets);

    final clear = find.byKey(Key('clear-high-risk-${p.id}'));
    await tester.ensureVisible(clear);
    await tester.tap(clear);
    await settle(tester);
    await tester.enterText(find.byType(TextFormField).last, 'Spoke to agent.');
    await tester.tap(find.widgetWithText(FilledButton, 'Clear label'));
    await settle(tester);

    expect(store.isHighRisk(p.id), isFalse);
    expect(store.properties[p.id]!.status, ListingStatus.published);
    expect(find.byKey(const Key('high-risk-section')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('admin properties label high-risk listings', (tester) async {
    final p = store.publishedProperties.first;
    await reportBy([1, 2, 3, 4, 5], ReportTarget.listing, p.id);

    await openAdminAt(tester, '/admin/properties', store: store);
    expect(find.byKey(Key('clear-high-risk-${p.id}')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an agent reports a customer from the chat', (tester) async {
    final conv = store.conversations.firstWhere(
      (c) => c.agentId == DemoSeed.demoAgentId,
    );
    await openAt(
      tester,
      '/chat/${conv.id}',
      signedInAs: agentEmail,
      store: store,
      size: desktop,
    );
    await tester.tap(find.byKey(const Key('chat-report')));
    await settle(tester);
    expect(find.text('Report this customer'), findsWidgets);

    await tester.tap(find.byKey(const Key('report-reason-abusive')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('send-report')));
    await settle(tester);

    final r = store.reports.single;
    expect(r.target, ReportTarget.customer);
    expect(r.customerId, conv.customerId);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an agent reports a customer from an inspection', (tester) async {
    final ins = store.inspections.firstWhere(
      (i) => i.agentId == DemoSeed.demoAgentId,
    );
    await openAt(
      tester,
      '/agent/inspections',
      signedInAs: agentEmail,
      store: store,
      size: desktop,
    );
    final report = find.byKey(Key('inspection-${ins.id}-report'));
    await tester.ensureVisible(report);
    await tester.tap(report);
    await settle(tester);
    await tester.tap(find.byKey(const Key('report-reason-unresponsive')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('send-report')));
    await settle(tester);

    expect(store.reports.single.customerId, ins.customerId);
    expect(tester.takeException(), isNull);
  });
}
