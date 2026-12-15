import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/failure.dart';
import '../../../core/errors/supabase_errors.dart';
import '../../../core/services/file_picker_service.dart';
import '../../../core/services/image_validator.dart';
import '../../../core/services/memory_image_store.dart';
import '../../../shared/data/demo/demo_store.dart';
import '../../../shared/data/demo/demo_subscriptions.dart';
import '../../../shared/enums/verification_enums.dart';
import '../../../shared/models/verification.dart';
import '../domain/verification_repository.dart';
import '../domain/verification_validator.dart';

void _ensureEditable(VerificationApplication? a) {
  if (a != null && !a.status.canEdit) {
    throw const ValidationFailure(
      'Your application is with the Landora review team and can’t be changed right now.',
    );
  }
}

/// Checks a document before upload and returns the extension and content
/// type to store it with. Passport photos must be real images (checked by
/// their bytes, not their name).
({String extension, String contentType}) _ensureDocumentAllowed(
  VerificationDocumentType type,
  PickedFile file,
) {
  if (type.isPhoto) {
    final error = ImageValidator.validate(file.name, file.bytes);
    if (error != null) {
      throw const ValidationFailure(
        'Your passport photograph must be a JPG, PNG or WebP image up to 10 MB.',
      );
    }
    final format = ImageValidator.sniff(file.bytes)!;
    return (extension: format.extension, contentType: format.contentType);
  }
  if (!FilePickerService.documentExtensions.contains(file.extension)) {
    throw const ValidationFailure('Upload a PDF, JPG or PNG file.');
  }
  if (file.sizeInBytes > FilePickerService.maxDocumentBytes) {
    throw const ValidationFailure('Files must be 10 MB or smaller.');
  }
  return (extension: file.extension, contentType: file.contentType);
}

void _ensureSubmittable(VerificationApplication a) {
  final errors = VerificationValidator.submitErrors(a);
  if (errors.isNotEmpty) throw ValidationFailure(errors.first);
}

class DemoVerificationRepository implements VerificationRepository {
  DemoVerificationRepository(this._store);

  final DemoStore _store;

  @override
  Future<List<SubscriptionPlan>> plans() async {
    await _store.delay();
    return _store.plans.where((p) => p.isActive).toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
  }

  @override
  Future<VerificationApplication?> application(String agentId) async {
    await _store.delay();
    return _store.applications[agentId];
  }

  @override
  Future<VerificationApplication> saveApplication(
    VerificationApplication application,
  ) async {
    await _store.delay();
    final existing = _store.applications[application.agentId];
    _ensureEditable(existing);
    // Status, review fields and documents are never taken from the client.
    final saved = application.copyWith(
      id: existing?.id ?? _store.newId('ver'),
      status: existing?.status == VerificationStatus.rejected
          ? VerificationStatus.rejected
          : VerificationStatus.draft,
      documents: existing?.documents ?? const [],
      submittedAt: existing?.submittedAt,
      reviewedAt: existing?.reviewedAt,
      reviewNote: existing?.reviewNote,
    );
    _store.applications[application.agentId] = saved;
    return saved;
  }

  VerificationApplication _require(String agentId) {
    final a = _store.applications[agentId];
    if (a == null) {
      throw const ValidationFailure(
        'Save your details before uploading documents.',
      );
    }
    return a;
  }

  @override
  Future<VerificationApplication> uploadDocument(
    String agentId,
    VerificationDocumentType type,
    PickedFile file,
  ) async {
    await _store.delay();
    final a = _require(agentId);
    _ensureEditable(a);
    _ensureDocumentAllowed(type, file);
    final doc = VerificationDocument(
      id: _store.newId('doc'),
      type: type,
      fileName: file.name,
      // Demo files aren't stored anywhere, except photos, which are kept
      // in memory so they can be previewed.
      storagePath: type.isPhoto
          ? MemoryImageStore.put(file.bytes)
          : '$agentId/${type.name}/${file.name}',
      uploadedAt: DateTime.now(),
    );
    final updated = a.copyWith(
      documents: [...a.documents.where((d) => d.type != type), doc],
    );
    _store.applications[agentId] = updated;
    return updated;
  }

  @override
  Future<VerificationApplication> removeDocument(
    String agentId,
    String documentId,
  ) async {
    await _store.delay();
    final a = _require(agentId);
    _ensureEditable(a);
    final updated = a.copyWith(
      documents: a.documents.where((d) => d.id != documentId).toList(),
    );
    _store.applications[agentId] = updated;
    return updated;
  }

  @override
  Future<VerificationApplication> submit(String agentId) async {
    await _store.delay();
    final a = _require(agentId);
    _ensureEditable(a);
    _ensureSubmittable(a);
    // Submission only queues the application; approval is an admin action.
    final submitted = a.copyWith(
      status: VerificationStatus.submitted,
      submittedAt: DateTime.now(),
    );
    _store.applications[agentId] = submitted;
    return submitted;
  }

  @override
  Future<AgentSubscription?> subscription(String agentId) async {
    await _store.delay();
    // Stands in for the hourly `expire_due_subscriptions` job.
    expireDemoSubscriptions(_store);
    return _store.subscriptions[agentId];
  }

