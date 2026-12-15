// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'platform_settings.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$PlatformSettings {

 String get supportEmail; String get supportPhone;/// Optional notice shown at the top of the home page.
 String get announcement;/// When false, new inspection requests are refused.
 bool get inspectionsEnabled;/// Weekly prices (₦) for paid placements, charged after review.
 double get featuredPricePerWeek; double get promotedPricePerWeek; double get adPricePerWeek; DateTime? get updatedAt;
/// Create a copy of PlatformSettings
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PlatformSettingsCopyWith<PlatformSettings> get copyWith => _$PlatformSettingsCopyWithImpl<PlatformSettings>(this as PlatformSettings, _$identity);

  /// Serializes this PlatformSettings to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as PlatformSettings;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PlatformSettings&&(identical(other.supportEmail, _this.supportEmail) || other.supportEmail == _this.supportEmail)&&(identical(other.supportPhone, _this.supportPhone) || other.supportPhone == _this.supportPhone)&&(identical(other.announcement, _this.announcement) || other.announcement == _this.announcement)&&(identical(other.inspectionsEnabled, _this.inspectionsEnabled) || other.inspectionsEnabled == _this.inspectionsEnabled)&&(identical(other.featuredPricePerWeek, _this.featuredPricePerWeek) || other.featuredPricePerWeek == _this.featuredPricePerWeek)&&(identical(other.promotedPricePerWeek, _this.promotedPricePerWeek) || other.promotedPricePerWeek == _this.promotedPricePerWeek)&&(identical(other.adPricePerWeek, _this.adPricePerWeek) || other.adPricePerWeek == _this.adPricePerWeek)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as PlatformSettings;
  return Object.hash(runtimeType,_this.supportEmail,_this.supportPhone,_this.announcement,_this.inspectionsEnabled,_this.featuredPricePerWeek,_this.promotedPricePerWeek,_this.adPricePerWeek,_this.updatedAt);
}

@override
String toString() {
  final _this = this as PlatformSettings;
  return 'PlatformSettings(supportEmail: ${_this.supportEmail}, supportPhone: ${_this.supportPhone}, announcement: ${_this.announcement}, inspectionsEnabled: ${_this.inspectionsEnabled}, featuredPricePerWeek: ${_this.featuredPricePerWeek}, promotedPricePerWeek: ${_this.promotedPricePerWeek}, adPricePerWeek: ${_this.adPricePerWeek}, updatedAt: ${_this.updatedAt})';
}


}

