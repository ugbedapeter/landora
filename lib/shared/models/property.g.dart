// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'property.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Property _$PropertyFromJson(Map<String, dynamic> json) => _Property(
  id: json['id'] as String,
  agentId: json['agent_id'] as String,
  title: json['title'] as String,
  category: $enumDecode(_$PropertyCategoryEnumMap, json['category']),
  transactionType: $enumDecode(
    _$TransactionTypeEnumMap,
    json['transaction_type'],
  ),
  price: (json['price'] as num).toDouble(),
  state: json['state'] as String,
  city: json['city'] as String,
  createdAt: DateTime.parse(json['created_at'] as String),
  description: json['description'] as String? ?? '',
  status:
      $enumDecodeNullable(_$ListingStatusEnumMap, json['status']) ??
      ListingStatus.draft,
  currency:
      $enumDecodeNullable(_$CurrencyEnumMap, json['currency']) ?? Currency.ngn,
  negotiable: json['negotiable'] as bool? ?? false,
  lga: json['lga'] as String?,
  address: json['address'] as String? ?? '',
  bedrooms: (json['bedrooms'] as num?)?.toInt(),
  bathrooms: (json['bathrooms'] as num?)?.toInt(),
  toilets: (json['toilets'] as num?)?.toInt(),
  parkingSpaces: (json['parking_spaces'] as num?)?.toInt(),
  sizeSqm: (json['size_sqm'] as num?)?.toDouble(),
  landSizeSqm: (json['land_size_sqm'] as num?)?.toDouble(),
  amenities:
      (json['amenities'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const <String>[],
  images:
      (_readImages(json, 'images') as List<dynamic>?)
          ?.map((e) => PropertyImage.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <PropertyImage>[],
  agentVerified: _readAgentVerified(json, 'agent_verified') as bool? ?? false,
  isFeatured: json['is_featured'] as bool? ?? false,
  featuredUntil: json['featured_until'] == null
      ? null
      : DateTime.parse(json['featured_until'] as String),
  promotedUntil: json['promoted_until'] == null
      ? null
      : DateTime.parse(json['promoted_until'] as String),
  updatedAt: json['updated_at'] == null
      ? null
      : DateTime.parse(json['updated_at'] as String),
  publishedAt: json['published_at'] == null
      ? null
      : DateTime.parse(json['published_at'] as String),
  rejectionReason: json['rejection_reason'] as String?,
  viewCount: (_readViewCount(json, 'view_count') as num?)?.toInt() ?? 0,
);

Map<String, dynamic> _$PropertyToJson(_Property instance) => <String, dynamic>{
  'id': instance.id,
  'agent_id': instance.agentId,
  'title': instance.title,
  'category': _$PropertyCategoryEnumMap[instance.category]!,
  'transaction_type': _$TransactionTypeEnumMap[instance.transactionType]!,
  'price': instance.price,
  'state': instance.state,
  'city': instance.city,
  'created_at': instance.createdAt.toIso8601String(),
  'description': instance.description,
  'status': _$ListingStatusEnumMap[instance.status]!,
  'currency': _$CurrencyEnumMap[instance.currency]!,
  'negotiable': instance.negotiable,
  'lga': instance.lga,
  'address': instance.address,
  'bedrooms': instance.bedrooms,
  'bathrooms': instance.bathrooms,
  'toilets': instance.toilets,
  'parking_spaces': instance.parkingSpaces,
  'size_sqm': instance.sizeSqm,
  'land_size_sqm': instance.landSizeSqm,
  'amenities': instance.amenities,
  'images': instance.images.map((e) => e.toJson()).toList(),
  'is_featured': instance.isFeatured,
  'featured_until': instance.featuredUntil?.toIso8601String(),
  'promoted_until': instance.promotedUntil?.toIso8601String(),
  'updated_at': instance.updatedAt?.toIso8601String(),
  'published_at': instance.publishedAt?.toIso8601String(),
  'rejection_reason': instance.rejectionReason,
};

const _$PropertyCategoryEnumMap = {
  PropertyCategory.house: 'house',
  PropertyCategory.apartment: 'apartment',
  PropertyCategory.land: 'land',
  PropertyCategory.commercial: 'commercial',
  PropertyCategory.office: 'office',
  PropertyCategory.shortlet: 'shortlet',
  PropertyCategory.warehouse: 'warehouse',
  PropertyCategory.other: 'other',
};

const _$TransactionTypeEnumMap = {
  TransactionType.sale: 'sale',
  TransactionType.rent: 'rent',
  TransactionType.shortlet: 'shortlet',
  TransactionType.lease: 'lease',
};

const _$ListingStatusEnumMap = {
  ListingStatus.draft: 'draft',
  ListingStatus.pendingReview: 'pending_review',
  ListingStatus.published: 'published',
  ListingStatus.sold: 'sold',
  ListingStatus.rented: 'rented',
  ListingStatus.rejected: 'rejected',
  ListingStatus.archived: 'archived',
};

const _$CurrencyEnumMap = {Currency.ngn: 'NGN', Currency.usd: 'USD'};
