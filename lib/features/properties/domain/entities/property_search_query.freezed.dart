// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'property_search_query.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PropertySearchQuery {

 String get keyword; TransactionType? get transactionType; PropertyCategory? get category; String? get state; String? get city;/// Local government area within [state].
 String? get lga; double? get minPrice; double? get maxPrice; int? get minBedrooms; int? get minBathrooms; bool get verifiedOnly; bool get negotiableOnly; PropertySort get sort;
/// Create a copy of PropertySearchQuery
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PropertySearchQueryCopyWith<PropertySearchQuery> get copyWith => _$PropertySearchQueryCopyWithImpl<PropertySearchQuery>(this as PropertySearchQuery, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PropertySearchQuery;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PropertySearchQuery&&(identical(other.keyword, _this.keyword) || other.keyword == _this.keyword)&&(identical(other.transactionType, _this.transactionType) || other.transactionType == _this.transactionType)&&(identical(other.category, _this.category) || other.category == _this.category)&&(identical(other.state, _this.state) || other.state == _this.state)&&(identical(other.city, _this.city) || other.city == _this.city)&&(identical(other.lga, _this.lga) || other.lga == _this.lga)&&(identical(other.minPrice, _this.minPrice) || other.minPrice == _this.minPrice)&&(identical(other.maxPrice, _this.maxPrice) || other.maxPrice == _this.maxPrice)&&(identical(other.minBedrooms, _this.minBedrooms) || other.minBedrooms == _this.minBedrooms)&&(identical(other.minBathrooms, _this.minBathrooms) || other.minBathrooms == _this.minBathrooms)&&(identical(other.verifiedOnly, _this.verifiedOnly) || other.verifiedOnly == _this.verifiedOnly)&&(identical(other.negotiableOnly, _this.negotiableOnly) || other.negotiableOnly == _this.negotiableOnly)&&(identical(other.sort, _this.sort) || other.sort == _this.sort));
}


@override
int get hashCode {
  final _this = this as PropertySearchQuery;
  return Object.hash(runtimeType,_this.keyword,_this.transactionType,_this.category,_this.state,_this.city,_this.lga,_this.minPrice,_this.maxPrice,_this.minBedrooms,_this.minBathrooms,_this.verifiedOnly,_this.negotiableOnly,_this.sort);
}

@override
String toString() {
  final _this = this as PropertySearchQuery;
  return 'PropertySearchQuery(keyword: ${_this.keyword}, transactionType: ${_this.transactionType}, category: ${_this.category}, state: ${_this.state}, city: ${_this.city}, lga: ${_this.lga}, minPrice: ${_this.minPrice}, maxPrice: ${_this.maxPrice}, minBedrooms: ${_this.minBedrooms}, minBathrooms: ${_this.minBathrooms}, verifiedOnly: ${_this.verifiedOnly}, negotiableOnly: ${_this.negotiableOnly}, sort: ${_this.sort})';
}


}

/// @nodoc
abstract mixin class $PropertySearchQueryCopyWith<$Res>  {
  factory $PropertySearchQueryCopyWith(PropertySearchQuery value, $Res Function(PropertySearchQuery) _then) = _$PropertySearchQueryCopyWithImpl;
@useResult
$Res call({
 String keyword, TransactionType? transactionType, PropertyCategory? category, String? state, String? city, String? lga, double? minPrice, double? maxPrice, int? minBedrooms, int? minBathrooms, bool verifiedOnly, bool negotiableOnly, PropertySort sort
});




}
/// @nodoc
class _$PropertySearchQueryCopyWithImpl<$Res>
    implements $PropertySearchQueryCopyWith<$Res> {
  _$PropertySearchQueryCopyWithImpl(this._self, this._then);

  final PropertySearchQuery _self;
  final $Res Function(PropertySearchQuery) _then;

/// Create a copy of PropertySearchQuery
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? keyword = null,Object? transactionType = freezed,Object? category = freezed,Object? state = freezed,Object? city = freezed,Object? lga = freezed,Object? minPrice = freezed,Object? maxPrice = freezed,Object? minBedrooms = freezed,Object? minBathrooms = freezed,Object? verifiedOnly = null,Object? negotiableOnly = null,Object? sort = null,}) {
  return _then(PropertySearchQuery(
keyword: null == keyword ? _self.keyword : keyword // ignore: cast_nullable_to_non_nullable
as String,transactionType: freezed == transactionType ? _self.transactionType : transactionType // ignore: cast_nullable_to_non_nullable
as TransactionType?,category: freezed == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as PropertyCategory?,state: freezed == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as String?,city: freezed == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String?,lga: freezed == lga ? _self.lga : lga // ignore: cast_nullable_to_non_nullable
as String?,minPrice: freezed == minPrice ? _self.minPrice : minPrice // ignore: cast_nullable_to_non_nullable
as double?,maxPrice: freezed == maxPrice ? _self.maxPrice : maxPrice // ignore: cast_nullable_to_non_nullable
as double?,minBedrooms: freezed == minBedrooms ? _self.minBedrooms : minBedrooms // ignore: cast_nullable_to_non_nullable
as int?,minBathrooms: freezed == minBathrooms ? _self.minBathrooms : minBathrooms // ignore: cast_nullable_to_non_nullable
as int?,verifiedOnly: null == verifiedOnly ? _self.verifiedOnly : verifiedOnly // ignore: cast_nullable_to_non_nullable
as bool,negotiableOnly: null == negotiableOnly ? _self.negotiableOnly : negotiableOnly // ignore: cast_nullable_to_non_nullable
as bool,sort: null == sort ? _self.sort : sort // ignore: cast_nullable_to_non_nullable
as PropertySort,
  ));
}

}


