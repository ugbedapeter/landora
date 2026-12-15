import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/errors/supabase_errors.dart';
import '../../../../core/services/image_validator.dart';
import '../../../../core/services/memory_image_store.dart';
import '../../../../shared/enums/listing_status.dart';
import '../../../../shared/models/property.dart';
import '../../../properties/data/repositories/supabase_property_repository.dart';
import '../../domain/entities/listing_input.dart';
import '../../domain/listing_status_policy.dart';
import '../../domain/repositories/agent_listing_repository.dart';
import 'listing_save_rules.dart';

/// [AgentListingRepository] over `properties`, `property_images` and the
/// public `property-images` storage bucket.
///
/// Row-level security restricts agents to rows where `agent_id = auth.uid()`
/// and the `enforce_listing_status` trigger rejects any agent attempt to
/// publish or reject, so these checks cannot be bypassed by a modified app.
class SupabaseAgentListingRepository implements AgentListingRepository {
  SupabaseAgentListingRepository(this._client);

  final SupabaseClient _client;

  static const bucket = 'property-images';

  SupabaseQueryBuilder get _properties => _client.from('properties');
  SupabaseQueryBuilder get _images => _client.from('property_images');

  /// Listing columns, images and the agent-only view count.
  static const _select =
      '${SupabasePropertyRepository.select}, listing_stats(view_count)';

  @override
  Future<List<Property>> myListings(String agentId) => guardSupabase(() async {
    final rows = await _properties
        .select(_select)
        .eq('agent_id', agentId)
        .order('updated_at', ascending: false);
    return rows.map(Property.fromJson).toList();
  });

  @override
  Future<Property> getListing(String agentId, String id) =>
      guardSupabase(() async {
        final row = await _properties
            .select(_select)
            .eq('agent_id', agentId)
            .eq('id', id)
            .maybeSingle();
        if (row == null) throw const NotFoundFailure();
        return Property.fromJson(row);
      });

  @override
  Future<Property> save(
    String agentId,
    ListingInput input, {
    bool submit = false,
    UploadProgress? onProgress,
  }) => guardSupabase(() async {
    // Check every new photo before writing anything.
    final formats = <ListingImageDraft, ImageFormat>{};
    for (final img in input.images.where((i) => i.isNew)) {
      final error = ImageValidator.validate(
        img.fileName ?? 'photo',
        img.bytes!,
      );
      if (error != null) throw ValidationFailure(error);
      formats[img] = ImageValidator.sniff(img.bytes!)!;
    }
    final existing = input.id == null
        ? null
        : await getListing(agentId, input.id!);
    final status = statusAfterSave(
      input,
      current: existing?.status,
      submit: submit,
    );
    final columns = input.toColumns();

    // 1. Content first, keeping the current status, so photos can be
    //    attached before the listing enters the review queue.
    final String id;
    if (existing == null) {
      final row = await _properties
          .insert({
            ...columns,
            'agent_id': agentId,
            'status': ListingStatus.draft.dbValue,
          })
          .select('id')
          .single();
      id = row['id'] as String;
    } else {
      id = existing.id;
      await _properties.update(columns).eq('id', id).eq('agent_id', agentId);
    }

    // 2. Photos.
    await _syncImages(agentId, id, input, existing, formats, onProgress);

    // 3. Status last; the database trigger validates the transition.
    final currentStatus = existing?.status ?? ListingStatus.draft;
    if (status != currentStatus) {
      await _properties
          .update({'status': status.dbValue})
          .eq('id', id)
          .eq('agent_id', agentId);
    }
    return getListing(agentId, id);
  });

  Future<void> _syncImages(
    String agentId,
    String propertyId,
    ListingInput input,
    Property? existing,
    Map<ListingImageDraft, ImageFormat> formats,
    UploadProgress? onProgress,
  ) async {
    final ordered = input.orderedImages;
    final keptIds = ordered.map((i) => i.imageId).whereType<String>().toSet();
    final removed = (existing?.images ?? const [])
        .where((i) => !keptIds.contains(i.id))
        .toList();

    if (removed.isNotEmpty) {
      await _images.delete().inFilter('id', removed.map((i) => i.id).toList());
      final paths = removed
          .map((i) => i.storagePath)
          .whereType<String>()
          .toList();
      if (paths.isNotEmpty) await _client.storage.from(bucket).remove(paths);
    }

    final stamp = DateTime.now().millisecondsSinceEpoch;
    final total = formats.length;
    var done = 0;
    if (total > 0) onProgress?.call(0, total);
    for (var i = 0; i < ordered.length; i++) {
      final img = ordered[i];
      if (img.isNew) {
        final format = formats[img]!;
        // '<agent id>/<listing id>/…': storage policies only let agents
        // write inside their own folder, for a listing they own, and never
        // overwrite (no upsert, no update policy).
        final path = '$agentId/$propertyId/${stamp}_$i.${format.extension}';
        await _client.storage
            .from(bucket)
            .uploadBinary(
              path,
              img.bytes!,
              fileOptions: FileOptions(
                contentType: format.contentType,
                upsert: false,
              ),
            );
        try {
          await _images.insert({
            'property_id': propertyId,
            'url': _client.storage.from(bucket).getPublicUrl(path),
            'storage_path': path,
            'position': i,
            'is_cover': i == 0,
          });
        } catch (_) {
          // Don't leave an orphaned file behind.
          await _client.storage
              .from(bucket)
              .remove([path])
              .catchError((_) => <FileObject>[]);
          rethrow;
        }
        MemoryImageStore.remove(img.url);
        onProgress?.call(++done, total);
      } else {
        await _images
            .update({'position': i, 'is_cover': i == 0})
            .eq('id', img.imageId!);
      }
    }
  }

  @override
  Future<Property> changeStatus(String agentId, String id, ListingStatus to) =>
      guardSupabase(() async {
        final current = await getListing(agentId, id);
        ListingStatusPolicy.ensure(current.status, to, ListingActor.agent);
        if (to == ListingStatus.pendingReview) {
          ensureSubmittable(ListingInput.fromProperty(current));
        }
        await _properties
            .update({'status': to.dbValue})
            .eq('id', id)
            .eq('agent_id', agentId);
        return getListing(agentId, id);
      });
}
