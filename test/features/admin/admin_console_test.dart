import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:landora/core/services/file_picker_service.dart';
import 'package:landora/features/admin/presentation/widgets/admin_widgets.dart';
import 'package:landora/shared/models/paid_placement.dart';
import 'package:go_router/go_router.dart';
import 'package:landora/features/admin/presentation/admin_shell.dart';
import 'package:landora/shared/data/demo/demo_store.dart';
import 'package:landora/shared/enums/listing_status.dart';
import 'package:landora/shared/enums/verification_enums.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/test_app.dart';

Future<void> tapKey(WidgetTester tester, String key) async {
  final finder = find.byKey(Key(key));
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await settle(tester);
}

/// A real 1×1 PNG, so content checks pass.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

class _FakePicker extends FilePickerService {
  @override
  Future<PickedFile?> pickImage({
    bool camera = false,
    bool frontCamera = false,
    double maxWidth = 2000,
  }) async => PickedFile(name: 'banner.png', bytes: _png);
}

/// The count shown on the filter segment labelled [label].
int? filterCount(WidgetTester tester, String label) => tester
    .widget<FilterLabel>(
      find.byWidgetPredicate((w) => w is FilterLabel && w.label == label),
    )
    .count;

void main() {
  group('access', () {
    for (final who in {
      'guests': null,
      'customers': customerEmail,
      'agents': agentEmail,
    }.entries) {
      testWidgets('${who.key} only see the admin sign-in', (tester) async {
        await openAdminAt(tester, '/admin/users', signedInAs: who.value);
        expect(find.text('Admin console'), findsOneWidget);
        expect(find.byType(AdminShell), findsNothing);
      });
    }

    testWidgets(
      'an agent signing in to the admin console is refused and signed out',
      (tester) async {
        await openAdminAt(tester, '/admin', signedInAs: null);
        await tester.enterText(find.byType(TextFormField).at(0), agentEmail);
        await tester.enterText(find.byType(TextFormField).at(1), 'Password123');
        await tester.tap(find.text('Sign in'));
        await settle(tester);
        expect(
          find.text('This account does not have administrator access.'),
          findsOneWidget,
        );
        expect(find.byType(AdminShell), findsNothing);
      },
    );

    testWidgets('administrators reach the console', (tester) async {
      await openAdminAt(tester, '/admin');
      expect(find.byType(AdminShell), findsOneWidget);
      expect(find.byKey(const Key('stat-pending-properties')), findsOneWidget);
    });
  });

  group('every section renders without layout errors', () {
    const paths = [
      '/admin',
      '/admin/users',
      '/admin/agents',
      '/admin/properties',
      '/admin/verification',
      '/admin/subscriptions',
      '/admin/ads',
      '/admin/reports',
      '/admin/settings',
    ];
    for (final size in {
      'desktop': desktop,
      'tablet': tablet,
      'phone': phone,
    }.entries) {
      testWidgets('on ${size.key}', (tester) async {
        await openAdminAt(tester, '/admin', size: size.value);
        for (final path in paths) {
          final container = tester.element(find.byType(AdminShell));
          GoRouter.of(container).go(path);
          await settle(tester);
          expect(tester.takeException(), isNull, reason: path);
          expect(find.byType(AdminShell), findsOneWidget, reason: path);
        }
      });
    }
  });

  group('appearance', () {
    Brightness brightness(WidgetTester tester) =>
        Theme.of(tester.element(find.byType(AdminShell))).brightness;

    testWidgets('the sidebar menu switches between light and dark', (
      tester,
    ) async {
      await openAdminAt(tester, '/admin');
      await tapKey(tester, 'theme-mode-menu');
      await tapKey(tester, 'theme-mode-dark');
      expect(brightness(tester), Brightness.dark);

      await tapKey(tester, 'theme-mode-menu');
      await tapKey(tester, 'theme-mode-light');
      expect(brightness(tester), Brightness.light);
    });

    testWidgets('settings offers system, light and dark', (tester) async {
      await openAdminAt(tester, '/admin/settings');
      final selector = find.byKey(const Key('admin-theme-selector'));
      expect(selector, findsOneWidget);
      for (final label in ['System', 'Light', 'Dark']) {
        expect(
          find.descendant(of: selector, matching: find.text(label)),
          findsOneWidget,
        );
      }
      await tester.tap(
        find.descendant(of: selector, matching: find.text('Dark')),
      );
      await settle(tester);
      expect(brightness(tester), Brightness.dark);
      expect(tester.takeException(), isNull);
    });
  });

  group('actions', () {
    testWidgets('approve a listing awaiting review', (tester) async {
      final store = DemoStore(latency: Duration.zero);
      await openAdminAt(tester, '/admin/properties', store: store);
      await tapKey(tester, 'approve-tb-pending-1');
      await tapKey(tester, 'confirm-action');
      expect(store.properties['tb-pending-1']!.status, ListingStatus.published);
    });

    testWidgets('approve an agent’s verification', (tester) async {
      final store = DemoStore(latency: Duration.zero);
      await openAdminAt(tester, '/admin/verification', store: store);
      await tapKey(tester, 'approve-agt-5');
      await tapKey(tester, 'confirm-action');
      expect(store.applications['agt-5']!.status, VerificationStatus.approved);
      expect(store.agents['agt-5']!.isVerified, isTrue);
    });

    testWidgets('verification filters count their applications', (
      tester,
    ) async {
      final store = DemoStore(latency: Duration.zero);
      int count(VerificationStatus s) =>
          store.applications.values.where((a) => a.status == s).length;
      await openAdminAt(tester, '/admin/verification', store: store);
      final waiting = count(VerificationStatus.submitted);
      expect(waiting, greaterThan(0));
      expect(filterCount(tester, 'New'), waiting);
      expect(
        filterCount(tester, 'Approved'),
        count(VerificationStatus.approved),
      );

      // Moving an application along updates every count.
      await tapKey(tester, 'approve-agt-5');
      await tapKey(tester, 'confirm-action');
      expect(filterCount(tester, 'New'), waiting - 1);
      expect(
        filterCount(tester, 'Approved'),
        count(VerificationStatus.approved),
      );
    });

    testWidgets('paid request filters count each queue', (tester) async {
      final store = DemoStore(latency: Duration.zero);
      await openAdminAt(tester, '/admin/paid-requests', store: store);
      int promos(PaidRequestStatus s) =>
          store.promotions.where((p) => p.status == s).length;
      int ads(PaidRequestStatus s) =>
          store.adApplications.where((a) => a.status == s).length;
      expect(
        filterCount(tester, 'To review'),
        promos(PaidRequestStatus.pendingReview),
      );
      expect(filterCount(tester, 'All'), store.promotions.length);
      expect(
        filterCount(tester, 'Adverts'),
        ads(PaidRequestStatus.pendingReview),
      );

      await tester.tap(find.text('Adverts'));
      await settle(tester);
      expect(
        filterCount(tester, 'Awaiting payment'),
        ads(PaidRequestStatus.approved),
      );
      expect(filterCount(tester, 'All'), store.adApplications.length);
    });

    for (final size in {
      'phone': phone,
      'tablet': tablet,
      'desktop': desktop,
    }.entries) {
      for (final page in ['/admin/verification', '/admin/paid-requests']) {
        testWidgets('$page filter counts fit on ${size.key}', (tester) async {
          await openAdminAt(tester, page, size: size.value);
          expect(find.byType(FilterLabel), findsWidgets);
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('an admin uploads an advert image', (tester) async {
      final store = DemoStore(latency: Duration.zero);
      await openAdminAt(
        tester,
        '/admin/ads',
        store: store,
        extra: [filePickerServiceProvider.overrideWithValue(_FakePicker())],
      );
      await tapKey(tester, 'new-ad');
      await tester.enterText(find.byKey(const Key('ad-title')), 'Open house');
      await tapKey(tester, 'ad-upload-image');
      expect(find.byKey(const Key('ad-remove-image')), findsOneWidget);

      await tapKey(tester, 'save-ad');
      final saved = store.advertisements.firstWhere(
        (a) => a.title == 'Open house',
      );
      expect(saved.imageUrl, isNotNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'suspend and reactivate a user; admins have no suspend button',
      (tester) async {
        final store = DemoStore(latency: Duration.zero);
        await openAdminAt(tester, '/admin/users', store: store);
        expect(find.byKey(const Key('suspend-adm-1')), findsNothing);
        await tapKey(tester, 'suspend-cust-2');
        await tapKey(tester, 'confirm-action');
        expect(store.isSuspended('cust-2'), isTrue);
        await tapKey(tester, 'reactivate-cust-2');
        await tapKey(tester, 'confirm-action');
        expect(store.isSuspended('cust-2'), isFalse);
      },
    );
  });
}