/// Adds pattern-matching-related methods to [PropertySearchQuery].
extension PropertySearchQueryPatterns on PropertySearchQuery {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PropertySearchQuery value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PropertySearchQuery() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PropertySearchQuery value)  $default,){
final _that = this;
switch (_that) {
case _PropertySearchQuery():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PropertySearchQuery value)?  $default,){
final _that = this;
switch (_that) {
case _PropertySearchQuery() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String keyword,  TransactionType? transactionType,  PropertyCategory? category,  String? state,  String? city,  String? lga,  double? minPrice,  double? maxPrice,  int? minBedrooms,  int? minBathrooms,  bool verifiedOnly,  bool negotiableOnly,  PropertySort sort)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PropertySearchQuery() when $default != null:
return $default(_that.keyword,_that.transactionType,_that.category,_that.state,_that.city,_that.lga,_that.minPrice,_that.maxPrice,_that.minBedrooms,_that.minBathrooms,_that.verifiedOnly,_that.negotiableOnly,_that.sort);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String keyword,  TransactionType? transactionType,  PropertyCategory? category,  String? state,  String? city,  String? lga,  double? minPrice,  double? maxPrice,  int? minBedrooms,  int? minBathrooms,  bool verifiedOnly,  bool negotiableOnly,  PropertySort sort)  $default,) {final _that = this;
switch (_that) {
case _PropertySearchQuery():
return $default(_that.keyword,_that.transactionType,_that.category,_that.state,_that.city,_that.lga,_that.minPrice,_that.maxPrice,_that.minBedrooms,_that.minBathrooms,_that.verifiedOnly,_that.negotiableOnly,_that.sort);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String keyword,  TransactionType? transactionType,  PropertyCategory? category,  String? state,  String? city,  String? lga,  double? minPrice,  double? maxPrice,  int? minBedrooms,  int? minBathrooms,  bool verifiedOnly,  bool negotiableOnly,  PropertySort sort)?  $default,) {final _that = this;
switch (_that) {
case _PropertySearchQuery() when $default != null:
return $default(_that.keyword,_that.transactionType,_that.category,_that.state,_that.city,_that.lga,_that.minPrice,_that.maxPrice,_that.minBedrooms,_that.minBathrooms,_that.verifiedOnly,_that.negotiableOnly,_that.sort);case _:
  return null;

}
}

}

/// @nodoc


class _PropertySearchQuery extends PropertySearchQuery {
  const _PropertySearchQuery({this.keyword = '', this.transactionType, this.category, this.state, this.city, this.lga, this.minPrice, this.maxPrice, this.minBedrooms, this.minBathrooms, this.verifiedOnly = false, this.negotiableOnly = false, this.sort = PropertySort.recommended}): super._();
  

@override@JsonKey() final  String keyword;
@override final  TransactionType? transactionType;
@override final  PropertyCategory? category;
@override final  String? state;
@override final  String? city;
/// Local government area within [state].
@override final  String? lga;
@override final  double? minPrice;
@override final  double? maxPrice;
@override final  int? minBedrooms;
@override final  int? minBathrooms;
@override@JsonKey() final  bool verifiedOnly;
@override@JsonKey() final  bool negotiableOnly;
@override@JsonKey() final  PropertySort sort;

/// Create a copy of PropertySearchQuery
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PropertySearchQueryCopyWith<_PropertySearchQuery> get copyWith => __$PropertySearchQueryCopyWithImpl<_PropertySearchQuery>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PropertySearchQuery&&(identical(other.keyword, keyword) || other.keyword == keyword)&&(identical(other.transactionType, transactionType) || other.transactionType == transactionType)&&(identical(other.category, category) || other.category == category)&&(identical(other.state, state) || other.state == state)&&(identical(other.city, city) || other.city == city)&&(identical(other.lga, lga) || other.lga == lga)&&(identical(other.minPrice, minPrice) || other.minPrice == minPrice)&&(identical(other.maxPrice, maxPrice) || other.maxPrice == maxPrice)&&(identical(other.minBedrooms, minBedrooms) || other.minBedrooms == minBedrooms)&&(identical(other.minBathrooms, minBathrooms) || other.minBathrooms == minBathrooms)&&(identical(other.verifiedOnly, verifiedOnly) || other.verifiedOnly == verifiedOnly)&&(identical(other.negotiableOnly, negotiableOnly) || other.negotiableOnly == negotiableOnly)&&(identical(other.sort, sort) || other.sort == sort));
}


