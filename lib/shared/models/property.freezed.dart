// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'property.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Property {

 String get id; String get agentId; String get title; PropertyCategory get category; TransactionType get transactionType; double get price; String get state; String get city; DateTime get createdAt; String get description; ListingStatus get status; Currency get currency; bool get negotiable; String? get lga; String get address; int? get bedrooms; int? get bathrooms; int? get toilets; int? get parkingSpaces; double? get sizeSqm; double? get landSizeSqm; List<String> get amenities;@JsonKey(readValue: _readImages) List<PropertyImage> get images;@JsonKey(readValue: _readAgentVerified, includeToJson: false) bool get agentVerified; bool get isFeatured;/// End of a paid Featured window (null: featured by an admin, no end).
 DateTime? get featuredUntil;/// End of a paid Promoted window: ranked first in Explore until then.
 DateTime? get promotedUntil; DateTime? get updatedAt; DateTime? get publishedAt; String? get rejectionReason;/// People who have opened the listing (one per person or device a
/// day). Filled in only for the agent's own listings.
@JsonKey(readValue: _readViewCount, includeToJson: false) int get viewCount;
/// Create a copy of Property
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PropertyCopyWith<Property> get copyWith => _$PropertyCopyWithImpl<Property>(this as Property, _$identity);

  /// Serializes this Property to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Property;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Property&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.agentId, _this.agentId) || other.agentId == _this.agentId)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.category, _this.category) || other.category == _this.category)&&(identical(other.transactionType, _this.transactionType) || other.transactionType == _this.transactionType)&&(identical(other.price, _this.price) || other.price == _this.price)&&(identical(other.state, _this.state) || other.state == _this.state)&&(identical(other.city, _this.city) || other.city == _this.city)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.currency, _this.currency) || other.currency == _this.currency)&&(identical(other.negotiable, _this.negotiable) || other.negotiable == _this.negotiable)&&(identical(other.lga, _this.lga) || other.lga == _this.lga)&&(identical(other.address, _this.address) || other.address == _this.address)&&(identical(other.bedrooms, _this.bedrooms) || other.bedrooms == _this.bedrooms)&&(identical(other.bathrooms, _this.bathrooms) || other.bathrooms == _this.bathrooms)&&(identical(other.toilets, _this.toilets) || other.toilets == _this.toilets)&&(identical(other.parkingSpaces, _this.parkingSpaces) || other.parkingSpaces == _this.parkingSpaces)&&(identical(other.sizeSqm, _this.sizeSqm) || other.sizeSqm == _this.sizeSqm)&&(identical(other.landSizeSqm, _this.landSizeSqm) || other.landSizeSqm == _this.landSizeSqm)&&const DeepCollectionEquality().equals(other.amenities, _this.amenities)&&const DeepCollectionEquality().equals(other.images, _this.images)&&(identical(other.agentVerified, _this.agentVerified) || other.agentVerified == _this.agentVerified)&&(identical(other.isFeatured, _this.isFeatured) || other.isFeatured == _this.isFeatured)&&(identical(other.featuredUntil, _this.featuredUntil) || other.featuredUntil == _this.featuredUntil)&&(identical(other.promotedUntil, _this.promotedUntil) || other.promotedUntil == _this.promotedUntil)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt)&&(identical(other.publishedAt, _this.publishedAt) || other.publishedAt == _this.publishedAt)&&(identical(other.rejectionReason, _this.rejectionReason) || other.rejectionReason == _this.rejectionReason)&&(identical(other.viewCount, _this.viewCount) || other.viewCount == _this.viewCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Property;
  return Object.hashAll([runtimeType,_this.id,_this.agentId,_this.title,_this.category,_this.transactionType,_this.price,_this.state,_this.city,_this.createdAt,_this.description,_this.status,_this.currency,_this.negotiable,_this.lga,_this.address,_this.bedrooms,_this.bathrooms,_this.toilets,_this.parkingSpaces,_this.sizeSqm,_this.landSizeSqm,const DeepCollectionEquality().hash(_this.amenities),const DeepCollectionEquality().hash(_this.images),_this.agentVerified,_this.isFeatured,_this.featuredUntil,_this.promotedUntil,_this.updatedAt,_this.publishedAt,_this.rejectionReason,_this.viewCount]);
}

