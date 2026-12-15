// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'listing_input.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ListingInput {

 String? get id; String get title; String get description; PropertyCategory? get category; TransactionType? get transactionType; double? get price; Currency get currency; bool get negotiable; String? get state; String? get city; String? get lga; String get address; int? get bedrooms; int? get bathrooms; int? get toilets; int? get parkingSpaces; double? get sizeSqm; double? get landSizeSqm; Set<String> get amenities; List<ListingImageDraft> get images; String? get coverKey; ListingStatus get status; String? get rejectionReason;
/// Create a copy of ListingInput
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ListingInputCopyWith<ListingInput> get copyWith => _$ListingInputCopyWithImpl<ListingInput>(this as ListingInput, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ListingInput;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ListingInput&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.category, _this.category) || other.category == _this.category)&&(identical(other.transactionType, _this.transactionType) || other.transactionType == _this.transactionType)&&(identical(other.price, _this.price) || other.price == _this.price)&&(identical(other.currency, _this.currency) || other.currency == _this.currency)&&(identical(other.negotiable, _this.negotiable) || other.negotiable == _this.negotiable)&&(identical(other.state, _this.state) || other.state == _this.state)&&(identical(other.city, _this.city) || other.city == _this.city)&&(identical(other.lga, _this.lga) || other.lga == _this.lga)&&(identical(other.address, _this.address) || other.address == _this.address)&&(identical(other.bedrooms, _this.bedrooms) || other.bedrooms == _this.bedrooms)&&(identical(other.bathrooms, _this.bathrooms) || other.bathrooms == _this.bathrooms)&&(identical(other.toilets, _this.toilets) || other.toilets == _this.toilets)&&(identical(other.parkingSpaces, _this.parkingSpaces) || other.parkingSpaces == _this.parkingSpaces)&&(identical(other.sizeSqm, _this.sizeSqm) || other.sizeSqm == _this.sizeSqm)&&(identical(other.landSizeSqm, _this.landSizeSqm) || other.landSizeSqm == _this.landSizeSqm)&&const DeepCollectionEquality().equals(other.amenities, _this.amenities)&&const DeepCollectionEquality().equals(other.images, _this.images)&&(identical(other.coverKey, _this.coverKey) || other.coverKey == _this.coverKey)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.rejectionReason, _this.rejectionReason) || other.rejectionReason == _this.rejectionReason));
}


@override
int get hashCode {
  final _this = this as ListingInput;
  return Object.hashAll([runtimeType,_this.id,_this.title,_this.description,_this.category,_this.transactionType,_this.price,_this.currency,_this.negotiable,_this.state,_this.city,_this.lga,_this.address,_this.bedrooms,_this.bathrooms,_this.toilets,_this.parkingSpaces,_this.sizeSqm,_this.landSizeSqm,const DeepCollectionEquality().hash(_this.amenities),const DeepCollectionEquality().hash(_this.images),_this.coverKey,_this.status,_this.rejectionReason]);
}

@override
String toString() {
  final _this = this as ListingInput;
  return 'ListingInput(id: ${_this.id}, title: ${_this.title}, description: ${_this.description}, category: ${_this.category}, transactionType: ${_this.transactionType}, price: ${_this.price}, currency: ${_this.currency}, negotiable: ${_this.negotiable}, state: ${_this.state}, city: ${_this.city}, lga: ${_this.lga}, address: ${_this.address}, bedrooms: ${_this.bedrooms}, bathrooms: ${_this.bathrooms}, toilets: ${_this.toilets}, parkingSpaces: ${_this.parkingSpaces}, sizeSqm: ${_this.sizeSqm}, landSizeSqm: ${_this.landSizeSqm}, amenities: ${_this.amenities}, images: ${_this.images}, coverKey: ${_this.coverKey}, status: ${_this.status}, rejectionReason: ${_this.rejectionReason})';
}


}

