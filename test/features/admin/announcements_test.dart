import 'package:flutter_test/flutter_test.dart';
import 'package:landora/core/errors/failure.dart';
import 'package:landora/features/admin/data/admin_repositories.dart';
import 'package:landora/features/admin/domain/admin_entities.dart';
import 'package:landora/shared/data/demo/demo_store.dart';
import 'package:landora/shared/enums/notification_type.dart';
import 'package:landora/shared/enums/user_role.dart';
import 'package:landora/shared/models/app_user.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/test_app.dart';

const admin = AppUser(
  id: 'adm-1',
  email: 'admin@landora.ng',
  fullName: 'Admin',
  role: UserRole.admin,
);

void main() {
  group('repository', () {
    late DemoStore store;
    late DemoAdminRepository repo;
    var now = DateTime(2026, 12, 17, 10);

    setUp(() {
      store = DemoStore(latency: Duration.zero);
      now = DateTime(2026, 12, 17, 10);
      repo = DemoAdminRepository(store, actor: () => admin, clock: () => now);
    });

    Set<String> recipientsOf(String title) => {
      for (final n in store.notifications)
        if (n.title == title) n.userId,
    };

    Set<String> active(Set<UserRole> roles) => {
      for (final u in store.accounts.values)
        if (roles.contains(u.role) && !u.isSuspended) u.id,
    };

    test('reaches only the chosen group, never admins', () async {
      final result = await repo.sendAnnouncement(
        audience: AnnouncementAudience.agents,
        title: 'Boost week',
        body: 'Half price boosts until Friday.',
        link: AnnouncementLink.promotions,
      );
      final agents = active({UserRole.agent});
      expect(recipientsOf('Boost week'), agents);
      expect(result.recipients, agents.length);

      await repo.sendAnnouncement(
        audience: AnnouncementAudience.everyone,
        title: 'Merry Christmas',
        body: 'From all of us at Landora.',
      );
      expect(
        recipientsOf('Merry Christmas'),
        active({UserRole.customer, UserRole.agent}),
      );
      final sample = store.notifications.firstWhere(
        (n) => n.title == 'Boost week',
      );
      expect(sample.type, NotificationType.system);
      expect(sample.route, '/agent/promotions');
    });

    test('suspended accounts are left out', () async {
      final customer = store.accounts.values.firstWhere(
        (u) => u.role == UserRole.customer,
      );
      store.accounts[customer.id] = customer.copyWith(suspendedAt: now);
      await repo.sendAnnouncement(
        audience: AnnouncementAudience.customers,
        title: 'Hello customers',
        body: 'Hi.',
      );
      expect(recipientsOf('Hello customers'), isNot(contains(customer.id)));
    });

    test('checks the title, message and link', () async {
      Future<void> refused(Future<Object?> call) =>
          expectLater(call, throwsA(isA<ValidationFailure>()));
      await refused(
        repo.sendAnnouncement(
          audience: AnnouncementAudience.everyone,
          title: 'Hi',
          body: 'Too short a title',
        ),
      );
      await refused(
        repo.sendAnnouncement(
          audience: AnnouncementAudience.everyone,
          title: 'Hello there',
          body: '   ',
        ),
      );
      await refused(
        repo.sendAnnouncement(
          audience: AnnouncementAudience.customers,
          title: 'Hello there',
          body: 'Agents only link',
          link: AnnouncementLink.agentDashboard,
        ),
      );
      expect(store.announcementLog, isEmpty);
    });

    test('the same announcement waits 10 minutes before going again', () async {
      Future<Object?> send() => repo.sendAnnouncement(
        audience: AnnouncementAudience.everyone,
        title: 'Big news',
        body: 'Something new.',
      );
      await send();
      await expectLater(send(), throwsA(isA<ValidationFailure>()));
      now = now.add(const Duration(minutes: 11));
      await send();

      final sent = await repo.announcements();
      expect(sent, hasLength(2));
      expect(sent.first.sentAt, now);
      expect(sent.first.audience, AnnouncementAudience.everyone);
    });
  });

  group('screen', () {
    testWidgets('sends an announcement after confirming', (tester) async {
      final store = DemoStore(latency: Duration.zero);
      await openAdminAt(tester, '/admin/announcements', store: store);
      expect(find.text('Nothing sent yet'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('announcement-audience')),
          matching: find.text('Agents'),
        ),
      );
      await settle(tester);
      await tester.enterText(
        find.byKey(const Key('announcement-title')),
        'Verified agents rank higher',
      );
      await tester.enterText(
        find.byKey(const Key('announcement-body')),
        'Get your badge this week.',
      );
      await settle(tester);
      // The preview follows what's typed.
      expect(
        find.descendant(
          of: find.byKey(const Key('announcement-preview')),
          matching: find.text('Verified agents rank higher'),
        ),
        findsOneWidget,
      );

      await tester.ensureVisible(find.byKey(const Key('send-announcement')));
      await tester.tap(find.byKey(const Key('send-announcement')));
      await settle(tester);
      expect(find.text('Send to all agents?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('confirm-action')));
      await settle(tester);

      final agents = store.accounts.values
          .where((u) => u.role == UserRole.agent && !u.isSuspended)
          .length;
      expect(
        store.notifications.where(
          (n) => n.title == 'Verified agents rank higher',
        ),
        hasLength(agents),
      );
      expect(find.textContaining('Sent to $agents'), findsOneWidget);
      // Listed under recently sent, and the form is cleared.
      expect(find.text('Get your badge this week.'), findsOneWidget);
      expect(find.text('Nothing sent yet'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('nothing is sent with an empty form', (tester) async {
      final store = DemoStore(latency: Duration.zero);
      await openAdminAt(tester, '/admin/announcements', store: store);
      await tester.ensureVisible(find.byKey(const Key('send-announcement')));
      await tester.tap(find.byKey(const Key('send-announcement')));
      await settle(tester);
      expect(find.text('Use 3–80 characters'), findsOneWidget);
      expect(find.text('Write a message'), findsOneWidget);
      expect(find.byKey(const Key('confirm-action')), findsNothing);
      expect(store.announcementLog, isEmpty);
    });

    testWidgets('the console links to it', (tester) async {
      await openAdminAt(tester, '/admin');
      await tester.tap(find.byKey(const Key('admin-nav-admin-announcements')));
      await settle(tester);
      expect(find.text('Recently sent'), findsOneWidget);
    });
  });
}
