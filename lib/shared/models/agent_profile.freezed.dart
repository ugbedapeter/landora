// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'agent_profile.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$AgentProfile {

 String get id; String get fullName; String? get agencyName; String? get bio; String? get avatarUrl; String? get phone; String? get whatsapp; String? get email; String? get city; String? get state; bool get isVerified; DateTime? get verifiedAt; DateTime? get createdAt;
/// Create a copy of AgentProfile
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AgentProfileCopyWith<AgentProfile> get copyWith => _$AgentProfileCopyWithImpl<AgentProfile>(this as AgentProfile, _$identity);

  /// Serializes this AgentProfile to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as AgentProfile;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AgentProfile&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.fullName, _this.fullName) || other.fullName == _this.fullName)&&(identical(other.agencyName, _this.agencyName) || other.agencyName == _this.agencyName)&&(identical(other.bio, _this.bio) || other.bio == _this.bio)&&(identical(other.avatarUrl, _this.avatarUrl) || other.avatarUrl == _this.avatarUrl)&&(identical(other.phone, _this.phone) || other.phone == _this.phone)&&(identical(other.whatsapp, _this.whatsapp) || other.whatsapp == _this.whatsapp)&&(identical(other.email, _this.email) || other.email == _this.email)&&(identical(other.city, _this.city) || other.city == _this.city)&&(identical(other.state, _this.state) || other.state == _this.state)&&(identical(other.isVerified, _this.isVerified) || other.isVerified == _this.isVerified)&&(identical(other.verifiedAt, _this.verifiedAt) || other.verifiedAt == _this.verifiedAt)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as AgentProfile;
  return Object.hash(runtimeType,_this.id,_this.fullName,_this.agencyName,_this.bio,_this.avatarUrl,_this.phone,_this.whatsapp,_this.email,_this.city,_this.state,_this.isVerified,_this.verifiedAt,_this.createdAt);
}

@override
String toString() {
  final _this = this as AgentProfile;
  return 'AgentProfile(id: ${_this.id}, fullName: ${_this.fullName}, agencyName: ${_this.agencyName}, bio: ${_this.bio}, avatarUrl: ${_this.avatarUrl}, phone: ${_this.phone}, whatsapp: ${_this.whatsapp}, email: ${_this.email}, city: ${_this.city}, state: ${_this.state}, isVerified: ${_this.isVerified}, verifiedAt: ${_this.verifiedAt}, createdAt: ${_this.createdAt})';
}


}