/// @nodoc
abstract mixin class $ListingInputCopyWith<$Res>  {
  factory $ListingInputCopyWith(ListingInput value, $Res Function(ListingInput) _then) = _$ListingInputCopyWithImpl;
@useResult
$Res call({
 String? id, String title, String description, PropertyCategory? category, TransactionType? transactionType, double? price, Currency currency, bool negotiable, String? state, String? city, String? lga, String address, int? bedrooms, int? bathrooms, int? toilets, int? parkingSpaces, double? sizeSqm, double? landSizeSqm, Set<String> amenities, List<ListingImageDraft> images, String? coverKey, ListingStatus status, String? rejectionReason
});




}
/// @nodoc
class _$ListingInputCopyWithImpl<$Res>
    implements $ListingInputCopyWith<$Res> {
  _$ListingInputCopyWithImpl(this._self, this._then);

  final ListingInput _self;
  final $Res Function(ListingInput) _then;

/// Create a copy of ListingInput
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? title = null,Object? description = null,Object? category = freezed,Object? transactionType = freezed,Object? price = freezed,Object? currency = null,Object? negotiable = null,Object? state = freezed,Object? city = freezed,Object? lga = freezed,Object? address = null,Object? bedrooms = freezed,Object? bathrooms = freezed,Object? toilets = freezed,Object? parkingSpaces = freezed,Object? sizeSqm = freezed,Object? landSizeSqm = freezed,Object? amenities = null,Object? images = null,Object? coverKey = freezed,Object? status = null,Object? rejectionReason = freezed,}) {
  return _then(ListingInput(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,category: freezed == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as PropertyCategory?,transactionType: freezed == transactionType ? _self.transactionType : transactionType // ignore: cast_nullable_to_non_nullable
as TransactionType?,price: freezed == price ? _self.price : price // ignore: cast_nullable_to_non_nullable
as double?,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as Currency,negotiable: null == negotiable ? _self.negotiable : negotiable // ignore: cast_nullable_to_non_nullable
as bool,state: freezed == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as String?,city: freezed == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String?,lga: freezed == lga ? _self.lga : lga // ignore: cast_nullable_to_non_nullable
as String?,address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String,bedrooms: freezed == bedrooms ? _self.bedrooms : bedrooms // ignore: cast_nullable_to_non_nullable
as int?,bathrooms: freezed == bathrooms ? _self.bathrooms : bathrooms // ignore: cast_nullable_to_non_nullable
as int?,toilets: freezed == toilets ? _self.toilets : toilets // ignore: cast_nullable_to_non_nullable
as int?,parkingSpaces: freezed == parkingSpaces ? _self.parkingSpaces : parkingSpaces // ignore: cast_nullable_to_non_nullable
as int?,sizeSqm: freezed == sizeSqm ? _self.sizeSqm : sizeSqm // ignore: cast_nullable_to_non_nullable
as double?,landSizeSqm: freezed == landSizeSqm ? _self.landSizeSqm : landSizeSqm // ignore: cast_nullable_to_non_nullable
as double?,amenities: null == amenities ? _self.amenities : amenities // ignore: cast_nullable_to_non_nullable
as Set<String>,images: null == images ? _self.images : images // ignore: cast_nullable_to_non_nullable
as List<ListingImageDraft>,coverKey: freezed == coverKey ? _self.coverKey : coverKey // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ListingStatus,rejectionReason: freezed == rejectionReason ? _self.rejectionReason : rejectionReason // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [ListingInput].
extension ListingInputPatterns on ListingInput {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ListingInput value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ListingInput() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ListingInput value)  $default,){
final _that = this;
switch (_that) {
case _ListingInput():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ListingInput value)?  $default,){
final _that = this;
switch (_that) {
case _ListingInput() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? id,  String title,  String description,  PropertyCategory? category,  TransactionType? transactionType,  double? price,  Currency currency,  bool negotiable,  String? state,  String? city,  String? lga,  String address,  int? bedrooms,  int? bathrooms,  int? toilets,  int? parkingSpaces,  double? sizeSqm,  double? landSizeSqm,  Set<String> amenities,  List<ListingImageDraft> images,  String? coverKey,  ListingStatus status,  String? rejectionReason)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ListingInput() when $default != null:
return $default(_that.id,_that.title,_that.description,_that.category,_that.transactionType,_that.price,_that.currency,_that.negotiable,_that.state,_that.city,_that.lga,_that.address,_that.bedrooms,_that.bathrooms,_that.toilets,_that.parkingSpaces,_that.sizeSqm,_that.landSizeSqm,_that.amenities,_that.images,_that.coverKey,_that.status,_that.rejectionReason);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? id,  String title,  String description,  PropertyCategory? category,  TransactionType? transactionType,  double? price,  Currency currency,  bool negotiable,  String? state,  String? city,  String? lga,  String address,  int? bedrooms,  int? bathrooms,  int? toilets,  int? parkingSpaces,  double? sizeSqm,  double? landSizeSqm,  Set<String> amenities,  List<ListingImageDraft> images,  String? coverKey,  ListingStatus status,  String? rejectionReason)  $default,) {final _that = this;
switch (_that) {
case _ListingInput():
return $default(_that.id,_that.title,_that.description,_that.category,_that.transactionType,_that.price,_that.currency,_that.negotiable,_that.state,_that.city,_that.lga,_that.address,_that.bedrooms,_that.bathrooms,_that.toilets,_that.parkingSpaces,_that.sizeSqm,_that.landSizeSqm,_that.amenities,_that.images,_that.coverKey,_that.status,_that.rejectionReason);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? id,  String title,  String description,  PropertyCategory? category,  TransactionType? transactionType,  double? price,  Currency currency,  bool negotiable,  String? state,  String? city,  String? lga,  String address,  int? bedrooms,  int? bathrooms,  int? toilets,  int? parkingSpaces,  double? sizeSqm,  double? landSizeSqm,  Set<String> amenities,  List<ListingImageDraft> images,  String? coverKey,  ListingStatus status,  String? rejectionReason)?  $default,) {final _that = this;
switch (_that) {
case _ListingInput() when $default != null:
return $default(_that.id,_that.title,_that.description,_that.category,_that.transactionType,_that.price,_that.currency,_that.negotiable,_that.state,_that.city,_that.lga,_that.address,_that.bedrooms,_that.bathrooms,_that.toilets,_that.parkingSpaces,_that.sizeSqm,_that.landSizeSqm,_that.amenities,_that.images,_that.coverKey,_that.status,_that.rejectionReason);case _:
  return null;

}
}

}

