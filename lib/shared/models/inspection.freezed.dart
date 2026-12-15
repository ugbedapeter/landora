// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'inspection.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$InspectionRequest {

 String get id; String get propertyId; String get agentId; String get customerId; String get customerName; DateTime get scheduledFor; DateTime get createdAt; InspectionStatus get status; String? get customerPhone; String? get note; String? get propertyTitle; DateTime? get proposedFor; String? get responseNote; DateTime? get updatedAt;
/// Create a copy of InspectionRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InspectionRequestCopyWith<InspectionRequest> get copyWith => _$InspectionRequestCopyWithImpl<InspectionRequest>(this as InspectionRequest, _$identity);

  /// Serializes this InspectionRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as InspectionRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is InspectionRequest&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.propertyId, _this.propertyId) || other.propertyId == _this.propertyId)&&(identical(other.agentId, _this.agentId) || other.agentId == _this.agentId)&&(identical(other.customerId, _this.customerId) || other.customerId == _this.customerId)&&(identical(other.customerName, _this.customerName) || other.customerName == _this.customerName)&&(identical(other.scheduledFor, _this.scheduledFor) || other.scheduledFor == _this.scheduledFor)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.customerPhone, _this.customerPhone) || other.customerPhone == _this.customerPhone)&&(identical(other.note, _this.note) || other.note == _this.note)&&(identical(other.propertyTitle, _this.propertyTitle) || other.propertyTitle == _this.propertyTitle)&&(identical(other.proposedFor, _this.proposedFor) || other.proposedFor == _this.proposedFor)&&(identical(other.responseNote, _this.responseNote) || other.responseNote == _this.responseNote)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as InspectionRequest;
  return Object.hash(runtimeType,_this.id,_this.propertyId,_this.agentId,_this.customerId,_this.customerName,_this.scheduledFor,_this.createdAt,_this.status,_this.customerPhone,_this.note,_this.propertyTitle,_this.proposedFor,_this.responseNote,_this.updatedAt);
}

@override
String toString() {
  final _this = this as InspectionRequest;
  return 'InspectionRequest(id: ${_this.id}, propertyId: ${_this.propertyId}, agentId: ${_this.agentId}, customerId: ${_this.customerId}, customerName: ${_this.customerName}, scheduledFor: ${_this.scheduledFor}, createdAt: ${_this.createdAt}, status: ${_this.status}, customerPhone: ${_this.customerPhone}, note: ${_this.note}, propertyTitle: ${_this.propertyTitle}, proposedFor: ${_this.proposedFor}, responseNote: ${_this.responseNote}, updatedAt: ${_this.updatedAt})';
}


}

