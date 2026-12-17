import 'package:flutter_test/flutter_test.dart';
import 'package:landora/core/errors/failure.dart';
import 'package:landora/features/admin/data/admin_repositories.dart';
import 'package:landora/features/admin/domain/admin_entities.dart';
import 'package:landora/features/admin/domain/admin_repository.dart';
import 'package:landora/features/authentication/data/repositories/mock_auth_repository.dart';
import 'package:landora/shared/data/demo/demo_store.dart';
import 'package:landora/shared/enums/ad_placement.dart';
import 'package:landora/shared/enums/listing_status.dart';
import 'package:landora/shared/enums/user_role.dart';
import 'package:landora/shared/enums/verification_enums.dart';
import 'package:landora/shared/models/advertisement.dart';
import 'package:landora/shared/models/app_user.dart';
import 'package:landora/shared/models/platform_settings.dart';

const admin = AppUser(
  id: 'adm-1',
  email: 'admin@landora.ng',
  fullName: 'Admin',
  role: UserRole.admin,
);
const agent = AppUser(
  id: 'agt-2',
  email: 'agent@landora.ng',
  fullName: 'Agent',
  role: UserRole.agent,
);
const customer = AppUser(
  id: 'cust-1',
  email: 'customer@landora.ng',
  fullName: 'Customer',
);