/// @nodoc


class _ListingInput extends ListingInput {
  const _ListingInput({this.id, this.title = '', this.description = '', this.category, this.transactionType, this.price, this.currency = Currency.ngn, this.negotiable = false, this.state, this.city, this.lga, this.address = '', this.bedrooms, this.bathrooms, this.toilets, this.parkingSpaces, this.sizeSqm, this.landSizeSqm,  Set<String> amenities = const <String>{},  List<ListingImageDraft> images = const <ListingImageDraft>[], this.coverKey, this.status = ListingStatus.draft, this.rejectionReason}): _amenities = amenities,_images = images,super._();
  

@override final  String? id;
@override@JsonKey() final  String title;
@override@JsonKey() final  String description;
@override final  PropertyCategory? category;
@override final  TransactionType? transactionType;
@override final  double? price;
@override@JsonKey() final  Currency currency;
@override@JsonKey() final  bool negotiable;
@override final  String? state;
@override final  String? city;
@override final  String? lga;
@override@JsonKey() final  String address;
@override final  int? bedrooms;
@override final  int? bathrooms;
@override final  int? toilets;
@override final  int? parkingSpaces;
@override final  double? sizeSqm;
@override final  double? landSizeSqm;
 final  Set<String> _amenities;
@override@JsonKey() Set<String> get amenities {
  if (_amenities is EqualUnmodifiableSetView) return _amenities;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_amenities);
}

 final  List<ListingImageDraft> _images;
@override@JsonKey() List<ListingImageDraft> get images {
  if (_images is EqualUnmodifiableListView) return _images;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_images);
}

@override final  String? coverKey;
@override@JsonKey() final  ListingStatus status;
@override final  String? rejectionReason;

/// Create a copy of ListingInput
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ListingInputCopyWith<_ListingInput> get copyWith => __$ListingInputCopyWithImpl<_ListingInput>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ListingInput&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.description, description) || other.description == description)&&(identical(other.category, category) || other.category == category)&&(identical(other.transactionType, transactionType) || other.transactionType == transactionType)&&(identical(other.price, price) || other.price == price)&&(identical(other.currency, currency) || other.currency == currency)&&(identical(other.negotiable, negotiable) || other.negotiable == negotiable)&&(identical(other.state, state) || other.state == state)&&(identical(other.city, city) || other.city == city)&&(identical(other.lga, lga) || other.lga == lga)&&(identical(other.address, address) || other.address == address)&&(identical(other.bedrooms, bedrooms) || other.bedrooms == bedrooms)&&(identical(other.bathrooms, bathrooms) || other.bathrooms == bathrooms)&&(identical(other.toilets, toilets) || other.toilets == toilets)&&(identical(other.parkingSpaces, parkingSpaces) || other.parkingSpaces == parkingSpaces)&&(identical(other.sizeSqm, sizeSqm) || other.sizeSqm == sizeSqm)&&(identical(other.landSizeSqm, landSizeSqm) || other.landSizeSqm == landSizeSqm)&&const DeepCollectionEquality().equals(other.amenities, _amenities)&&const DeepCollectionEquality().equals(other.images, _images)&&(identical(other.coverKey, coverKey) || other.coverKey == coverKey)&&(identical(other.status, status) || other.status == status)&&(identical(other.rejectionReason, rejectionReason) || other.rejectionReason == rejectionReason));
}