@override
int get hashCode {
    return Object.hash(runtimeType,keyword,transactionType,category,state,city,lga,minPrice,maxPrice,minBedrooms,minBathrooms,verifiedOnly,negotiableOnly,sort);
}

@override
String toString() {
    return 'PropertySearchQuery(keyword: $keyword, transactionType: $transactionType, category: $category, state: $state, city: $city, lga: $lga, minPrice: $minPrice, maxPrice: $maxPrice, minBedrooms: $minBedrooms, minBathrooms: $minBathrooms, verifiedOnly: $verifiedOnly, negotiableOnly: $negotiableOnly, sort: $sort)';
}


}

/// @nodoc
abstract mixin class _$PropertySearchQueryCopyWith<$Res> implements $PropertySearchQueryCopyWith<$Res> {
  factory _$PropertySearchQueryCopyWith(_PropertySearchQuery value, $Res Function(_PropertySearchQuery) _then) = __$PropertySearchQueryCopyWithImpl;
@override @useResult
$Res call({
 String keyword, TransactionType? transactionType, PropertyCategory? category, String? state, String? city, String? lga, double? minPrice, double? maxPrice, int? minBedrooms, int? minBathrooms, bool verifiedOnly, bool negotiableOnly, PropertySort sort
});




}
/// @nodoc
class __$PropertySearchQueryCopyWithImpl<$Res>
    implements _$PropertySearchQueryCopyWith<$Res> {
  __$PropertySearchQueryCopyWithImpl(this._self, this._then);

  final _PropertySearchQuery _self;
  final $Res Function(_PropertySearchQuery) _then;

/// Create a copy of PropertySearchQuery
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? keyword = null,Object? transactionType = freezed,Object? category = freezed,Object? state = freezed,Object? city = freezed,Object? lga = freezed,Object? minPrice = freezed,Object? maxPrice = freezed,Object? minBedrooms = freezed,Object? minBathrooms = freezed,Object? verifiedOnly = null,Object? negotiableOnly = null,Object? sort = null,}) {
  return _then(_PropertySearchQuery(
keyword: null == keyword ? _self.keyword : keyword // ignore: cast_nullable_to_non_nullable
as String,transactionType: freezed == transactionType ? _self.transactionType : transactionType // ignore: cast_nullable_to_non_nullable
as TransactionType?,category: freezed == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as PropertyCategory?,state: freezed == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as String?,city: freezed == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String?,lga: freezed == lga ? _self.lga : lga // ignore: cast_nullable_to_non_nullable
as String?,minPrice: freezed == minPrice ? _self.minPrice : minPrice // ignore: cast_nullable_to_non_nullable
as double?,maxPrice: freezed == maxPrice ? _self.maxPrice : maxPrice // ignore: cast_nullable_to_non_nullable
as double?,minBedrooms: freezed == minBedrooms ? _self.minBedrooms : minBedrooms // ignore: cast_nullable_to_non_nullable
as int?,minBathrooms: freezed == minBathrooms ? _self.minBathrooms : minBathrooms // ignore: cast_nullable_to_non_nullable
as int?,verifiedOnly: null == verifiedOnly ? _self.verifiedOnly : verifiedOnly // ignore: cast_nullable_to_non_nullable
as bool,negotiableOnly: null == negotiableOnly ? _self.negotiableOnly : negotiableOnly // ignore: cast_nullable_to_non_nullable
as bool,sort: null == sort ? _self.sort : sort // ignore: cast_nullable_to_non_nullable
as PropertySort,
  ));
}


}

// dart format on