/// @nodoc
abstract mixin class $InspectionRequestCopyWith<$Res>  {
  factory $InspectionRequestCopyWith(InspectionRequest value, $Res Function(InspectionRequest) _then) = _$InspectionRequestCopyWithImpl;
@useResult
$Res call({
 String id, String propertyId, String agentId, String customerId, String customerName, DateTime scheduledFor, DateTime createdAt, InspectionStatus status, String? customerPhone, String? note, String? propertyTitle, DateTime? proposedFor, String? responseNote, DateTime? updatedAt
});




}
/// @nodoc
class _$InspectionRequestCopyWithImpl<$Res>
    implements $InspectionRequestCopyWith<$Res> {
  _$InspectionRequestCopyWithImpl(this._self, this._then);

  final InspectionRequest _self;
  final $Res Function(InspectionRequest) _then;

/// Create a copy of InspectionRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? propertyId = null,Object? agentId = null,Object? customerId = null,Object? customerName = null,Object? scheduledFor = null,Object? createdAt = null,Object? status = null,Object? customerPhone = freezed,Object? note = freezed,Object? propertyTitle = freezed,Object? proposedFor = freezed,Object? responseNote = freezed,Object? updatedAt = freezed,}) {
  return _then(InspectionRequest(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,propertyId: null == propertyId ? _self.propertyId : propertyId // ignore: cast_nullable_to_non_nullable
as String,agentId: null == agentId ? _self.agentId : agentId // ignore: cast_nullable_to_non_nullable
as String,customerId: null == customerId ? _self.customerId : customerId // ignore: cast_nullable_to_non_nullable
as String,customerName: null == customerName ? _self.customerName : customerName // ignore: cast_nullable_to_non_nullable
as String,scheduledFor: null == scheduledFor ? _self.scheduledFor : scheduledFor // ignore: cast_nullable_to_non_nullable
as DateTime,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as InspectionStatus,customerPhone: freezed == customerPhone ? _self.customerPhone : customerPhone // ignore: cast_nullable_to_non_nullable
as String?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,propertyTitle: freezed == propertyTitle ? _self.propertyTitle : propertyTitle // ignore: cast_nullable_to_non_nullable
as String?,proposedFor: freezed == proposedFor ? _self.proposedFor : proposedFor // ignore: cast_nullable_to_non_nullable
as DateTime?,responseNote: freezed == responseNote ? _self.responseNote : responseNote // ignore: cast_nullable_to_non_nullable
as String?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [InspectionRequest].
extension InspectionRequestPatterns on InspectionRequest {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _InspectionRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _InspectionRequest() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _InspectionRequest value)  $default,){
final _that = this;
switch (_that) {
case _InspectionRequest():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _InspectionRequest value)?  $default,){
final _that = this;
switch (_that) {
case _InspectionRequest() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String propertyId,  String agentId,  String customerId,  String customerName,  DateTime scheduledFor,  DateTime createdAt,  InspectionStatus status,  String? customerPhone,  String? note,  String? propertyTitle,  DateTime? proposedFor,  String? responseNote,  DateTime? updatedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _InspectionRequest() when $default != null:
return $default(_that.id,_that.propertyId,_that.agentId,_that.customerId,_that.customerName,_that.scheduledFor,_that.createdAt,_that.status,_that.customerPhone,_that.note,_that.propertyTitle,_that.proposedFor,_that.responseNote,_that.updatedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String propertyId,  String agentId,  String customerId,  String customerName,  DateTime scheduledFor,  DateTime createdAt,  InspectionStatus status,  String? customerPhone,  String? note,  String? propertyTitle,  DateTime? proposedFor,  String? responseNote,  DateTime? updatedAt)  $default,) {final _that = this;
switch (_that) {
case _InspectionRequest():
return $default(_that.id,_that.propertyId,_that.agentId,_that.customerId,_that.customerName,_that.scheduledFor,_that.createdAt,_that.status,_that.customerPhone,_that.note,_that.propertyTitle,_that.proposedFor,_that.responseNote,_that.updatedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String propertyId,  String agentId,  String customerId,  String customerName,  DateTime scheduledFor,  DateTime createdAt,  InspectionStatus status,  String? customerPhone,  String? note,  String? propertyTitle,  DateTime? proposedFor,  String? responseNote,  DateTime? updatedAt)?  $default,) {final _that = this;
switch (_that) {
case _InspectionRequest() when $default != null:
return $default(_that.id,_that.propertyId,_that.agentId,_that.customerId,_that.customerName,_that.scheduledFor,_that.createdAt,_that.status,_that.customerPhone,_that.note,_that.propertyTitle,_that.proposedFor,_that.responseNote,_that.updatedAt);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _InspectionRequest extends InspectionRequest {
  const _InspectionRequest({required this.id, required this.propertyId, required this.agentId, required this.customerId, required this.customerName, required this.scheduledFor, required this.createdAt, this.status = InspectionStatus.pending, this.customerPhone, this.note, this.propertyTitle, this.proposedFor, this.responseNote, this.updatedAt}): super._();
  factory _InspectionRequest.fromJson(Map<String, dynamic> json) => _$InspectionRequestFromJson(json);

@override final  String id;
@override final  String propertyId;
@override final  String agentId;
@override final  String customerId;
@override final  String customerName;
@override final  DateTime scheduledFor;
@override final  DateTime createdAt;
@override@JsonKey() final  InspectionStatus status;
@override final  String? customerPhone;
@override final  String? note;
@override final  String? propertyTitle;
@override final  DateTime? proposedFor;
@override final  String? responseNote;
@override final  DateTime? updatedAt;

/// Create a copy of InspectionRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$InspectionRequestCopyWith<_InspectionRequest> get copyWith => __$InspectionRequestCopyWithImpl<_InspectionRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$InspectionRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _InspectionRequest&&(identical(other.id, id) || other.id == id)&&(identical(other.propertyId, propertyId) || other.propertyId == propertyId)&&(identical(other.agentId, agentId) || other.agentId == agentId)&&(identical(other.customerId, customerId) || other.customerId == customerId)&&(identical(other.customerName, customerName) || other.customerName == customerName)&&(identical(other.scheduledFor, scheduledFor) || other.scheduledFor == scheduledFor)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.status, status) || other.status == status)&&(identical(other.customerPhone, customerPhone) || other.customerPhone == customerPhone)&&(identical(other.note, note) || other.note == note)&&(identical(other.propertyTitle, propertyTitle) || other.propertyTitle == propertyTitle)&&(identical(other.proposedFor, proposedFor) || other.proposedFor == proposedFor)&&(identical(other.responseNote, responseNote) || other.responseNote == responseNote)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,propertyId,agentId,customerId,customerName,scheduledFor,createdAt,status,customerPhone,note,propertyTitle,proposedFor,responseNote,updatedAt);
}

@override
String toString() {
    return 'InspectionRequest(id: $id, propertyId: $propertyId, agentId: $agentId, customerId: $customerId, customerName: $customerName, scheduledFor: $scheduledFor, createdAt: $createdAt, status: $status, customerPhone: $customerPhone, note: $note, propertyTitle: $propertyTitle, proposedFor: $proposedFor, responseNote: $responseNote, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class _$InspectionRequestCopyWith<$Res> implements $InspectionRequestCopyWith<$Res> {
  factory _$InspectionRequestCopyWith(_InspectionRequest value, $Res Function(_InspectionRequest) _then) = __$InspectionRequestCopyWithImpl;
@override @useResult
$Res call({
 String id, String propertyId, String agentId, String customerId, String customerName, DateTime scheduledFor, DateTime createdAt, InspectionStatus status, String? customerPhone, String? note, String? propertyTitle, DateTime? proposedFor, String? responseNote, DateTime? updatedAt
});




}
/// @nodoc
class __$InspectionRequestCopyWithImpl<$Res>
    implements _$InspectionRequestCopyWith<$Res> {
  __$InspectionRequestCopyWithImpl(this._self, this._then);

  final _InspectionRequest _self;
  final $Res Function(_InspectionRequest) _then;

/// Create a copy of InspectionRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? propertyId = null,Object? agentId = null,Object? customerId = null,Object? customerName = null,Object? scheduledFor = null,Object? createdAt = null,Object? status = null,Object? customerPhone = freezed,Object? note = freezed,Object? propertyTitle = freezed,Object? proposedFor = freezed,Object? responseNote = freezed,Object? updatedAt = freezed,}) {
  return _then(_InspectionRequest(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,propertyId: null == propertyId ? _self.propertyId : propertyId // ignore: cast_nullable_to_non_nullable
as String,agentId: null == agentId ? _self.agentId : agentId // ignore: cast_nullable_to_non_nullable
as String,customerId: null == customerId ? _self.customerId : customerId // ignore: cast_nullable_to_non_nullable
as String,customerName: null == customerName ? _self.customerName : customerName // ignore: cast_nullable_to_non_nullable
as String,scheduledFor: null == scheduledFor ? _self.scheduledFor : scheduledFor // ignore: cast_nullable_to_non_nullable
as DateTime,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as InspectionStatus,customerPhone: freezed == customerPhone ? _self.customerPhone : customerPhone // ignore: cast_nullable_to_non_nullable
as String?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,propertyTitle: freezed == propertyTitle ? _self.propertyTitle : propertyTitle // ignore: cast_nullable_to_non_nullable
as String?,proposedFor: freezed == proposedFor ? _self.proposedFor : proposedFor // ignore: cast_nullable_to_non_nullable
as DateTime?,responseNote: freezed == responseNote ? _self.responseNote : responseNote // ignore: cast_nullable_to_non_nullable
as String?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