@override
int get hashCode {
    return Object.hashAll([runtimeType,id,title,description,category,transactionType,price,currency,negotiable,state,city,lga,address,bedrooms,bathrooms,toilets,parkingSpaces,sizeSqm,landSizeSqm,const DeepCollectionEquality().hash(_amenities),const DeepCollectionEquality().hash(_images),coverKey,status,rejectionReason]);
}

@override
String toString() {
    return 'ListingInput(id: $id, title: $title, description: $description, category: $category, transactionType: $transactionType, price: $price, currency: $currency, negotiable: $negotiable, state: $state, city: $city, lga: $lga, address: $address, bedrooms: $bedrooms, bathrooms: $bathrooms, toilets: $toilets, parkingSpaces: $parkingSpaces, sizeSqm: $sizeSqm, landSizeSqm: $landSizeSqm, amenities: $amenities, images: $images, coverKey: $coverKey, status: $status, rejectionReason: $rejectionReason)';
}


}

/// @nodoc
abstract mixin class _$ListingInputCopyWith<$Res> implements $ListingInputCopyWith<$Res> {
  factory _$ListingInputCopyWith(_ListingInput value, $Res Function(_ListingInput) _then) = __$ListingInputCopyWithImpl;
@override @useResult
$Res call({
 String? id, String title, String description, PropertyCategory? category, TransactionType? transactionType, double? price, Currency currency, bool negotiable, String? state, String? city, String? lga, String address, int? bedrooms, int? bathrooms, int? toilets, int? parkingSpaces, double? sizeSqm, double? landSizeSqm, Set<String> amenities, List<ListingImageDraft> images, String? coverKey, ListingStatus status, String? rejectionReason
});




}
/// @nodoc
class __$ListingInputCopyWithImpl<$Res>
    implements _$ListingInputCopyWith<$Res> {
  __$ListingInputCopyWithImpl(this._self, this._then);

  final _ListingInput _self;
  final $Res Function(_ListingInput) _then;

/// Create a copy of ListingInput
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? title = null,Object? description = null,Object? category = freezed,Object? transactionType = freezed,Object? price = freezed,Object? currency = null,Object? negotiable = null,Object? state = freezed,Object? city = freezed,Object? lga = freezed,Object? address = null,Object? bedrooms = freezed,Object? bathrooms = freezed,Object? toilets = freezed,Object? parkingSpaces = freezed,Object? sizeSqm = freezed,Object? landSizeSqm = freezed,Object? amenities = null,Object? images = null,Object? coverKey = freezed,Object? status = null,Object? rejectionReason = freezed,}) {
  return _then(_ListingInput(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,category: freezed == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as PropertyCategory?,transactionType: freezed == transactionType ? _self.transactionType : transactionType // ignore: cast_nullable_to_non_nullable
as TransactionType?,price: freezed == price ? _self.price : price // ignore: cast_nullable_to_non_nullable
as double?,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as Currency,negotiable: null == negotiable ? _self.negotiable : negotiable // ignore: cast_nullable_to_non_nullable
as bool,state: freezed == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as String?,city: freezed == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String?,lga: freezed == lga ? _self.lga : lga // ignore: cast_nullable_to_non_nullable
as String?,address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String,bedrooms: freezed == bedrooms ? _self.bedrooms : bedrooms // ignore: cast_nullable_to_non_nullable
as int?,bathrooms: freezed == bathrooms ? _self.bathrooms : bathrooms // ignore: cast_nullable_to_non_nullable
as int?,toilets: freezed == toilets ? _self.toilets : toilets // ignore: cast_nullable_to_non_nullable
as int?,parkingSpaces: freezed == parkingSpaces ? _self.parkingSpaces : parkingSpaces // ignore: cast_nullable_to_non_nullable
as int?,sizeSqm: freezed == sizeSqm ? _self.sizeSqm : sizeSqm // ignore: cast_nullable_to_non_nullable
as double?,landSizeSqm: freezed == landSizeSqm ? _self.landSizeSqm : landSizeSqm // ignore: cast_nullable_to_non_nullable
as double?,amenities: null == amenities ? _self._amenities : amenities // ignore: cast_nullable_to_non_nullable
as Set<String>,images: null == images ? _self._images : images // ignore: cast_nullable_to_non_nullable
as List<ListingImageDraft>,coverKey: freezed == coverKey ? _self.coverKey : coverKey // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ListingStatus,rejectionReason: freezed == rejectionReason ? _self.rejectionReason : rejectionReason // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
