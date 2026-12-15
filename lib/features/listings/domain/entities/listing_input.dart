import 'dart:typed_data';

import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/services/memory_image_store.dart';
import '../../../../shared/enums/currency.dart';
import '../../../../shared/enums/listing_status.dart';
import '../../../../shared/enums/property_category.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../shared/models/property.dart';
import '../../../../shared/models/property_image.dart';
import '../../../properties/domain/entities/amenity.dart';

part 'listing_input.freezed.dart';

/// A photo in the listing editor: either already stored ([imageId] set) or
/// newly picked ([bytes] set, previewed via a `memory://` URL).
@immutable
class ListingImageDraft {
  const ListingImageDraft._({
    required this.key,
    required this.url,
    this.imageId,
    this.storagePath,
    this.bytes,
    this.fileName,
  });

  factory ListingImageDraft.existing(PropertyImage image) =>
      ListingImageDraft._(
        key: 'img-${image.id}',
        url: image.url,
        imageId: image.id,
        storagePath: image.storagePath,
      );

  factory ListingImageDraft.picked(Uint8List bytes, String fileName) {
    final url = MemoryImageStore.put(bytes);
    return ListingImageDraft._(
      key: url,
      url: url,
      bytes: bytes,
      fileName: fileName,
    );
  }

  /// Stable identity within the editor.
  final String key;

  /// Displayable URL (remote, or `memory://` for unsaved picks).
  final String url;
  final String? imageId;
  final String? storagePath;
  final Uint8List? bytes;
  final String? fileName;

  bool get isNew => bytes != null;

  @override
  bool operator ==(Object other) =>
      other is ListingImageDraft && other.key == key;

  @override
  int get hashCode => key.hashCode;
}

/// Everything an agent enters in the add/edit listing form. Numeric fields
/// are parsed values; text-field strings live in the form widgets.
@freezed
abstract class ListingInput with _$ListingInput {
  const ListingInput._();

  const factory ListingInput({
    String? id,
    @Default('') String title,
    @Default('') String description,
    PropertyCategory? category,
    TransactionType? transactionType,
    double? price,
    @Default(Currency.ngn) Currency currency,
    @Default(false) bool negotiable,
    String? state,
    String? city,
    String? lga,
    @Default('') String address,
    int? bedrooms,
    int? bathrooms,
    int? toilets,
    int? parkingSpaces,
    double? sizeSqm,
    double? landSizeSqm,
    @Default(<String>{}) Set<String> amenities,
    @Default(<ListingImageDraft>[]) List<ListingImageDraft> images,
    String? coverKey,
    @Default(ListingStatus.draft) ListingStatus status,
    String? rejectionReason,
  }) = _ListingInput;

  factory ListingInput.fromProperty(Property p) {
    final images = [
      for (final i in p.orderedImages) ListingImageDraft.existing(i),
    ];
    final cover = p.orderedImages.where((i) => i.isCover).firstOrNull;
    return ListingInput(
      id: p.id,
      title: p.title,
      description: p.description,
      category: p.category,
      transactionType: p.transactionType,
      price: p.price > 0 ? p.price : null,
      currency: p.currency,
      negotiable: p.negotiable,
      state: p.state.isEmpty ? null : p.state,
      city: p.city.isEmpty ? null : p.city,
      lga: p.lga,
      address: p.address,
      bedrooms: p.bedrooms,
      bathrooms: p.bathrooms,
      toilets: p.toilets,
      parkingSpaces: p.parkingSpaces,
      sizeSqm: p.sizeSqm,
      landSizeSqm: p.landSizeSqm,
      amenities: p.amenities.toSet(),
      images: images,
      coverKey: cover == null ? images.firstOrNull?.key : 'img-${cover.id}',
      status: p.status,
      rejectionReason: p.rejectionReason,
    );
  }

  bool get isNew => id == null;

  ListingImageDraft? get coverImage =>
      images.where((i) => i.key == coverKey).firstOrNull ?? images.firstOrNull;

  /// Images with the cover first, in the order they will be saved.
  List<ListingImageDraft> get orderedImages {
    final cover = coverImage;
    if (cover == null) return images;
    return [cover, ...images.where((i) => i != cover)];
  }

  /// Drops values that don't apply to the chosen category (e.g. bedrooms
  /// on land), so switching category never leaves hidden data behind.
  ListingInput normalised() {
    final c = category;
    if (c == null) return this;
    return copyWith(
      bedrooms: c.hasBedrooms ? bedrooms : null,
      bathrooms: c.hasBathrooms ? bathrooms : null,
      toilets: c.hasToilets ? toilets : null,
      parkingSpaces: c.hasParking ? parkingSpaces : null,
      sizeSqm: c.hasFloorArea ? sizeSqm : null,
      landSizeSqm: c.hasLandSize ? landSizeSqm : null,
      amenities: amenities
          .where((id) => Amenities.byId(id)?.appliesTo(c) ?? false)
          .toSet(),
    );
  }

  /// Database columns for `properties` (excluding id, agent, status and
  /// images, which repositories manage).
  Map<String, Object?> toColumns() {
    final n = normalised();
    return {
      'title': n.title.trim(),
      'description': n.description.trim(),
      'category': n.category?.name,
      'transaction_type': n.transactionType?.name,
      'price': n.price ?? 0,
      'currency': n.currency.code,
      'negotiable': n.negotiable,
      'state': n.state ?? '',
      'city': n.city ?? '',
      'lga': n.lga,
      'address': n.address.trim(),
      'bedrooms': n.bedrooms,
      'bathrooms': n.bathrooms,
      'toilets': n.toilets,
      'parking_spaces': n.parkingSpaces,
      'size_sqm': n.sizeSqm,
      'land_size_sqm': n.landSizeSqm,
      'amenities': n.amenities.toList(),
    };
  }

  /// Renders the input as a [Property] for the preview step.
  Property toPreview({required String agentId, bool agentVerified = false}) {
    final n = normalised();
    final ordered = n.orderedImages;
    return Property(
      id: id ?? 'preview',
      agentId: agentId,
      title: n.title.trim(),
      description: n.description.trim(),
      category: n.category ?? PropertyCategory.other,
      transactionType: n.transactionType ?? TransactionType.sale,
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
            id: ordered[i].key,
            url: ordered[i].url,
            position: i,
            isCover: i == 0,
          ),
      ],
      status: status,
      agentVerified: agentVerified,
      createdAt: DateTime.now(),
    );
  }
}