/// @nodoc
abstract mixin class $PlatformSettingsCopyWith<$Res>  {
  factory $PlatformSettingsCopyWith(PlatformSettings value, $Res Function(PlatformSettings) _then) = _$PlatformSettingsCopyWithImpl;
@useResult
$Res call({
 String supportEmail, String supportPhone, String announcement, bool inspectionsEnabled, double featuredPricePerWeek, double promotedPricePerWeek, double adPricePerWeek, DateTime? updatedAt
});




}
/// @nodoc
class _$PlatformSettingsCopyWithImpl<$Res>
    implements $PlatformSettingsCopyWith<$Res> {
  _$PlatformSettingsCopyWithImpl(this._self, this._then);

  final PlatformSettings _self;
  final $Res Function(PlatformSettings) _then;

/// Create a copy of PlatformSettings
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? supportEmail = null,Object? supportPhone = null,Object? announcement = null,Object? inspectionsEnabled = null,Object? featuredPricePerWeek = null,Object? promotedPricePerWeek = null,Object? adPricePerWeek = null,Object? updatedAt = freezed,}) {
  return _then(PlatformSettings(
supportEmail: null == supportEmail ? _self.supportEmail : supportEmail // ignore: cast_nullable_to_non_nullable
as String,supportPhone: null == supportPhone ? _self.supportPhone : supportPhone // ignore: cast_nullable_to_non_nullable
as String,announcement: null == announcement ? _self.announcement : announcement // ignore: cast_nullable_to_non_nullable
as String,inspectionsEnabled: null == inspectionsEnabled ? _self.inspectionsEnabled : inspectionsEnabled // ignore: cast_nullable_to_non_nullable
as bool,featuredPricePerWeek: null == featuredPricePerWeek ? _self.featuredPricePerWeek : featuredPricePerWeek // ignore: cast_nullable_to_non_nullable
as double,promotedPricePerWeek: null == promotedPricePerWeek ? _self.promotedPricePerWeek : promotedPricePerWeek // ignore: cast_nullable_to_non_nullable
as double,adPricePerWeek: null == adPricePerWeek ? _self.adPricePerWeek : adPricePerWeek // ignore: cast_nullable_to_non_nullable
as double,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [PlatformSettings].
extension PlatformSettingsPatterns on PlatformSettings {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PlatformSettings value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PlatformSettings() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PlatformSettings value)  $default,){
final _that = this;
switch (_that) {
case _PlatformSettings():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PlatformSettings value)?  $default,){
final _that = this;
switch (_that) {
case _PlatformSettings() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String supportEmail,  String supportPhone,  String announcement,  bool inspectionsEnabled,  double featuredPricePerWeek,  double promotedPricePerWeek,  double adPricePerWeek,  DateTime? updatedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PlatformSettings() when $default != null:
return $default(_that.supportEmail,_that.supportPhone,_that.announcement,_that.inspectionsEnabled,_that.featuredPricePerWeek,_that.promotedPricePerWeek,_that.adPricePerWeek,_that.updatedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String supportEmail,  String supportPhone,  String announcement,  bool inspectionsEnabled,  double featuredPricePerWeek,  double promotedPricePerWeek,  double adPricePerWeek,  DateTime? updatedAt)  $default,) {final _that = this;
switch (_that) {
case _PlatformSettings():
return $default(_that.supportEmail,_that.supportPhone,_that.announcement,_that.inspectionsEnabled,_that.featuredPricePerWeek,_that.promotedPricePerWeek,_that.adPricePerWeek,_that.updatedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String supportEmail,  String supportPhone,  String announcement,  bool inspectionsEnabled,  double featuredPricePerWeek,  double promotedPricePerWeek,  double adPricePerWeek,  DateTime? updatedAt)?  $default,) {final _that = this;
switch (_that) {
case _PlatformSettings() when $default != null:
return $default(_that.supportEmail,_that.supportPhone,_that.announcement,_that.inspectionsEnabled,_that.featuredPricePerWeek,_that.promotedPricePerWeek,_that.adPricePerWeek,_that.updatedAt);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _PlatformSettings implements PlatformSettings {
  const _PlatformSettings({this.supportEmail = '', this.supportPhone = '', this.announcement = '', this.inspectionsEnabled = true, this.featuredPricePerWeek = 5000, this.promotedPricePerWeek = 10000, this.adPricePerWeek = 15000, this.updatedAt});
  factory _PlatformSettings.fromJson(Map<String, dynamic> json) => _$PlatformSettingsFromJson(json);

@override@JsonKey() final  String supportEmail;
@override@JsonKey() final  String supportPhone;
/// Optional notice shown at the top of the home page.
@override@JsonKey() final  String announcement;
/// When false, new inspection requests are refused.
@override@JsonKey() final  bool inspectionsEnabled;
/// Weekly prices (₦) for paid placements, charged after review.
@override@JsonKey() final  double featuredPricePerWeek;
@override@JsonKey() final  double promotedPricePerWeek;
@override@JsonKey() final  double adPricePerWeek;
@override final  DateTime? updatedAt;

/// Create a copy of PlatformSettings
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PlatformSettingsCopyWith<_PlatformSettings> get copyWith => __$PlatformSettingsCopyWithImpl<_PlatformSettings>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PlatformSettingsToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PlatformSettings&&(identical(other.supportEmail, supportEmail) || other.supportEmail == supportEmail)&&(identical(other.supportPhone, supportPhone) || other.supportPhone == supportPhone)&&(identical(other.announcement, announcement) || other.announcement == announcement)&&(identical(other.inspectionsEnabled, inspectionsEnabled) || other.inspectionsEnabled == inspectionsEnabled)&&(identical(other.featuredPricePerWeek, featuredPricePerWeek) || other.featuredPricePerWeek == featuredPricePerWeek)&&(identical(other.promotedPricePerWeek, promotedPricePerWeek) || other.promotedPricePerWeek == promotedPricePerWeek)&&(identical(other.adPricePerWeek, adPricePerWeek) || other.adPricePerWeek == adPricePerWeek)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,supportEmail,supportPhone,announcement,inspectionsEnabled,featuredPricePerWeek,promotedPricePerWeek,adPricePerWeek,updatedAt);
}

@override
String toString() {
    return 'PlatformSettings(supportEmail: $supportEmail, supportPhone: $supportPhone, announcement: $announcement, inspectionsEnabled: $inspectionsEnabled, featuredPricePerWeek: $featuredPricePerWeek, promotedPricePerWeek: $promotedPricePerWeek, adPricePerWeek: $adPricePerWeek, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class _$PlatformSettingsCopyWith<$Res> implements $PlatformSettingsCopyWith<$Res> {
  factory _$PlatformSettingsCopyWith(_PlatformSettings value, $Res Function(_PlatformSettings) _then) = __$PlatformSettingsCopyWithImpl;
@override @useResult
$Res call({
 String supportEmail, String supportPhone, String announcement, bool inspectionsEnabled, double featuredPricePerWeek, double promotedPricePerWeek, double adPricePerWeek, DateTime? updatedAt
});




}
/// @nodoc
class __$PlatformSettingsCopyWithImpl<$Res>
    implements _$PlatformSettingsCopyWith<$Res> {
  __$PlatformSettingsCopyWithImpl(this._self, this._then);

  final _PlatformSettings _self;
  final $Res Function(_PlatformSettings) _then;

/// Create a copy of PlatformSettings
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? supportEmail = null,Object? supportPhone = null,Object? announcement = null,Object? inspectionsEnabled = null,Object? featuredPricePerWeek = null,Object? promotedPricePerWeek = null,Object? adPricePerWeek = null,Object? updatedAt = freezed,}) {
  return _then(_PlatformSettings(
supportEmail: null == supportEmail ? _self.supportEmail : supportEmail // ignore: cast_nullable_to_non_nullable
as String,supportPhone: null == supportPhone ? _self.supportPhone : supportPhone // ignore: cast_nullable_to_non_nullable
as String,announcement: null == announcement ? _self.announcement : announcement // ignore: cast_nullable_to_non_nullable
as String,inspectionsEnabled: null == inspectionsEnabled ? _self.inspectionsEnabled : inspectionsEnabled // ignore: cast_nullable_to_non_nullable
as bool,featuredPricePerWeek: null == featuredPricePerWeek ? _self.featuredPricePerWeek : featuredPricePerWeek // ignore: cast_nullable_to_non_nullable
as double,promotedPricePerWeek: null == promotedPricePerWeek ? _self.promotedPricePerWeek : promotedPricePerWeek // ignore: cast_nullable_to_non_nullable
as double,adPricePerWeek: null == adPricePerWeek ? _self.adPricePerWeek : adPricePerWeek // ignore: cast_nullable_to_non_nullable
as double,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