void main() {
  late DemoStore store;
  AppUser? actor;
  late DemoAdminRepository repo;

  setUp(() {
    store = DemoStore(latency: Duration.zero);
    actor = admin;
    repo = DemoAdminRepository(store, actor: () => actor);
  });

  group('only administrators', () {
    final calls = <String, Future<Object?> Function(AdminRepository r)>{
      'stats': (r) => r.stats(),
      'reports': (r) => r.reports(),
      'users': (r) => r.users(),
      'suspend': (r) => r.setSuspended('cust-2', suspended: true),
      'agents': (r) => r.agents(),
      'revoke': (r) => r.revokeVerification('agt-1', reason: 'Licence expired'),
      'properties': (r) => r.properties(),
      'approve listing': (r) => r.reviewProperty('tb-pending-1', approve: true),
      'archive': (r) => r.archiveProperty('epe-007'),
      'feature': (r) => r.setFeatured('epe-007', featured: true),
      'applications': (r) => r.applications(),
      'approve agent': (r) =>
          r.reviewApplication('agt-5', VerificationStatus.approved),
      'subscriptions': (r) => r.subscriptions(),
      'plans': (r) => r.plans(),
      'ads': (r) => r.ads(),
      'delete ad': (r) => r.deleteAd('x'),
      'settings': (r) => r.settings(),
      'save settings': (r) => r.saveSettings(const PlatformSettings()),
      'send announcement': (r) => r.sendAnnouncement(
        audience: AnnouncementAudience.everyone,
        title: 'Hello everyone',
        body: 'A message',
      ),
      'announcements': (r) => r.announcements(),
    };

    for (final who in <String, AppUser?>{
      'guests': null,
      'customers': customer,
      'agents': agent,
    }.entries) {
      test('${who.key} are refused everywhere', () async {
        actor = who.value;
        for (final call in calls.entries) {
          await expectLater(
            call.value(repo),
            throwsA(isA<AuthFailure>()),
            reason: call.key,
          );
        }
        // Nothing changed.
        expect(
          store.properties['tb-pending-1']!.status,
          ListingStatus.pendingReview,
        );
        expect(
          store.applications['agt-5']!.status,
          VerificationStatus.submitted,
        );
        expect(store.agents['agt-5']!.isVerified, isFalse);
        expect(store.isSuspended('cust-2'), isFalse);
      });
    }

    test('a suspended administrator is refused', () async {
      store.accounts['adm-1'] = store.accounts['adm-1']!.copyWith(
        suspendedAt: DateTime.now(),
      );
      await expectLater(repo.stats(), throwsA(isA<AuthFailure>()));
    });
  });

  group('listings', () {
    test('approve publishes a listing in review and tells the agent', () async {
      final p = await repo.reviewProperty('tb-pending-1', approve: true);
      expect(p.status, ListingStatus.published);
      expect(store.notifications.first.userId, p.agentId);
    });

    test('rejection needs a reason; drafts can’t be published', () async {
      await expectLater(
        repo.reviewProperty('tb-pending-1', approve: false, reason: 'no'),
        throwsA(isA<ValidationFailure>()),
      );
      await expectLater(
        repo.reviewProperty('tb-draft-1', approve: true),
        throwsA(isA<ValidationFailure>()),
      );
      final p = await repo.reviewProperty(
        'tb-pending-1',
        approve: false,
        reason: 'Photos are blurry',
      );
      expect(p.status, ListingStatus.rejected);
      expect(p.rejectionReason, 'Photos are blurry');
    });

    test(
      'only published listings can be featured; archiving unfeatures',
      () async {
        await expectLater(
          repo.setFeatured('tb-draft-1', featured: true),
          throwsA(isA<ValidationFailure>()),
        );
        expect(
          (await repo.setFeatured('epe-007', featured: true)).isFeatured,
          isTrue,
        );
        final archived = await repo.archiveProperty('epe-007');
        expect(archived.status, ListingStatus.archived);
        expect(archived.isFeatured, isFalse);
      },
    );
  });

  group('verification and subscriptions', () {
    test(
      'approval verifies the agent and opens a subscription awaiting payment',
      () async {
        store.subscriptions.remove('agt-5');
        final a = await repo.reviewApplication(
          'agt-5',
          VerificationStatus.approved,
        );
        expect(a.status, VerificationStatus.approved);
        expect(store.agents['agt-5']!.isVerified, isTrue);
        expect(
          store.subscriptions['agt-5']!.status,
          SubscriptionStatus.pendingPayment,
        );
        expect(store.notifications.first.userId, 'agt-5');
      },
    );

    test('rejection needs a note and leaves the agent unverified', () async {
      await expectLater(
        repo.reviewApplication('agt-5', VerificationStatus.rejected),
        throwsA(isA<ValidationFailure>()),
      );
      await repo.reviewApplication(
        'agt-5',
        VerificationStatus.rejected,
        note: 'The ID photo is unreadable',
      );
      expect(store.agents['agt-5']!.isVerified, isFalse);
      await expectLater(
        repo.reviewApplication('agt-5', VerificationStatus.approved),
        throwsA(isA<ValidationFailure>()),
        reason: 'a rejected application must be resubmitted first',
      );
    });

    test('admins can never mark a subscription active or paid', () async {
      final sub = (await repo.subscriptions()).first;
      await expectLater(
        repo.setSubscriptionStatus(sub.id, SubscriptionStatus.active),
        throwsA(isA<ValidationFailure>()),
      );
      expect(
        (await repo.setSubscriptionStatus(
          sub.id,
          SubscriptionStatus.cancelled,
        )).status,
        SubscriptionStatus.cancelled,
      );
      expect(
        store.subscriptions.values.where(
          (s) => s.status == SubscriptionStatus.active,
        ),
        isEmpty,
      );
    });

    test('revoking needs a reason and removes the badge', () async {
      final verified = store.agents.values.firstWhere((a) => a.isVerified);
      await expectLater(
        repo.revokeVerification(verified.id, reason: ''),
        throwsA(isA<ValidationFailure>()),
      );
      final revoked = await repo.revokeVerification(
        verified.id,
        reason: 'Licence expired',
      );
      expect(revoked.isVerified, isFalse);
    });
  });

  group('users', () {
    test('suspension: not yourself, not another admin', () async {
      await expectLater(
        repo.setSuspended('adm-1', suspended: true),
        throwsA(isA<ValidationFailure>()),
      );
      store.accounts['adm-2'] = store.accounts['adm-1']!.copyWith(id: 'adm-2');
      await expectLater(
        repo.setSuspended('adm-2', suspended: true),
        throwsA(isA<ValidationFailure>()),
      );
      expect(
        (await repo.setSuspended('cust-1', suspended: true)).isSuspended,
        isTrue,
      );
      expect(store.isSuspended('cust-1'), isTrue);
      expect(
        (await repo.setSuspended('cust-1', suspended: false)).isSuspended,
        isFalse,
      );
    });

    test('suspended accounts cannot sign in', () async {
      await repo.setSuspended('cust-1', suspended: true);
      final auth = MockAuthRepository(
        latency: Duration.zero,
        isSuspended: store.isSuspended,
      );
      await expectLater(
        auth.signIn(
          email: 'customer@landora.ng',
          password: MockAuthRepository.demoPassword,
        ),
        throwsA(
          isA<AuthFailure>().having((f) => f.code, 'code', 'user_banned'),
        ),
      );
      await repo.setSuspended('cust-1', suspended: false);
      expect(
        (await auth.signIn(
          email: 'customer@landora.ng',
          password: MockAuthRepository.demoPassword,
        )).id,
        'cust-1',
      );
    });
  });

  group('ads and settings', () {
    final start = DateTime(2026, 12, 10);
    Advertisement ad({
      String title = 'Holiday homes',
      String? url,
      DateTime? end,
    }) => Advertisement(
      id: '',
      title: title,
      placement: AdPlacement.homeBanner,
      startsAt: start,
      endsAt: end ?? start.add(const Duration(days: 7)),
      targetUrl: url,
    );

    test('ads are validated', () async {
      await expectLater(
        repo.saveAd(ad(title: 'x')),
        throwsA(isA<ValidationFailure>()),
      );
      await expectLater(
        repo.saveAd(ad(url: 'http://insecure.example')),
        throwsA(isA<ValidationFailure>()),
      );
      await expectLater(
        repo.saveAd(ad(url: 'javascript:alert(1)')),
        throwsA(isA<ValidationFailure>()),
      );
      await expectLater(
        repo.saveAd(ad(end: start)),
        throwsA(isA<ValidationFailure>()),
      );
      final saved = await repo.saveAd(ad(url: 'https://landora.ng/offers'));
      expect(saved.id, isNotEmpty);
      expect(await repo.ads(), hasLength(1));
      await repo.deleteAd(saved.id);
      expect(await repo.ads(), isEmpty);
    });

    test('settings are validated and saved', () async {
      await expectLater(
        repo.saveSettings(PlatformSettings(announcement: 'x' * 201)),
        throwsA(isA<ValidationFailure>()),
      );
      await repo.saveSettings(
        const PlatformSettings(
          inspectionsEnabled: false,
          announcement: 'Maintenance on Sunday',
        ),
      );
      expect(store.settings.inspectionsEnabled, isFalse);
      expect((await repo.settings()).announcement, 'Maintenance on Sunday');
    });
  });

  test('admin validators', () {
    expect(AdminValidator.planPrice('15,000'), isNull);
    expect(AdminValidator.planPrice('0'), isNotNull);
    expect(AdminValidator.planName('A'), isNotNull);
    expect(AdminValidator.httpsUrl('https://landora.ng'), isNull);
    expect(AdminValidator.httpsUrl('ftp://x'), isNotNull);
  });

  test(
    'cancelling a subscription hides the verified badge until reopened',
    () async {
      expect(store.agents['agt-1']!.isVerified, isTrue);
      await repo.setSubscriptionStatus(
        'sub-agt-1',
        SubscriptionStatus.cancelled,
      );
      expect(store.agents['agt-1']!.isVerified, isFalse);
      expect(
        store.publishedProperties
            .where((p) => p.agentId == 'agt-1')
            .every((p) => !p.agentVerified),
        isTrue,
      );
      expect(store.notifications.first.title, 'Your verified badge is paused');

      await repo.setSubscriptionStatus(
        'sub-agt-1',
        SubscriptionStatus.pendingPayment,
      );
      expect(store.agents['agt-1']!.isVerified, isTrue);
      expect(store.notifications.first.title, 'Your verified badge is back');
    },
  );

  test('an expired subscription hides the badge too', () async {
    await repo.setSubscriptionStatus('sub-agt-1', SubscriptionStatus.expired);
    expect(store.agents['agt-1']!.isVerified, isFalse);
  });
}
