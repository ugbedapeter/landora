// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'property_image.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$PropertyImage {

 String get id; String get url; String? get storagePath; int get position; bool get isCover;
/// Create a copy of PropertyImage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PropertyImageCopyWith<PropertyImage> get copyWith => _$PropertyImageCopyWithImpl<PropertyImage>(this as PropertyImage, _$identity);

  /// Serializes this PropertyImage to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as PropertyImage;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PropertyImage&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.url, _this.url) || other.url == _this.url)&&(identical(other.storagePath, _this.storagePath) || other.storagePath == _this.storagePath)&&(identical(other.position, _this.position) || other.position == _this.position)&&(identical(other.isCover, _this.isCover) || other.isCover == _this.isCover));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as PropertyImage;
  return Object.hash(runtimeType,_this.id,_this.url,_this.storagePath,_this.position,_this.isCover);
}

@override
String toString() {
  final _this = this as PropertyImage;
  return 'PropertyImage(id: ${_this.id}, url: ${_this.url}, storagePath: ${_this.storagePath}, position: ${_this.position}, isCover: ${_this.isCover})';
}


}

/// @nodoc
abstract mixin class $PropertyImageCopyWith<$Res>  {
  factory $PropertyImageCopyWith(PropertyImage value, $Res Function(PropertyImage) _then) = _$PropertyImageCopyWithImpl;
@useResult
$Res call({
 String id, String url, String? storagePath, int position, bool isCover
});




}
/// @nodoc
class _$PropertyImageCopyWithImpl<$Res>
    implements $PropertyImageCopyWith<$Res> {
  _$PropertyImageCopyWithImpl(this._self, this._then);

  final PropertyImage _self;
  final $Res Function(PropertyImage) _then;

/// Create a copy of PropertyImage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? url = null,Object? storagePath = freezed,Object? position = null,Object? isCover = null,}) {
  return _then(PropertyImage(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,storagePath: freezed == storagePath ? _self.storagePath : storagePath // ignore: cast_nullable_to_non_nullable
as String?,position: null == position ? _self.position : position // ignore: cast_nullable_to_non_nullable
as int,isCover: null == isCover ? _self.isCover : isCover // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [PropertyImage].
extension PropertyImagePatterns on PropertyImage {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PropertyImage value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PropertyImage() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PropertyImage value)  $default,){
final _that = this;
switch (_that) {
case _PropertyImage():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PropertyImage value)?  $default,){
final _that = this;
switch (_that) {
case _PropertyImage() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String url,  String? storagePath,  int position,  bool isCover)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PropertyImage() when $default != null:
return $default(_that.id,_that.url,_that.storagePath,_that.position,_that.isCover);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String url,  String? storagePath,  int position,  bool isCover)  $default,) {final _that = this;
switch (_that) {
case _PropertyImage():
return $default(_that.id,_that.url,_that.storagePath,_that.position,_that.isCover);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String url,  String? storagePath,  int position,  bool isCover)?  $default,) {final _that = this;
switch (_that) {
case _PropertyImage() when $default != null:
return $default(_that.id,_that.url,_that.storagePath,_that.position,_that.isCover);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _PropertyImage implements PropertyImage {
  const _PropertyImage({required this.id, required this.url, this.storagePath, this.position = 0, this.isCover = false});
  factory _PropertyImage.fromJson(Map<String, dynamic> json) => _$PropertyImageFromJson(json);

@override final  String id;
@override final  String url;
@override final  String? storagePath;
@override@JsonKey() final  int position;
@override@JsonKey() final  bool isCover;

/// Create a copy of PropertyImage
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PropertyImageCopyWith<_PropertyImage> get copyWith => __$PropertyImageCopyWithImpl<_PropertyImage>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PropertyImageToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PropertyImage&&(identical(other.id, id) || other.id == id)&&(identical(other.url, url) || other.url == url)&&(identical(other.storagePath, storagePath) || other.storagePath == storagePath)&&(identical(other.position, position) || other.position == position)&&(identical(other.isCover, isCover) || other.isCover == isCover));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,url,storagePath,position,isCover);
}

@override
String toString() {
    return 'PropertyImage(id: $id, url: $url, storagePath: $storagePath, position: $position, isCover: $isCover)';
}


}

/// @nodoc
abstract mixin class _$PropertyImageCopyWith<$Res> implements $PropertyImageCopyWith<$Res> {
  factory _$PropertyImageCopyWith(_PropertyImage value, $Res Function(_PropertyImage) _then) = __$PropertyImageCopyWithImpl;
@override @useResult
$Res call({
 String id, String url, String? storagePath, int position, bool isCover
});




}
/// @nodoc
class __$PropertyImageCopyWithImpl<$Res>
    implements _$PropertyImageCopyWith<$Res> {
  __$PropertyImageCopyWithImpl(this._self, this._then);

  final _PropertyImage _self;
  final $Res Function(_PropertyImage) _then;

/// Create a copy of PropertyImage
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? url = null,Object? storagePath = freezed,Object? position = null,Object? isCover = null,}) {
  return _then(_PropertyImage(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,storagePath: freezed == storagePath ? _self.storagePath : storagePath // ignore: cast_nullable_to_non_nullable
as String?,position: null == position ? _self.position : position // ignore: cast_nullable_to_non_nullable
as int,isCover: null == isCover ? _self.isCover : isCover // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
