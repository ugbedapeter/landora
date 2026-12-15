import '../../../../core/errors/failure.dart';
import '../../../../core/services/image_validator.dart';
import '../../../../core/services/memory_image_store.dart';
import '../../../../shared/data/demo/demo_store.dart';
import '../../../../shared/enums/listing_status.dart';
import '../../../../shared/models/content_report.dart';
import '../../../../shared/models/property.dart';
import '../../../../shared/models/property_image.dart';
import '../../domain/entities/listing_input.dart';
import '../../domain/listing_status_policy.dart';
import '../../domain/repositories/agent_listing_repository.dart';
import 'listing_save_rules.dart';

class DemoAgentListingRepository implements AgentListingRepository {
  DemoAgentListingRepository(this._store);

  final DemoStore _store;

  /// Mirrors guard_high_risk_listing(): a listing taken down after repeated
  /// reports can only be archived until an admin clears it.
  void _guardHighRisk(Property p, ListingStatus to) {
    if (_store.isHighRisk(p.id) &&
        to != p.status &&
        to != ListingStatus.archived) {
      throw const ValidationFailure(ReportRules.highRiskListingError);
    }
  }

  /// The agent's view of a listing: with its view count (`listing_stats`).
  Property _forAgent(Property p) =>
      _store.withAgentFlag(p).copyWith(viewCount: _store.views[p.id] ?? 0);

  Property _own(String agentId, String id) {
    final p = _store.properties[id];
    if (p == null || p.agentId != agentId) throw const NotFoundFailure();
    return _forAgent(p);
  }

  @override
  Future<List<Property>> myListings(String agentId) async {
    await _store.delay();
    return _store.properties.values
        .where((p) => p.agentId == agentId)
        .map(_forAgent)
        .toList()
      ..sort(
        (a, b) =>
            (b.updatedAt ?? b.createdAt).compareTo(a.updatedAt ?? a.createdAt),
      );
  }

  @override
  Future<Property> getListing(String agentId, String id) async {
    await _store.delay();
    return _own(agentId, id);
  }

  @override
  Future<Property> save(
    String agentId,
    ListingInput input, {
    bool submit = false,
    UploadProgress? onProgress,
  }) async {
    await _store.delay();
    if (_store.isSuspended(agentId)) {
      throw const AuthFailure('Your account is suspended.');
    }
    final existing = input.id == null ? null : _own(agentId, input.id!);
    final uploads = input.images.where((i) => i.isNew).toList();
    for (final img in uploads) {
      final error = ImageValidator.validate(
        img.fileName ?? 'photo',
        img.bytes!,
      );
      if (error != null) throw ValidationFailure(error);
    }
    final status = statusAfterSave(
      input,
      current: existing?.status,
      submit: submit,
    );
    if (existing != null) _guardHighRisk(existing, status);
    final id = existing?.id ?? _store.newId('lst');
    final now = DateTime.now();
    final n = input.normalised();
    final ordered = n.orderedImages;
    // Demo photos stay in memory; report them as uploaded one by one.
    for (var i = 0; i < uploads.length; i++) {
      onProgress?.call(i + 1, uploads.length);
    }

    // Images no longer in the listing are deleted, like storage cleanup.
    final keptUrls = ordered.map((i) => i.url).toSet();
    for (final old in existing?.images ?? const <PropertyImage>[]) {
      if (!keptUrls.contains(old.url) &&
          MemoryImageStore.isMemoryUrl(old.url)) {
        MemoryImageStore.remove(old.url);
      }
    }

    final saved = Property(
      id: id,
      agentId: agentId,
      title: n.title.trim(),
      description: n.description.trim(),
      category: n.category!,
      transactionType: n.transactionType!,
      price: n.price ?? 0,
      currency: n.currency,
      negotiable: n.negotiable,
      state: n.state ?? '',
      city: n.city ?? '',
      lga: n.lga,
      address: n.address.trim(),
      bedrooms: n.bedrooms,
      bathrooms: n.bathrooms,
      toilets: n.toilets,
      parkingSpaces: n.parkingSpaces,
      sizeSqm: n.sizeSqm,
      landSizeSqm: n.landSizeSqm,
      amenities: n.amenities.toList(),
      images: [
        for (var i = 0; i < ordered.length; i++)
          PropertyImage(
            id: ordered[i].imageId ?? _store.newId('img'),
            url: ordered[i].url,
            position: i,
            isCover: i == 0,
          ),
      ],
      status: status,
      isFeatured: existing?.isFeatured ?? false,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
      publishedAt: status == ListingStatus.published
          ? existing?.publishedAt
          : null,
    );
    _store.properties[id] = saved;
    return _store.withAgentFlag(saved);
  }

  @override
  Future<Property> changeStatus(
    String agentId,
    String id,
    ListingStatus to,
  ) async {
    await _store.delay();
    final p = _own(agentId, id);
    _guardHighRisk(p, to);
    ListingStatusPolicy.ensure(p.status, to, ListingActor.agent);
    if (to == ListingStatus.pendingReview) {
      ensureSubmittable(ListingInput.fromProperty(p));
    }
    final updated = p.copyWith(
      status: to,
      updatedAt: DateTime.now(),
      rejectionReason: to == ListingStatus.pendingReview
          ? null
          : p.rejectionReason,
    );
    _store.properties[id] = updated;
    return updated;
  }
}