  @override
  Future<String> documentPreviewUrl(VerificationDocument document) async {
    if (!MemoryImageStore.isMemoryUrl(document.storagePath)) {
      throw const ValidationFailure(
        'Previews need the Supabase backend. In demo mode files aren’t stored.',
      );
    }
    return document.storagePath;
  }
}

/// Supabase implementation. Documents go to the private
/// `verification-documents` bucket under `<agent id>/…`; storage policies
/// allow only the owner and administrators to read them.
class SupabaseVerificationRepository implements VerificationRepository {
  SupabaseVerificationRepository(this._client);

  final SupabaseClient _client;

  static const bucket = 'verification-documents';
  static const _select = '*, documents:verification_documents(*)';

  @override
  Future<List<SubscriptionPlan>> plans() => guardSupabase(() async {
    final rows = await _client
        .from('subscription_plans')
        .select()
        .eq('is_active', true)
        .order('sort_order');
    return rows.map(SubscriptionPlan.fromJson).toList();
  });

  @override
  Future<VerificationApplication?> application(String agentId) =>
      guardSupabase(() async {
        final row = await _client
            .from('verification_applications')
            .select(_select)
            .eq('agent_id', agentId)
            .maybeSingle();
        return row == null ? null : VerificationApplication.fromJson(row);
      });

  Future<VerificationApplication> _requireApp(String agentId) async {
    final a = await application(agentId);
    if (a == null) {
      throw const ValidationFailure(
        'Save your details before uploading documents.',
      );
    }
    return a;
  }

  @override
  Future<VerificationApplication> saveApplication(VerificationApplication a) =>
      guardSupabase(() async {
        final existing = await application(a.agentId);
        _ensureEditable(existing);
        final columns = {
          'agent_id': a.agentId,
          'plan_id': a.planId,
          'legal_name': a.legalName.trim(),
          'business_name': a.businessName?.trim(),
          'cac_number': a.cacNumber?.trim(),
          'id_kind': a.idKind?.dbValue,
          'id_number': a.idNumber.trim(),
          'phone': a.phone.trim(),
          'office_address': a.officeAddress.trim(),
          'state': a.state,
          'city': a.city,
        };
        if (existing == null) {
          await _client.from('verification_applications').insert(columns);
        } else {
          await _client
              .from('verification_applications')
              .update(columns)
              .eq('id', existing.id);
        }
        return _requireApp(a.agentId);
      });

  @override
  Future<VerificationApplication> uploadDocument(
    String agentId,
    VerificationDocumentType type,
    PickedFile file,
  ) => guardSupabase(() async {
    final a = await _requireApp(agentId);
    _ensureEditable(a);
    final kind = _ensureDocumentAllowed(type, file);
    final previous = a.documentOf(type);
    final typeValue = type.dbValue;
    final path =
        '$agentId/${DateTime.now().millisecondsSinceEpoch}_$typeValue.${kind.extension}';
    await _client.storage
        .from(bucket)
        .uploadBinary(
          path,
          file.bytes,
          fileOptions: FileOptions(
            contentType: kind.contentType,
            upsert: false,
          ),
        );
    await _client.from('verification_documents').insert({
      'application_id': a.id,
      'type': typeValue,
      'file_name': file.name,
      'storage_path': path,
    });
    if (previous != null) {
      await _client
          .from('verification_documents')
          .delete()
          .eq('id', previous.id);
      await _client.storage.from(bucket).remove([previous.storagePath]);
    }
    return _requireApp(agentId);
  });

  @override
  Future<VerificationApplication> removeDocument(
    String agentId,
    String documentId,
  ) => guardSupabase(() async {
    final a = await _requireApp(agentId);
    _ensureEditable(a);
    final doc = a.documents.where((d) => d.id == documentId).firstOrNull;
    if (doc == null) return a;
    await _client.from('verification_documents').delete().eq('id', doc.id);
    await _client.storage.from(bucket).remove([doc.storagePath]);
    return _requireApp(agentId);
  });

  @override
  Future<VerificationApplication> submit(String agentId) =>
      guardSupabase(() async {
        final a = await _requireApp(agentId);
        _ensureEditable(a);
        _ensureSubmittable(a);
        // The database trigger allows agents only draft/rejected -> submitted.
        await _client
            .from('verification_applications')
            .update({
              'status': 'submitted',
              'submitted_at': DateTime.now().toUtc().toIso8601String(),
            })
            .eq('id', a.id);
        return _requireApp(agentId);
      });

  @override
  Future<AgentSubscription?> subscription(String agentId) =>
      guardSupabase(() async {
        final row = await _client
            .from('subscriptions')
            .select()
            .eq('agent_id', agentId)
            .order('created_at', ascending: false)
            .limit(1)
            .maybeSingle();
        return row == null ? null : AgentSubscription.fromJson(row);
      });

  @override
  Future<String> documentPreviewUrl(VerificationDocument document) =>
      guardSupabase(
        () => _client.storage
            .from(bucket)
            .createSignedUrl(document.storagePath, 300),
      );
}