@override
String toString() {
  final _this = this as Property;
  return 'Property(id: ${_this.id}, agentId: ${_this.agentId}, title: ${_this.title}, category: ${_this.category}, transactionType: ${_this.transactionType}, price: ${_this.price}, state: ${_this.state}, city: ${_this.city}, createdAt: ${_this.createdAt}, description: ${_this.description}, status: ${_this.status}, currency: ${_this.currency}, negotiable: ${_this.negotiable}, lga: ${_this.lga}, address: ${_this.address}, bedrooms: ${_this.bedrooms}, bathrooms: ${_this.bathrooms}, toilets: ${_this.toilets}, parkingSpaces: ${_this.parkingSpaces}, sizeSqm: ${_this.sizeSqm}, landSizeSqm: ${_this.landSizeSqm}, amenities: ${_this.amenities}, images: ${_this.images}, agentVerified: ${_this.agentVerified}, isFeatured: ${_this.isFeatured}, featuredUntil: ${_this.featuredUntil}, promotedUntil: ${_this.promotedUntil}, updatedAt: ${_this.updatedAt}, publishedAt: ${_this.publishedAt}, rejectionReason: ${_this.rejectionReason}, viewCount: ${_this.viewCount})';
}


}

/// @nodoc
abstract mixin class $PropertyCopyWith<$Res>  {
  factory $PropertyCopyWith(Property value, $Res Function(Property) _then) = _$PropertyCopyWithImpl;
@useResult
$Res call({
 String id, String agentId, String title, PropertyCategory category, TransactionType transactionType, double price, String state, String city, DateTime createdAt, String description, ListingStatus status, Currency currency, bool negotiable, String? lga, String address, int? bedrooms, int? bathrooms, int? toilets, int? parkingSpaces, double? sizeSqm, double? landSizeSqm, List<String> amenities,@JsonKey(readValue: _readImages) List<PropertyImage> images,@JsonKey(readValue: _readAgentVerified, includeToJson: false) bool agentVerified, bool isFeatured, DateTime? featuredUntil, DateTime? promotedUntil, DateTime? updatedAt, DateTime? publishedAt, String? rejectionReason,@JsonKey(readValue: _readViewCount, includeToJson: false) int viewCount
});




}
/// @nodoc
class _$PropertyCopyWithImpl<$Res>
    implements $PropertyCopyWith<$Res> {
  _$PropertyCopyWithImpl(this._self, this._then);

  final Property _self;
  final $Res Function(Property) _then;

/// Create a copy of Property
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? agentId = null,Object? title = null,Object? category = null,Object? transactionType = null,Object? price = null,Object? state = null,Object? city = null,Object? createdAt = null,Object? description = null,Object? status = null,Object? currency = null,Object? negotiable = null,Object? lga = freezed,Object? address = null,Object? bedrooms = freezed,Object? bathrooms = freezed,Object? toilets = freezed,Object? parkingSpaces = freezed,Object? sizeSqm = freezed,Object? landSizeSqm = freezed,Object? amenities = null,Object? images = null,Object? agentVerified = null,Object? isFeatured = null,Object? featuredUntil = freezed,Object? promotedUntil = freezed,Object? updatedAt = freezed,Object? publishedAt = freezed,Object? rejectionReason = freezed,Object? viewCount = null,}) {
  return _then(Property(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,agentId: null == agentId ? _self.agentId : agentId // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as PropertyCategory,transactionType: null == transactionType ? _self.transactionType : transactionType // ignore: cast_nullable_to_non_nullable
as TransactionType,price: null == price ? _self.price : price // ignore: cast_nullable_to_non_nullable
as double,state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as String,city: null == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ListingStatus,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as Currency,negotiable: null == negotiable ? _self.negotiable : negotiable // ignore: cast_nullable_to_non_nullable
as bool,lga: freezed == lga ? _self.lga : lga // ignore: cast_nullable_to_non_nullable
as String?,address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String,bedrooms: freezed == bedrooms ? _self.bedrooms : bedrooms // ignore: cast_nullable_to_non_nullable
as int?,bathrooms: freezed == bathrooms ? _self.bathrooms : bathrooms // ignore: cast_nullable_to_non_nullable
as int?,toilets: freezed == toilets ? _self.toilets : toilets // ignore: cast_nullable_to_non_nullable
as int?,parkingSpaces: freezed == parkingSpaces ? _self.parkingSpaces : parkingSpaces // ignore: cast_nullable_to_non_nullable
as int?,sizeSqm: freezed == sizeSqm ? _self.sizeSqm : sizeSqm // ignore: cast_nullable_to_non_nullable
as double?,landSizeSqm: freezed == landSizeSqm ? _self.landSizeSqm : landSizeSqm // ignore: cast_nullable_to_non_nullable
as double?,amenities: null == amenities ? _self.amenities : amenities // ignore: cast_nullable_to_non_nullable
as List<String>,images: null == images ? _self.images : images // ignore: cast_nullable_to_non_nullable
as List<PropertyImage>,agentVerified: null == agentVerified ? _self.agentVerified : agentVerified // ignore: cast_nullable_to_non_nullable
as bool,isFeatured: null == isFeatured ? _self.isFeatured : isFeatured // ignore: cast_nullable_to_non_nullable
as bool,featuredUntil: freezed == featuredUntil ? _self.featuredUntil : featuredUntil // ignore: cast_nullable_to_non_nullable
as DateTime?,promotedUntil: freezed == promotedUntil ? _self.promotedUntil : promotedUntil // ignore: cast_nullable_to_non_nullable
as DateTime?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,publishedAt: freezed == publishedAt ? _self.publishedAt : publishedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,rejectionReason: freezed == rejectionReason ? _self.rejectionReason : rejectionReason // ignore: cast_nullable_to_non_nullable
as String?,viewCount: null == viewCount ? _self.viewCount : viewCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [Property].
extension PropertyPatterns on Property {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Property value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Property() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Property value)  $default,){
final _that = this;
switch (_that) {
case _Property():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Property value)?  $default,){
final _that = this;
switch (_that) {
case _Property() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String agentId,  String title,  PropertyCategory category,  TransactionType transactionType,  double price,  String state,  String city,  DateTime createdAt,  String description,  ListingStatus status,  Currency currency,  bool negotiable,  String? lga,  String address,  int? bedrooms,  int? bathrooms,  int? toilets,  int? parkingSpaces,  double? sizeSqm,  double? landSizeSqm,  List<String> amenities, @JsonKey(readValue: _readImages)  List<PropertyImage> images, @JsonKey(readValue: _readAgentVerified, includeToJson: false)  bool agentVerified,  bool isFeatured,  DateTime? featuredUntil,  DateTime? promotedUntil,  DateTime? updatedAt,  DateTime? publishedAt,  String? rejectionReason, @JsonKey(readValue: _readViewCount, includeToJson: false)  int viewCount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Property() when $default != null:
return $default(_that.id,_that.agentId,_that.title,_that.category,_that.transactionType,_that.price,_that.state,_that.city,_that.createdAt,_that.description,_that.status,_that.currency,_that.negotiable,_that.lga,_that.address,_that.bedrooms,_that.bathrooms,_that.toilets,_that.parkingSpaces,_that.sizeSqm,_that.landSizeSqm,_that.amenities,_that.images,_that.agentVerified,_that.isFeatured,_that.featuredUntil,_that.promotedUntil,_that.updatedAt,_that.publishedAt,_that.rejectionReason,_that.viewCount);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String agentId,  String title,  PropertyCategory category,  TransactionType transactionType,  double price,  String state,  String city,  DateTime createdAt,  String description,  ListingStatus status,  Currency currency,  bool negotiable,  String? lga,  String address,  int? bedrooms,  int? bathrooms,  int? toilets,  int? parkingSpaces,  double? sizeSqm,  double? landSizeSqm,  List<String> amenities, @JsonKey(readValue: _readImages)  List<PropertyImage> images, @JsonKey(readValue: _readAgentVerified, includeToJson: false)  bool agentVerified,  bool isFeatured,  DateTime? featuredUntil,  DateTime? promotedUntil,  DateTime? updatedAt,  DateTime? publishedAt,  String? rejectionReason, @JsonKey(readValue: _readViewCount, includeToJson: false)  int viewCount)  $default,) {final _that = this;
switch (_that) {
case _Property():
return $default(_that.id,_that.agentId,_that.title,_that.category,_that.transactionType,_that.price,_that.state,_that.city,_that.createdAt,_that.description,_that.status,_that.currency,_that.negotiable,_that.lga,_that.address,_that.bedrooms,_that.bathrooms,_that.toilets,_that.parkingSpaces,_that.sizeSqm,_that.landSizeSqm,_that.amenities,_that.images,_that.agentVerified,_that.isFeatured,_that.featuredUntil,_that.promotedUntil,_that.updatedAt,_that.publishedAt,_that.rejectionReason,_that.viewCount);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String agentId,  String title,  PropertyCategory category,  TransactionType transactionType,  double price,  String state,  String city,  DateTime createdAt,  String description,  ListingStatus status,  Currency currency,  bool negotiable,  String? lga,  String address,  int? bedrooms,  int? bathrooms,  int? toilets,  int? parkingSpaces,  double? sizeSqm,  double? landSizeSqm,  List<String> amenities, @JsonKey(readValue: _readImages)  List<PropertyImage> images, @JsonKey(readValue: _readAgentVerified, includeToJson: false)  bool agentVerified,  bool isFeatured,  DateTime? featuredUntil,  DateTime? promotedUntil,  DateTime? updatedAt,  DateTime? publishedAt,  String? rejectionReason, @JsonKey(readValue: _readViewCount, includeToJson: false)  int viewCount)?  $default,) {final _that = this;
switch (_that) {
case _Property() when $default != null:
return $default(_that.id,_that.agentId,_that.title,_that.category,_that.transactionType,_that.price,_that.state,_that.city,_that.createdAt,_that.description,_that.status,_that.currency,_that.negotiable,_that.lga,_that.address,_that.bedrooms,_that.bathrooms,_that.toilets,_that.parkingSpaces,_that.sizeSqm,_that.landSizeSqm,_that.amenities,_that.images,_that.agentVerified,_that.isFeatured,_that.featuredUntil,_that.promotedUntil,_that.updatedAt,_that.publishedAt,_that.rejectionReason,_that.viewCount);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
class _Property extends Property {
  const _Property({required this.id, required this.agentId, required this.title, required this.category, required this.transactionType, required this.price, required this.state, required this.city, required this.createdAt, this.description = '', this.status = ListingStatus.draft, this.currency = Currency.ngn, this.negotiable = false, this.lga, this.address = '', this.bedrooms, this.bathrooms, this.toilets, this.parkingSpaces, this.sizeSqm, this.landSizeSqm,  List<String> amenities = const <String>[], @JsonKey(readValue: _readImages)  List<PropertyImage> images = const <PropertyImage>[], @JsonKey(readValue: _readAgentVerified, includeToJson: false) this.agentVerified = false, this.isFeatured = false, this.featuredUntil, this.promotedUntil, this.updatedAt, this.publishedAt, this.rejectionReason, @JsonKey(readValue: _readViewCount, includeToJson: false) this.viewCount = 0}): _amenities = amenities,_images = images,super._();
  factory _Property.fromJson(Map<String, dynamic> json) => _$PropertyFromJson(json);

@override final  String id;
@override final  String agentId;
@override final  String title;
@override final  PropertyCategory category;
@override final  TransactionType transactionType;
@override final  double price;
@override final  String state;
@override final  String city;
@override final  DateTime createdAt;
@override@JsonKey() final  String description;
@override@JsonKey() final  ListingStatus status;
@override@JsonKey() final  Currency currency;
@override@JsonKey() final  bool negotiable;
@override final  String? lga;
@override@JsonKey() final  String address;
@override final  int? bedrooms;
@override final  int? bathrooms;
@override final  int? toilets;
@override final  int? parkingSpaces;
@override final  double? sizeSqm;
@override final  double? landSizeSqm;
 final  List<String> _amenities;
@override@JsonKey() List<String> get amenities {
  if (_amenities is EqualUnmodifiableListView) return _amenities;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_amenities);
}

 final  List<PropertyImage> _images;
@override@JsonKey(readValue: _readImages) List<PropertyImage> get images {
  if (_images is EqualUnmodifiableListView) return _images;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_images);
}

@override@JsonKey(readValue: _readAgentVerified, includeToJson: false) final  bool agentVerified;
@override@JsonKey() final  bool isFeatured;
/// End of a paid Featured window (null: featured by an admin, no end).
@override final  DateTime? featuredUntil;
/// End of a paid Promoted window: ranked first in Explore until then.
@override final  DateTime? promotedUntil;
@override final  DateTime? updatedAt;
@override final  DateTime? publishedAt;
@override final  String? rejectionReason;
/// People who have opened the listing (one per person or device a
/// day). Filled in only for the agent's own listings.
@override@JsonKey(readValue: _readViewCount, includeToJson: false) final  int viewCount;

/// Create a copy of Property
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PropertyCopyWith<_Property> get copyWith => __$PropertyCopyWithImpl<_Property>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PropertyToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Property&&(identical(other.id, id) || other.id == id)&&(identical(other.agentId, agentId) || other.agentId == agentId)&&(identical(other.title, title) || other.title == title)&&(identical(other.category, category) || other.category == category)&&(identical(other.transactionType, transactionType) || other.transactionType == transactionType)&&(identical(other.price, price) || other.price == price)&&(identical(other.state, state) || other.state == state)&&(identical(other.city, city) || other.city == city)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.description, description) || other.description == description)&&(identical(other.status, status) || other.status == status)&&(identical(other.currency, currency) || other.currency == currency)&&(identical(other.negotiable, negotiable) || other.negotiable == negotiable)&&(identical(other.lga, lga) || other.lga == lga)&&(identical(other.address, address) || other.address == address)&&(identical(other.bedrooms, bedrooms) || other.bedrooms == bedrooms)&&(identical(other.bathrooms, bathrooms) || other.bathrooms == bathrooms)&&(identical(other.toilets, toilets) || other.toilets == toilets)&&(identical(other.parkingSpaces, parkingSpaces) || other.parkingSpaces == parkingSpaces)&&(identical(other.sizeSqm, sizeSqm) || other.sizeSqm == sizeSqm)&&(identical(other.landSizeSqm, landSizeSqm) || other.landSizeSqm == landSizeSqm)&&const DeepCollectionEquality().equals(other.amenities, _amenities)&&const DeepCollectionEquality().equals(other.images, _images)&&(identical(other.agentVerified, agentVerified) || other.agentVerified == agentVerified)&&(identical(other.isFeatured, isFeatured) || other.isFeatured == isFeatured)&&(identical(other.featuredUntil, featuredUntil) || other.featuredUntil == featuredUntil)&&(identical(other.promotedUntil, promotedUntil) || other.promotedUntil == promotedUntil)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.publishedAt, publishedAt) || other.publishedAt == publishedAt)&&(identical(other.rejectionReason, rejectionReason) || other.rejectionReason == rejectionReason)&&(identical(other.viewCount, viewCount) || other.viewCount == viewCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hashAll([runtimeType,id,agentId,title,category,transactionType,price,state,city,createdAt,description,status,currency,negotiable,lga,address,bedrooms,bathrooms,toilets,parkingSpaces,sizeSqm,landSizeSqm,const DeepCollectionEquality().hash(_amenities),const DeepCollectionEquality().hash(_images),agentVerified,isFeatured,featuredUntil,promotedUntil,updatedAt,publishedAt,rejectionReason,viewCount]);
}

