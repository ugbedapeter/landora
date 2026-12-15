import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:landora/core/errors/failure.dart';
import 'package:landora/core/services/file_picker_service.dart';
import 'package:landora/features/agent/data/repositories/demo_agent_repository.dart';
import 'package:landora/features/verification/data/verification_repositories.dart';
import 'package:landora/features/verification/domain/verification_validator.dart';
import 'package:landora/shared/data/demo/demo_seed.dart';
import 'package:landora/shared/data/demo/demo_store.dart';
import 'package:landora/shared/enums/verification_enums.dart';
import 'package:landora/shared/models/verification.dart';

PickedFile _file(String name, [int size = 128]) =>
    PickedFile(name: name, bytes: Uint8List(size));

/// A real 1×1 PNG, for the passport photograph.
final _png = PickedFile(
  name: 'me.png',
  bytes: Uint8List.fromList([
    0x89,
    0x50,
    0x4E,
    0x47,
    0x0D,
    0x0A,
    0x1A,
    0x0A,
    0x00,
    0x00,
    0x00,
    0x0D,
    0x49,
    0x48,
    0x44,
    0x52,
    0x00,
    0x00,
    0x00,
    0x01,
    0x00,
    0x00,
    0x00,
    0x01,
    0x08,
    0x06,
    0x00,
    0x00,
    0x00,
    0x1F,
    0x15,
    0xC4,
    0x89,
    0x00,
    0x00,
    0x00,
    0x0D,
    0x49,
    0x44,
    0x41,
    0x54,
    0x78,
    0x9C,
    0x63,
    0xF8,
    0xCF,
    0xC0,
    0xF0,
    0x1F,
    0x00,
    0x05,
    0x00,
    0x01,
    0xFF,
    0x89,
    0x99,
    0x3D,
    0x1D,
    0x00,
    0x00,
    0x00,
    0x00,
    0x49,
    0x45,
    0x4E,
    0x44,
    0xAE,
    0x42,
    0x60,
    0x82,
  ]),
);