/// @nodoc
abstract mixin class $AgentProfileCopyWith<$Res>  {
  factory $AgentProfileCopyWith(AgentProfile value, $Res Function(AgentProfile) _then) = _$AgentProfileCopyWithImpl;
@useResult
$Res call({
 String id, String fullName, String? agencyName, String? bio, String? avatarUrl, String? phone, String? whatsapp, String? email, String? city, String? state, bool isVerified, DateTime? verifiedAt, DateTime? createdAt
});




}
/// @nodoc
class _$AgentProfileCopyWithImpl<$Res>
    implements $AgentProfileCopyWith<$Res> {
  _$AgentProfileCopyWithImpl(this._self, this._then);

  final AgentProfile _self;
  final $Res Function(AgentProfile) _then;

/// Create a copy of AgentProfile
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? fullName = null,Object? agencyName = freezed,Object? bio = freezed,Object? avatarUrl = freezed,Object? phone = freezed,Object? whatsapp = freezed,Object? email = freezed,Object? city = freezed,Object? state = freezed,Object? isVerified = null,Object? verifiedAt = freezed,Object? createdAt = freezed,}) {
  return _then(AgentProfile(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,fullName: null == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String,agencyName: freezed == agencyName ? _self.agencyName : agencyName // ignore: cast_nullable_to_non_nullable
as String?,bio: freezed == bio ? _self.bio : bio // ignore: cast_nullable_to_non_nullable
as String?,avatarUrl: freezed == avatarUrl ? _self.avatarUrl : avatarUrl // ignore: cast_nullable_to_non_nullable
as String?,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String?,whatsapp: freezed == whatsapp ? _self.whatsapp : whatsapp // ignore: cast_nullable_to_non_nullable
as String?,email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String?,city: freezed == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String?,state: freezed == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as String?,isVerified: null == isVerified ? _self.isVerified : isVerified // ignore: cast_nullable_to_non_nullable
as bool,verifiedAt: freezed == verifiedAt ? _self.verifiedAt : verifiedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [AgentProfile].
extension AgentProfilePatterns on AgentProfile {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AgentProfile value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AgentProfile() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AgentProfile value)  $default,){
final _that = this;
switch (_that) {
case _AgentProfile():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AgentProfile value)?  $default,){
final _that = this;
switch (_that) {
case _AgentProfile() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String fullName,  String? agencyName,  String? bio,  String? avatarUrl,  String? phone,  String? whatsapp,  String? email,  String? city,  String? state,  bool isVerified,  DateTime? verifiedAt,  DateTime? createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AgentProfile() when $default != null:
return $default(_that.id,_that.fullName,_that.agencyName,_that.bio,_that.avatarUrl,_that.phone,_that.whatsapp,_that.email,_that.city,_that.state,_that.isVerified,_that.verifiedAt,_that.createdAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String fullName,  String? agencyName,  String? bio,  String? avatarUrl,  String? phone,  String? whatsapp,  String? email,  String? city,  String? state,  bool isVerified,  DateTime? verifiedAt,  DateTime? createdAt)  $default,) {final _that = this;
switch (_that) {
case _AgentProfile():
return $default(_that.id,_that.fullName,_that.agencyName,_that.bio,_that.avatarUrl,_that.phone,_that.whatsapp,_that.email,_that.city,_that.state,_that.isVerified,_that.verifiedAt,_that.createdAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String fullName,  String? agencyName,  String? bio,  String? avatarUrl,  String? phone,  String? whatsapp,  String? email,  String? city,  String? state,  bool isVerified,  DateTime? verifiedAt,  DateTime? createdAt)?  $default,) {final _that = this;
switch (_that) {
case _AgentProfile() when $default != null:
return $default(_that.id,_that.fullName,_that.agencyName,_that.bio,_that.avatarUrl,_that.phone,_that.whatsapp,_that.email,_that.city,_that.state,_that.isVerified,_that.verifiedAt,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _AgentProfile extends AgentProfile {
  const _AgentProfile({required this.id, required this.fullName, this.agencyName, this.bio, this.avatarUrl, this.phone, this.whatsapp, this.email, this.city, this.state, this.isVerified = false, this.verifiedAt, this.createdAt}): super._();
  factory _AgentProfile.fromJson(Map<String, dynamic> json) => _$AgentProfileFromJson(json);

@override final  String id;
@override final  String fullName;
@override final  String? agencyName;
@override final  String? bio;
@override final  String? avatarUrl;
@override final  String? phone;
@override final  String? whatsapp;
@override final  String? email;
@override final  String? city;
@override final  String? state;
@override@JsonKey() final  bool isVerified;
@override final  DateTime? verifiedAt;
@override final  DateTime? createdAt;

/// Create a copy of AgentProfile
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AgentProfileCopyWith<_AgentProfile> get copyWith => __$AgentProfileCopyWithImpl<_AgentProfile>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AgentProfileToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AgentProfile&&(identical(other.id, id) || other.id == id)&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.agencyName, agencyName) || other.agencyName == agencyName)&&(identical(other.bio, bio) || other.bio == bio)&&(identical(other.avatarUrl, avatarUrl) || other.avatarUrl == avatarUrl)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.whatsapp, whatsapp) || other.whatsapp == whatsapp)&&(identical(other.email, email) || other.email == email)&&(identical(other.city, city) || other.city == city)&&(identical(other.state, state) || other.state == state)&&(identical(other.isVerified, isVerified) || other.isVerified == isVerified)&&(identical(other.verifiedAt, verifiedAt) || other.verifiedAt == verifiedAt)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,fullName,agencyName,bio,avatarUrl,phone,whatsapp,email,city,state,isVerified,verifiedAt,createdAt);
}

@override
String toString() {
    return 'AgentProfile(id: $id, fullName: $fullName, agencyName: $agencyName, bio: $bio, avatarUrl: $avatarUrl, phone: $phone, whatsapp: $whatsapp, email: $email, city: $city, state: $state, isVerified: $isVerified, verifiedAt: $verifiedAt, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$AgentProfileCopyWith<$Res> implements $AgentProfileCopyWith<$Res> {
  factory _$AgentProfileCopyWith(_AgentProfile value, $Res Function(_AgentProfile) _then) = __$AgentProfileCopyWithImpl;
@override @useResult
$Res call({
 String id, String fullName, String? agencyName, String? bio, String? avatarUrl, String? phone, String? whatsapp, String? email, String? city, String? state, bool isVerified, DateTime? verifiedAt, DateTime? createdAt
});




}
/// @nodoc
class __$AgentProfileCopyWithImpl<$Res>
    implements _$AgentProfileCopyWith<$Res> {
  __$AgentProfileCopyWithImpl(this._self, this._then);

  final _AgentProfile _self;
  final $Res Function(_AgentProfile) _then;

/// Create a copy of AgentProfile
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? fullName = null,Object? agencyName = freezed,Object? bio = freezed,Object? avatarUrl = freezed,Object? phone = freezed,Object? whatsapp = freezed,Object? email = freezed,Object? city = freezed,Object? state = freezed,Object? isVerified = null,Object? verifiedAt = freezed,Object? createdAt = freezed,}) {
  return _then(_AgentProfile(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,fullName: null == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String,agencyName: freezed == agencyName ? _self.agencyName : agencyName // ignore: cast_nullable_to_non_nullable
as String?,bio: freezed == bio ? _self.bio : bio // ignore: cast_nullable_to_non_nullable
as String?,avatarUrl: freezed == avatarUrl ? _self.avatarUrl : avatarUrl // ignore: cast_nullable_to_non_nullable
as String?,phone: freezed == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String?,whatsapp: freezed == whatsapp ? _self.whatsapp : whatsapp // ignore: cast_nullable_to_non_nullable
as String?,email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String?,city: freezed == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String?,state: freezed == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as String?,isVerified: null == isVerified ? _self.isVerified : isVerified // ignore: cast_nullable_to_non_nullable
as bool,verifiedAt: freezed == verifiedAt ? _self.verifiedAt : verifiedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
