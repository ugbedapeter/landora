import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:landora/core/errors/failure.dart';
import 'package:landora/features/notifications/data/email_preferences_repositories.dart';
import 'package:landora/features/notifications/domain/email_preferences.dart';
import 'package:landora/features/notifications/providers/notification_providers.dart';
import 'package:landora/shared/data/demo/demo_seed.dart';
import 'package:landora/shared/data/demo/demo_store.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/test_app.dart';

/// Saving always fails, to check the switches undo themselves.
class _FailingRepository extends DemoEmailPreferencesRepository {
  _FailingRepository(super.store);

  @override
  Future<void> save(String userId, EmailPreferences preferences) async =>
      throw const NetworkFailure();
}

bool _switchValue(WidgetTester tester, EmailCategory c) =>
    tester.widget<SwitchListTile>(find.byKey(Key('email-${c.name}'))).value;

Future<void> _openSettings(
  WidgetTester tester,
  String email, {
  DemoStore? store,
  List<Override> extra = const [],
}) async {
  await openAt(
    tester,
    '/account/settings',
    signedInAs: email,
    store: store,
    extra: extra,
  );
  await settle(tester);
  await tester.ensureVisible(find.byKey(const Key('email-preferences')));
  await tester.pump();
}

void main() {
  group('UnsubscribeLink', () {
    const user = '0d1c2b3a-4f5e-6d7c-8b9a-0f1e2d3c4b5a';

    test('reads the user and category', () {
      final link = UnsubscribeLink.parse('$user.messages.c2lnbmF0dXJl')!;
      expect(link.userId, user);
      expect(link.category, EmailCategory.messages);
      expect(link.description, 'new message emails');

      final all = UnsubscribeLink.parse(' $user.all.sig ')!;
      expect(all.category, isNull);
      expect(all.token, '$user.all.sig');
    });

    test('rejects malformed links', () {
      for (final bad in [
        null,
        '',
        '$user.messages',
        '$user.account.sig',
        '$user.spam.sig',
        '$user.messages.',
        'a b.messages.sig',
        '$user.messages.sig.extra',
      ]) {
        expect(UnsubscribeLink.parse(bad), isNull, reason: '$bad');
      }
    });
  });

  group('EmailPreferences', () {
    test('everything is on by default and round-trips JSON', () {
      const p = EmailPreferences();
      expect(EmailCategory.values.every(p.isOn), isTrue);
      final off = p.withCategory(EmailCategory.billing, false);
      expect(off.billing, isFalse);
      expect(EmailPreferences.fromJson(off.toJson()), off);
      expect(EmailPreferences.fromJson(const {}), p);
    });

    test('without() turns off one category, or all of them', () {
      const p = EmailPreferences();
      expect(p.without(EmailCategory.messages).messages, isFalse);
      expect(p.without(EmailCategory.messages).billing, isTrue);
      expect(EmailCategory.values.any(p.without(null).isOn), isFalse);
    });

    test('customers see no listing emails', () {
      expect(
        EmailCategory.forRole(isAgent: false),
        isNot(contains(EmailCategory.listings)),
      );
      expect(EmailCategory.forRole(isAgent: true), EmailCategory.values);
    });
  });

  group('DemoEmailPreferencesRepository', () {
    test('saves, loads and applies unsubscribe links', () async {
      final store = DemoStore(latency: Duration.zero);
      final repo = DemoEmailPreferencesRepository(store);
      const id = DemoSeed.demoCustomerId;

      expect(await repo.load(id), const EmailPreferences());
      await repo.save(
        id,
        const EmailPreferences().withCategory(EmailCategory.inspections, false),
      );
      expect((await repo.load(id)).inspections, isFalse);

      await repo.unsubscribe(UnsubscribeLink.parse('$id.messages.sig')!);
      final after = await repo.load(id);
      expect(after.messages, isFalse);
      expect(after.inspections, isFalse, reason: 'kept');
      expect(after.billing, isTrue);

      expect(
        () => repo.unsubscribe(UnsubscribeLink.parse('nobody.all.sig')!),
        throwsA(isA<ValidationFailure>()),
      );
    });
  });

  group('Settings: email notifications', () {
    testWidgets('customers get message, inspection and payment switches', (
      tester,
    ) async {
      await _openSettings(tester, customerEmail);
      expect(find.text('Email notifications'), findsOneWidget);
      for (final c in EmailCategory.forRole(isAgent: false)) {
        expect(find.byKey(Key('email-${c.name}')), findsOneWidget);
      }
      expect(find.byKey(const Key('email-listings')), findsNothing);
      expect(find.textContaining('customer@landora.ng'), findsOneWidget);
    });

    testWidgets('agents also get listing emails, and changes are saved', (
      tester,
    ) async {
      final store = DemoStore(latency: Duration.zero);
      await _openSettings(tester, agentEmail, store: store);
      expect(find.byKey(const Key('email-listings')), findsOneWidget);
      expect(_switchValue(tester, EmailCategory.messages), isTrue);

      await tester.tap(find.byKey(const Key('email-messages')));
      await settle(tester);

      expect(_switchValue(tester, EmailCategory.messages), isFalse);
      expect(store.emailPreferences[DemoSeed.demoAgentId]?['messages'], false);
      expect(store.emailPreferences[DemoSeed.demoAgentId]?['billing'], true);
    });

    testWidgets('a failed save puts the switch back and says why', (
      tester,
    ) async {
      final store = DemoStore(latency: Duration.zero);
      await _openSettings(
        tester,
        customerEmail,
        store: store,
        extra: [
          emailPreferencesRepositoryProvider.overrideWithValue(
            _FailingRepository(store),
          ),
        ],
      );

      await tester.tap(find.byKey(const Key('email-inspections')));
      await tester.pump();
      await tester.pump();

      expect(_switchValue(tester, EmailCategory.inspections), isTrue);
      expect(find.text(const NetworkFailure().message), findsOneWidget);
    });

    testWidgets('signed out, there is nothing to set', (tester) async {
      await openAt(tester, '/account/settings');
      expect(find.byKey(const Key('email-preferences')), findsNothing);
    });
  });

  group('Unsubscribe page', () {
    testWidgets('asks first, then turns the category off', (tester) async {
      final store = DemoStore(latency: Duration.zero);
      await openAt(
        tester,
        '/unsubscribe?u=${DemoSeed.demoCustomerId}.inspections.sig',
        store: store,
      );

      expect(find.text('Stop inspection emails?'), findsOneWidget);
      expect(
        store.emailPreferences,
        isEmpty,
        reason: 'nothing until confirmed',
      );

      await tester.tap(find.byKey(const Key('unsubscribe-confirm')));
      await settle(tester);

      expect(find.text('You’re unsubscribed'), findsOneWidget);
      expect(
        store.emailPreferences[DemoSeed.demoCustomerId]?['inspections'],
        false,
      );
      expect(
        store.emailPreferences[DemoSeed.demoCustomerId]?['messages'],
        true,
      );
    });

    testWidgets('a broken link says so', (tester) async {
      await openAt(tester, '/unsubscribe?u=garbage');
      expect(find.text('This link doesn’t work'), findsOneWidget);
      expect(find.byKey(const Key('unsubscribe-confirm')), findsNothing);
    });

    testWidgets('a rejected link shows the reason and can be retried', (
      tester,
    ) async {
      await openAt(tester, '/unsubscribe?u=nobody.all.sig');
      expect(find.text('Stop all optional emails?'), findsOneWidget);

      await tester.tap(find.byKey(const Key('unsubscribe-confirm')));
      await settle(tester);

      expect(find.text('This link is invalid.'), findsOneWidget);
      expect(find.byKey(const Key('unsubscribe-confirm')), findsOneWidget);
    });
  });
}
