import 'dart:convert';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:landora/core/services/file_picker_service.dart';
import 'package:landora/shared/data/demo/demo_store.dart';
import 'package:landora/shared/enums/verification_enums.dart';
import 'package:landora/shared/models/verification.dart';

import '../../helpers/test_app.dart';

/// A real 1×1 PNG, so the image content check passes.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

class _FakePicker extends FilePickerService {
  _FakePicker(this.file);
  final PickedFile? file;
  bool? usedCamera;
  bool? usedFrontCamera;

  @override
  Future<PickedFile?> pickImage({
    bool camera = false,
    bool frontCamera = false,
    double maxWidth = 2000,
  }) async {
    usedCamera = camera;
    usedFrontCamera = frontCamera;
    return file;
  }
}

const _agent = 'agt-2';

VerificationApplication _application(
  DemoStore store, {
  VerificationStatus status = VerificationStatus.draft,
}) => VerificationApplication(
  id: 'ver-1',
  agentId: _agent,
  status: status,
  planId: store.plans.first.id,
  legalName: 'Tunde Bakare',
  idKind: IdDocumentKind.nin,
  idNumber: '12345678901',
  phone: '08031234567',
  officeAddress: '24 Allen Avenue, Ikeja',
  state: 'Lagos',
  city: 'Ikeja',
);

void main() {
  testWidgets(
    'an approved agent whose subscription ended sees a paused badge',
    (tester) async {
      final store = DemoStore(latency: Duration.zero);
      store.applications[_agent] = _application(
        store,
        status: VerificationStatus.approved,
      );
      store.agents[_agent] = store.agents[_agent]!.copyWith(
        isVerified: false,
        verifiedAt: null,
      );
      store.subscriptions[_agent] = AgentSubscription(
        id: 'sub-agt-2',
        agentId: _agent,
        planId: store.plans.first.id,
        status: SubscriptionStatus.cancelled,
      );

      await openAt(
        tester,
        '/agent/verification',
        size: desktop,
        signedInAs: agentEmail,
        store: store,
      );

      expect(find.byKey(const Key('verification-paused')), findsOneWidget);
      expect(find.text('Your verified badge is paused'), findsOneWidget);
      expect(find.textContaining('verified agent'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('the documents step asks for a passport photograph first', (
    tester,
  ) async {
    final store = DemoStore(latency: Duration.zero);
    store.applications[_agent] = _application(store);
    final picker = _FakePicker(PickedFile(name: 'me.png', bytes: _png));

    await openAt(
      tester,
      '/agent/verification',
      signedInAs: agentEmail,
      store: store,
      extra: [filePickerServiceProvider.overrideWithValue(picker)],
    );

    // Details are complete, so the flow resumes on them; move on.
    final save = find.text('Save and continue');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await settle(tester);

    final card = find.byKey(const Key('passport-photo-card'));
    expect(card, findsOneWidget);
    expect(find.text('Add photo'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('passport-photo')));
    await tester.tap(find.byKey(const Key('passport-photo')));
    await settle(tester);
    // Phones are offered the camera or the library.
    await tester.tap(find.byKey(const Key('passport-camera')));
    await settle(tester);

    expect(picker.usedCamera, isTrue);
    expect(picker.usedFrontCamera, isTrue);
    final saved = store.applications[_agent]!;
    expect(saved.documentOf(VerificationDocumentType.passportPhoto), isNotNull);
    expect(find.text('Replace'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('on iOS', () {
    setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.iOS);
    tearDown(() => debugDefaultTargetPlatformOverride = null);

    testWidgets('sign-out is confirmed with a native alert', (tester) async {
      await openAt(tester, '/account', signedInAs: customerEmail);
      final tile = find.text('Sign out');
      await tester.scrollUntilVisible(tile, 200);
      await tester.tap(tile);
      await settle(tester);

      expect(find.byType(CupertinoAlertDialog), findsOneWidget);
      await tester.tap(find.byKey(const Key('cancel-sign-out')));
      await settle(tester);
      expect(find.byType(CupertinoAlertDialog), findsNothing);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('the passport photo source uses a native action sheet', (
      tester,
    ) async {
      final store = DemoStore(latency: Duration.zero);
      store.applications[_agent] = _application(store);
      await openAt(
        tester,
        '/agent/verification',
        signedInAs: agentEmail,
        store: store,
        extra: [filePickerServiceProvider.overrideWithValue(_FakePicker(null))],
      );
      final save = find.text('Save and continue');
      await tester.ensureVisible(save);
      await tester.tap(save);
      await settle(tester);

      await tester.ensureVisible(find.byKey(const Key('passport-photo')));
      await tester.tap(find.byKey(const Key('passport-photo')));
      await settle(tester);
      expect(find.byType(CupertinoActionSheet), findsOneWidget);
      await tester.tap(find.text('Cancel').last);
      await settle(tester);
      expect(find.byType(CupertinoActionSheet), findsNothing);
      debugDefaultTargetPlatformOverride = null;
    });
  });
}