@override
String toString() {
    return 'Property(id: $id, agentId: $agentId, title: $title, category: $category, transactionType: $transactionType, price: $price, state: $state, city: $city, createdAt: $createdAt, description: $description, status: $status, currency: $currency, negotiable: $negotiable, lga: $lga, address: $address, bedrooms: $bedrooms, bathrooms: $bathrooms, toilets: $toilets, parkingSpaces: $parkingSpaces, sizeSqm: $sizeSqm, landSizeSqm: $landSizeSqm, amenities: $amenities, images: $images, agentVerified: $agentVerified, isFeatured: $isFeatured, featuredUntil: $featuredUntil, promotedUntil: $promotedUntil, updatedAt: $updatedAt, publishedAt: $publishedAt, rejectionReason: $rejectionReason, viewCount: $viewCount)';
}


}

/// @nodoc
abstract mixin class _$PropertyCopyWith<$Res> implements $PropertyCopyWith<$Res> {
  factory _$PropertyCopyWith(_Property value, $Res Function(_Property) _then) = __$PropertyCopyWithImpl;
@override @useResult
$Res call({
 String id, String agentId, String title, PropertyCategory category, TransactionType transactionType, double price, String state, String city, DateTime createdAt, String description, ListingStatus status, Currency currency, bool negotiable, String? lga, String address, int? bedrooms, int? bathrooms, int? toilets, int? parkingSpaces, double? sizeSqm, double? landSizeSqm, List<String> amenities,@JsonKey(readValue: _readImages) List<PropertyImage> images,@JsonKey(readValue: _readAgentVerified, includeToJson: false) bool agentVerified, bool isFeatured, DateTime? featuredUntil, DateTime? promotedUntil, DateTime? updatedAt, DateTime? publishedAt, String? rejectionReason,@JsonKey(readValue: _readViewCount, includeToJson: false) int viewCount
});




}
/// @nodoc
class __$PropertyCopyWithImpl<$Res>
    implements _$PropertyCopyWith<$Res> {
  __$PropertyCopyWithImpl(this._self, this._then);

  final _Property _self;
  final $Res Function(_Property) _then;

/// Create a copy of Property
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? agentId = null,Object? title = null,Object? category = null,Object? transactionType = null,Object? price = null,Object? state = null,Object? city = null,Object? createdAt = null,Object? description = null,Object? status = null,Object? currency = null,Object? negotiable = null,Object? lga = freezed,Object? address = null,Object? bedrooms = freezed,Object? bathrooms = freezed,Object? toilets = freezed,Object? parkingSpaces = freezed,Object? sizeSqm = freezed,Object? landSizeSqm = freezed,Object? amenities = null,Object? images = null,Object? agentVerified = null,Object? isFeatured = null,Object? featuredUntil = freezed,Object? promotedUntil = freezed,Object? updatedAt = freezed,Object? publishedAt = freezed,Object? rejectionReason = freezed,Object? viewCount = null,}) {
  return _then(_Property(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,agentId: null == agentId ? _self.agentId : agentId // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as PropertyCategory,transactionType: null == transactionType ? _self.transactionType : transactionType // ignore: cast_nullable_to_non_nullable
as TransactionType,price: null == price ? _self.price : price // ignore: cast_nullable_to_non_nullable
as double,state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as String,city: null == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ListingStatus,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as Currency,negotiable: null == negotiable ? _self.negotiable : negotiable // ignore: cast_nullable_to_non_nullable
as bool,lga: freezed == lga ? _self.lga : lga // ignore: cast_nullable_to_non_nullable
as String?,address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String,bedrooms: freezed == bedrooms ? _self.bedrooms : bedrooms // ignore: cast_nullable_to_non_nullable
as int?,bathrooms: freezed == bathrooms ? _self.bathrooms : bathrooms // ignore: cast_nullable_to_non_nullable
as int?,toilets: freezed == toilets ? _self.toilets : toilets // ignore: cast_nullable_to_non_nullable
as int?,parkingSpaces: freezed == parkingSpaces ? _self.parkingSpaces : parkingSpaces // ignore: cast_nullable_to_non_nullable
as int?,sizeSqm: freezed == sizeSqm ? _self.sizeSqm : sizeSqm // ignore: cast_nullable_to_non_nullable
as double?,landSizeSqm: freezed == landSizeSqm ? _self.landSizeSqm : landSizeSqm // ignore: cast_nullable_to_non_nullable
as double?,amenities: null == amenities ? _self._amenities : amenities // ignore: cast_nullable_to_non_nullable
as List<String>,images: null == images ? _self._images : images // ignore: cast_nullable_to_non_nullable
as List<PropertyImage>,agentVerified: null == agentVerified ? _self.agentVerified : agentVerified // ignore: cast_nullable_to_non_nullable
as bool,isFeatured: null == isFeatured ? _self.isFeatured : isFeatured // ignore: cast_nullable_to_non_nullable
as bool,featuredUntil: freezed == featuredUntil ? _self.featuredUntil : featuredUntil // ignore: cast_nullable_to_non_nullable
as DateTime?,promotedUntil: freezed == promotedUntil ? _self.promotedUntil : promotedUntil // ignore: cast_nullable_to_non_nullable
as DateTime?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,publishedAt: freezed == publishedAt ? _self.publishedAt : publishedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,rejectionReason: freezed == rejectionReason ? _self.rejectionReason : rejectionReason // ignore: cast_nullable_to_non_nullable
as String?,viewCount: null == viewCount ? _self.viewCount : viewCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