void main() {
  group('VerificationValidator', () {
    test('NIN must be 11 digits', () {
      expect(
        VerificationValidator.idNumber('1234567890', IdDocumentKind.nin),
        isNotNull,
      );
      expect(
        VerificationValidator.idNumber('12345678901', IdDocumentKind.nin),
        isNull,
      );
      expect(
        VerificationValidator.idNumber('A12345678', IdDocumentKind.passport),
        isNull,
      );
      expect(
        VerificationValidator.idNumber('', IdDocumentKind.passport),
        isNotNull,
      );
    });

    test('CAC number is optional but must be well formed', () {
      expect(VerificationValidator.cacNumber(''), isNull);
      expect(VerificationValidator.cacNumber('RC1234567'), isNull);
      expect(VerificationValidator.cacNumber('BN 123456'), isNull);
      expect(VerificationValidator.cacNumber('hello'), isNotNull);
    });

    test('submitErrors lists everything missing', () {
      const empty = VerificationApplication(id: '', agentId: 'a');
      final errors = VerificationValidator.submitErrors(empty);
      expect(errors, contains('Choose a subscription plan'));
      expect(errors, contains('Choose the state you operate in'));
      expect(errors.where((e) => e.startsWith('Upload')), hasLength(3));
      expect(errors, contains('Upload your passport photograph'));
    });
  });

  group('DemoVerificationRepository', () {
    late DemoStore store;
    late DemoVerificationRepository repo;
    const agent = DemoSeed.demoAgentId;

    setUp(() {
      store = DemoStore(latency: Duration.zero);
      repo = DemoVerificationRepository(store);
    });

    test(
      'offers the two configured monthly plans without invented benefits',
      () async {
        final plans = await repo.plans();
        expect(plans.map((p) => p.monthlyPrice), [15000, 20000]);
        expect(plans.every((p) => p.description == null), isTrue);
      },
    );

    Future<VerificationApplication> completeApplication() async {
      final plans = await repo.plans();
      await repo.saveApplication(
        VerificationApplication(
          id: '',
          agentId: agent,
          planId: plans.first.id,
          legalName: 'Tunde Bakare',
          idKind: IdDocumentKind.nin,
          idNumber: '12345678901',
          phone: '08031234567',
          officeAddress: '24 Allen Avenue, Ikeja',
          state: 'Lagos',
          city: 'Ikeja',
        ),
      );
      await repo.uploadDocument(
        agent,
        VerificationDocumentType.governmentId,
        _file('nin.pdf'),
      );
      await repo.uploadDocument(
        agent,
        VerificationDocumentType.passportPhoto,
        _png,
      );
      return repo.uploadDocument(
        agent,
        VerificationDocumentType.proofOfAddress,
        _file('bill.jpg'),
      );
    }

    test('saving never accepts a client-supplied status', () async {
      final plans = await repo.plans();
      final saved = await repo.saveApplication(
        VerificationApplication(
          id: '',
          agentId: agent,
          planId: plans.first.id,
          status: VerificationStatus.approved,
        ),
      );
      expect(saved.status, VerificationStatus.draft);
    });

    test('documents must be PDF, JPG or PNG and at most 10 MB', () async {
      await repo.saveApplication(
        const VerificationApplication(id: '', agentId: agent),
      );
      expect(
        () => repo.uploadDocument(
          agent,
          VerificationDocumentType.governmentId,
          _file('id.exe'),
        ),
        throwsA(isA<ValidationFailure>()),
      );
      expect(
        () => repo.uploadDocument(
          agent,
          VerificationDocumentType.governmentId,
          _file('id.pdf', FilePickerService.maxDocumentBytes + 1),
        ),
        throwsA(isA<ValidationFailure>()),
      );
    });

    test('uploading the same document type replaces it', () async {
      await completeApplication();
      final replaced = await repo.uploadDocument(
        agent,
        VerificationDocumentType.governmentId,
        _file('passport.png'),
      );
      expect(
        replaced.documents.where(
          (d) => d.type == VerificationDocumentType.governmentId,
        ),
        hasLength(1),
      );
      expect(
        replaced.documentOf(VerificationDocumentType.governmentId)!.fileName,
        'passport.png',
      );
    });

    test('the passport photograph must be a real image', () async {
      await completeApplication();
      for (final bad in [_file('me.pdf'), _file('me.jpg')]) {
        await expectLater(
          repo.uploadDocument(
            agent,
            VerificationDocumentType.passportPhoto,
            bad,
          ),
          throwsA(isA<ValidationFailure>()),
        );
      }
      final app = (await repo.application(agent))!;
      final photo = app.documentOf(VerificationDocumentType.passportPhoto)!;
      // It can be previewed by the agent.
      expect(await repo.documentPreviewUrl(photo), startsWith('memory://'));
    });

    test('applications need a passport photograph', () async {
      final app = await completeApplication();
      await repo.removeDocument(
        agent,
        app.documentOf(VerificationDocumentType.passportPhoto)!.id,
      );
      await expectLater(
        repo.submit(agent),
        throwsA(
          isA<ValidationFailure>().having(
            (f) => f.message,
            'message',
            'Upload your passport photograph',
          ),
        ),
      );
    });

    test('incomplete applications cannot be submitted', () async {
      await repo.saveApplication(
        const VerificationApplication(
          id: '',
          agentId: agent,
          legalName: 'Tunde Bakare',
        ),
      );
      expect(() => repo.submit(agent), throwsA(isA<ValidationFailure>()));
    });

    test(
      'submitting queues for admin review and never verifies the agent',
      () async {
        await completeApplication();
        final submitted = await repo.submit(agent);
        expect(submitted.status, VerificationStatus.submitted);
        expect(submitted.submittedAt, isNotNull);

        // Nothing about the agent or subscription changes automatically.
        final profile = await DemoAgentRepository(store).byId(agent);
        expect(profile?.isVerified, isFalse);
        expect(await repo.subscription(agent), isNull);

        // And the application is locked while it is reviewed.
        expect(
          () => repo.uploadDocument(
            agent,
            VerificationDocumentType.cacCertificate,
            _file('cac.pdf'),
          ),
          throwsA(isA<ValidationFailure>()),
        );
      },
    );
  });
}
