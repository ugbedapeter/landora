// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'advertisement.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Advertisement {

 String get id; String get title; AdPlacement get placement; DateTime get startsAt; DateTime get endsAt; String get body; String? get imageUrl; String? get targetUrl; bool get isActive; DateTime? get createdAt; DateTime? get updatedAt;
/// Create a copy of Advertisement
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AdvertisementCopyWith<Advertisement> get copyWith => _$AdvertisementCopyWithImpl<Advertisement>(this as Advertisement, _$identity);

  /// Serializes this Advertisement to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Advertisement;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Advertisement&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.placement, _this.placement) || other.placement == _this.placement)&&(identical(other.startsAt, _this.startsAt) || other.startsAt == _this.startsAt)&&(identical(other.endsAt, _this.endsAt) || other.endsAt == _this.endsAt)&&(identical(other.body, _this.body) || other.body == _this.body)&&(identical(other.imageUrl, _this.imageUrl) || other.imageUrl == _this.imageUrl)&&(identical(other.targetUrl, _this.targetUrl) || other.targetUrl == _this.targetUrl)&&(identical(other.isActive, _this.isActive) || other.isActive == _this.isActive)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Advertisement;
  return Object.hash(runtimeType,_this.id,_this.title,_this.placement,_this.startsAt,_this.endsAt,_this.body,_this.imageUrl,_this.targetUrl,_this.isActive,_this.createdAt,_this.updatedAt);
}

@override
String toString() {
  final _this = this as Advertisement;
  return 'Advertisement(id: ${_this.id}, title: ${_this.title}, placement: ${_this.placement}, startsAt: ${_this.startsAt}, endsAt: ${_this.endsAt}, body: ${_this.body}, imageUrl: ${_this.imageUrl}, targetUrl: ${_this.targetUrl}, isActive: ${_this.isActive}, createdAt: ${_this.createdAt}, updatedAt: ${_this.updatedAt})';
}


}

/// @nodoc
abstract mixin class $AdvertisementCopyWith<$Res>  {
  factory $AdvertisementCopyWith(Advertisement value, $Res Function(Advertisement) _then) = _$AdvertisementCopyWithImpl;
@useResult
$Res call({
 String id, String title, AdPlacement placement, DateTime startsAt, DateTime endsAt, String body, String? imageUrl, String? targetUrl, bool isActive, DateTime? createdAt, DateTime? updatedAt
});




}
/// @nodoc
class _$AdvertisementCopyWithImpl<$Res>
    implements $AdvertisementCopyWith<$Res> {
  _$AdvertisementCopyWithImpl(this._self, this._then);

  final Advertisement _self;
  final $Res Function(Advertisement) _then;

/// Create a copy of Advertisement
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = null,Object? placement = null,Object? startsAt = null,Object? endsAt = null,Object? body = null,Object? imageUrl = freezed,Object? targetUrl = freezed,Object? isActive = null,Object? createdAt = freezed,Object? updatedAt = freezed,}) {
  return _then(Advertisement(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,placement: null == placement ? _self.placement : placement // ignore: cast_nullable_to_non_nullable
as AdPlacement,startsAt: null == startsAt ? _self.startsAt : startsAt // ignore: cast_nullable_to_non_nullable
as DateTime,endsAt: null == endsAt ? _self.endsAt : endsAt // ignore: cast_nullable_to_non_nullable
as DateTime,body: null == body ? _self.body : body // ignore: cast_nullable_to_non_nullable
as String,imageUrl: freezed == imageUrl ? _self.imageUrl : imageUrl // ignore: cast_nullable_to_non_nullable
as String?,targetUrl: freezed == targetUrl ? _self.targetUrl : targetUrl // ignore: cast_nullable_to_non_nullable
as String?,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [Advertisement].
extension AdvertisementPatterns on Advertisement {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Advertisement value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Advertisement() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Advertisement value)  $default,){
final _that = this;
switch (_that) {
case _Advertisement():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Advertisement value)?  $default,){
final _that = this;
switch (_that) {
case _Advertisement() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String title,  AdPlacement placement,  DateTime startsAt,  DateTime endsAt,  String body,  String? imageUrl,  String? targetUrl,  bool isActive,  DateTime? createdAt,  DateTime? updatedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Advertisement() when $default != null:
return $default(_that.id,_that.title,_that.placement,_that.startsAt,_that.endsAt,_that.body,_that.imageUrl,_that.targetUrl,_that.isActive,_that.createdAt,_that.updatedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String title,  AdPlacement placement,  DateTime startsAt,  DateTime endsAt,  String body,  String? imageUrl,  String? targetUrl,  bool isActive,  DateTime? createdAt,  DateTime? updatedAt)  $default,) {final _that = this;
switch (_that) {
case _Advertisement():
return $default(_that.id,_that.title,_that.placement,_that.startsAt,_that.endsAt,_that.body,_that.imageUrl,_that.targetUrl,_that.isActive,_that.createdAt,_that.updatedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String title,  AdPlacement placement,  DateTime startsAt,  DateTime endsAt,  String body,  String? imageUrl,  String? targetUrl,  bool isActive,  DateTime? createdAt,  DateTime? updatedAt)?  $default,) {final _that = this;
switch (_that) {
case _Advertisement() when $default != null:
return $default(_that.id,_that.title,_that.placement,_that.startsAt,_that.endsAt,_that.body,_that.imageUrl,_that.targetUrl,_that.isActive,_that.createdAt,_that.updatedAt);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _Advertisement extends Advertisement {
  const _Advertisement({required this.id, required this.title, required this.placement, required this.startsAt, required this.endsAt, this.body = '', this.imageUrl, this.targetUrl, this.isActive = false, this.createdAt, this.updatedAt}): super._();
  factory _Advertisement.fromJson(Map<String, dynamic> json) => _$AdvertisementFromJson(json);

@override final  String id;
@override final  String title;
@override final  AdPlacement placement;
@override final  DateTime startsAt;
@override final  DateTime endsAt;
@override@JsonKey() final  String body;
@override final  String? imageUrl;
@override final  String? targetUrl;
@override@JsonKey() final  bool isActive;
@override final  DateTime? createdAt;
@override final  DateTime? updatedAt;

/// Create a copy of Advertisement
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AdvertisementCopyWith<_Advertisement> get copyWith => __$AdvertisementCopyWithImpl<_Advertisement>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AdvertisementToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Advertisement&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.placement, placement) || other.placement == placement)&&(identical(other.startsAt, startsAt) || other.startsAt == startsAt)&&(identical(other.endsAt, endsAt) || other.endsAt == endsAt)&&(identical(other.body, body) || other.body == body)&&(identical(other.imageUrl, imageUrl) || other.imageUrl == imageUrl)&&(identical(other.targetUrl, targetUrl) || other.targetUrl == targetUrl)&&(identical(other.isActive, isActive) || other.isActive == isActive)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,title,placement,startsAt,endsAt,body,imageUrl,targetUrl,isActive,createdAt,updatedAt);
}

@override
String toString() {
    return 'Advertisement(id: $id, title: $title, placement: $placement, startsAt: $startsAt, endsAt: $endsAt, body: $body, imageUrl: $imageUrl, targetUrl: $targetUrl, isActive: $isActive, createdAt: $createdAt, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class _$AdvertisementCopyWith<$Res> implements $AdvertisementCopyWith<$Res> {
  factory _$AdvertisementCopyWith(_Advertisement value, $Res Function(_Advertisement) _then) = __$AdvertisementCopyWithImpl;
@override @useResult
$Res call({
 String id, String title, AdPlacement placement, DateTime startsAt, DateTime endsAt, String body, String? imageUrl, String? targetUrl, bool isActive, DateTime? createdAt, DateTime? updatedAt
});




}
/// @nodoc
class __$AdvertisementCopyWithImpl<$Res>
    implements _$AdvertisementCopyWith<$Res> {
  __$AdvertisementCopyWithImpl(this._self, this._then);

  final _Advertisement _self;
  final $Res Function(_Advertisement) _then;

/// Create a copy of Advertisement
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? title = null,Object? placement = null,Object? startsAt = null,Object? endsAt = null,Object? body = null,Object? imageUrl = freezed,Object? targetUrl = freezed,Object? isActive = null,Object? createdAt = freezed,Object? updatedAt = freezed,}) {
  return _then(_Advertisement(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,placement: null == placement ? _self.placement : placement // ignore: cast_nullable_to_non_nullable
as AdPlacement,startsAt: null == startsAt ? _self.startsAt : startsAt // ignore: cast_nullable_to_non_nullable
as DateTime,endsAt: null == endsAt ? _self.endsAt : endsAt // ignore: cast_nullable_to_non_nullable
as DateTime,body: null == body ? _self.body : body // ignore: cast_nullable_to_non_nullable
as String,imageUrl: freezed == imageUrl ? _self.imageUrl : imageUrl // ignore: cast_nullable_to_non_nullable
as String?,targetUrl: freezed == targetUrl ? _self.targetUrl : targetUrl // ignore: cast_nullable_to_non_nullable
as String?,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
