// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'verification.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SubscriptionPlan {

 String get id; String get name; double get monthlyPrice; int get periodMonths; Currency get currency; String? get description; bool get isActive; int get sortOrder;
/// Create a copy of SubscriptionPlan
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SubscriptionPlanCopyWith<SubscriptionPlan> get copyWith => _$SubscriptionPlanCopyWithImpl<SubscriptionPlan>(this as SubscriptionPlan, _$identity);

  /// Serializes this SubscriptionPlan to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SubscriptionPlan;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SubscriptionPlan&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.monthlyPrice, _this.monthlyPrice) || other.monthlyPrice == _this.monthlyPrice)&&(identical(other.periodMonths, _this.periodMonths) || other.periodMonths == _this.periodMonths)&&(identical(other.currency, _this.currency) || other.currency == _this.currency)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.isActive, _this.isActive) || other.isActive == _this.isActive)&&(identical(other.sortOrder, _this.sortOrder) || other.sortOrder == _this.sortOrder));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SubscriptionPlan;
  return Object.hash(runtimeType,_this.id,_this.name,_this.monthlyPrice,_this.periodMonths,_this.currency,_this.description,_this.isActive,_this.sortOrder);
}

@override
String toString() {
  final _this = this as SubscriptionPlan;
  return 'SubscriptionPlan(id: ${_this.id}, name: ${_this.name}, monthlyPrice: ${_this.monthlyPrice}, periodMonths: ${_this.periodMonths}, currency: ${_this.currency}, description: ${_this.description}, isActive: ${_this.isActive}, sortOrder: ${_this.sortOrder})';
}


}

/// @nodoc
abstract mixin class $SubscriptionPlanCopyWith<$Res>  {
  factory $SubscriptionPlanCopyWith(SubscriptionPlan value, $Res Function(SubscriptionPlan) _then) = _$SubscriptionPlanCopyWithImpl;
@useResult
$Res call({
 String id, String name, double monthlyPrice, int periodMonths, Currency currency, String? description, bool isActive, int sortOrder
});




}
/// @nodoc
class _$SubscriptionPlanCopyWithImpl<$Res>
    implements $SubscriptionPlanCopyWith<$Res> {
  _$SubscriptionPlanCopyWithImpl(this._self, this._then);

  final SubscriptionPlan _self;
  final $Res Function(SubscriptionPlan) _then;

/// Create a copy of SubscriptionPlan
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? monthlyPrice = null,Object? periodMonths = null,Object? currency = null,Object? description = freezed,Object? isActive = null,Object? sortOrder = null,}) {
  return _then(SubscriptionPlan(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,monthlyPrice: null == monthlyPrice ? _self.monthlyPrice : monthlyPrice // ignore: cast_nullable_to_non_nullable
as double,periodMonths: null == periodMonths ? _self.periodMonths : periodMonths // ignore: cast_nullable_to_non_nullable
as int,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as Currency,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,sortOrder: null == sortOrder ? _self.sortOrder : sortOrder // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [SubscriptionPlan].
extension SubscriptionPlanPatterns on SubscriptionPlan {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SubscriptionPlan value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SubscriptionPlan() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SubscriptionPlan value)  $default,){
final _that = this;
switch (_that) {
case _SubscriptionPlan():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SubscriptionPlan value)?  $default,){
final _that = this;
switch (_that) {
case _SubscriptionPlan() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  double monthlyPrice,  int periodMonths,  Currency currency,  String? description,  bool isActive,  int sortOrder)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SubscriptionPlan() when $default != null:
return $default(_that.id,_that.name,_that.monthlyPrice,_that.periodMonths,_that.currency,_that.description,_that.isActive,_that.sortOrder);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  double monthlyPrice,  int periodMonths,  Currency currency,  String? description,  bool isActive,  int sortOrder)  $default,) {final _that = this;
switch (_that) {
case _SubscriptionPlan():
return $default(_that.id,_that.name,_that.monthlyPrice,_that.periodMonths,_that.currency,_that.description,_that.isActive,_that.sortOrder);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  double monthlyPrice,  int periodMonths,  Currency currency,  String? description,  bool isActive,  int sortOrder)?  $default,) {final _that = this;
switch (_that) {
case _SubscriptionPlan() when $default != null:
return $default(_that.id,_that.name,_that.monthlyPrice,_that.periodMonths,_that.currency,_that.description,_that.isActive,_that.sortOrder);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _SubscriptionPlan implements SubscriptionPlan {
  const _SubscriptionPlan({required this.id, required this.name, required this.monthlyPrice, this.periodMonths = 1, this.currency = Currency.ngn, this.description, this.isActive = true, this.sortOrder = 0});
  factory _SubscriptionPlan.fromJson(Map<String, dynamic> json) => _$SubscriptionPlanFromJson(json);

@override final  String id;
@override final  String name;
@override final  double monthlyPrice;
@override@JsonKey() final  int periodMonths;
@override@JsonKey() final  Currency currency;
@override final  String? description;
@override@JsonKey() final  bool isActive;
@override@JsonKey() final  int sortOrder;

/// Create a copy of SubscriptionPlan
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SubscriptionPlanCopyWith<_SubscriptionPlan> get copyWith => __$SubscriptionPlanCopyWithImpl<_SubscriptionPlan>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SubscriptionPlanToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SubscriptionPlan&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.monthlyPrice, monthlyPrice) || other.monthlyPrice == monthlyPrice)&&(identical(other.periodMonths, periodMonths) || other.periodMonths == periodMonths)&&(identical(other.currency, currency) || other.currency == currency)&&(identical(other.description, description) || other.description == description)&&(identical(other.isActive, isActive) || other.isActive == isActive)&&(identical(other.sortOrder, sortOrder) || other.sortOrder == sortOrder));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,monthlyPrice,periodMonths,currency,description,isActive,sortOrder);
}

@override
String toString() {
    return 'SubscriptionPlan(id: $id, name: $name, monthlyPrice: $monthlyPrice, periodMonths: $periodMonths, currency: $currency, description: $description, isActive: $isActive, sortOrder: $sortOrder)';
}


}

/// @nodoc
abstract mixin class _$SubscriptionPlanCopyWith<$Res> implements $SubscriptionPlanCopyWith<$Res> {
  factory _$SubscriptionPlanCopyWith(_SubscriptionPlan value, $Res Function(_SubscriptionPlan) _then) = __$SubscriptionPlanCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, double monthlyPrice, int periodMonths, Currency currency, String? description, bool isActive, int sortOrder
});




}
/// @nodoc
class __$SubscriptionPlanCopyWithImpl<$Res>
    implements _$SubscriptionPlanCopyWith<$Res> {
  __$SubscriptionPlanCopyWithImpl(this._self, this._then);

  final _SubscriptionPlan _self;
  final $Res Function(_SubscriptionPlan) _then;

/// Create a copy of SubscriptionPlan
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? monthlyPrice = null,Object? periodMonths = null,Object? currency = null,Object? description = freezed,Object? isActive = null,Object? sortOrder = null,}) {
  return _then(_SubscriptionPlan(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,monthlyPrice: null == monthlyPrice ? _self.monthlyPrice : monthlyPrice // ignore: cast_nullable_to_non_nullable
as double,periodMonths: null == periodMonths ? _self.periodMonths : periodMonths // ignore: cast_nullable_to_non_nullable
as int,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as Currency,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,sortOrder: null == sortOrder ? _self.sortOrder : sortOrder // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$AgentSubscription {

 String get id; String get agentId; String get planId; SubscriptionStatus get status; DateTime? get currentPeriodStart; DateTime? get currentPeriodEnd; DateTime? get createdAt;
/// Create a copy of AgentSubscription
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AgentSubscriptionCopyWith<AgentSubscription> get copyWith => _$AgentSubscriptionCopyWithImpl<AgentSubscription>(this as AgentSubscription, _$identity);

  /// Serializes this AgentSubscription to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as AgentSubscription;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AgentSubscription&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.agentId, _this.agentId) || other.agentId == _this.agentId)&&(identical(other.planId, _this.planId) || other.planId == _this.planId)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.currentPeriodStart, _this.currentPeriodStart) || other.currentPeriodStart == _this.currentPeriodStart)&&(identical(other.currentPeriodEnd, _this.currentPeriodEnd) || other.currentPeriodEnd == _this.currentPeriodEnd)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as AgentSubscription;
  return Object.hash(runtimeType,_this.id,_this.agentId,_this.planId,_this.status,_this.currentPeriodStart,_this.currentPeriodEnd,_this.createdAt);
}

@override
String toString() {
  final _this = this as AgentSubscription;
  return 'AgentSubscription(id: ${_this.id}, agentId: ${_this.agentId}, planId: ${_this.planId}, status: ${_this.status}, currentPeriodStart: ${_this.currentPeriodStart}, currentPeriodEnd: ${_this.currentPeriodEnd}, createdAt: ${_this.createdAt})';
}


}

/// @nodoc
abstract mixin class $AgentSubscriptionCopyWith<$Res>  {
  factory $AgentSubscriptionCopyWith(AgentSubscription value, $Res Function(AgentSubscription) _then) = _$AgentSubscriptionCopyWithImpl;
@useResult
$Res call({
 String id, String agentId, String planId, SubscriptionStatus status, DateTime? currentPeriodStart, DateTime? currentPeriodEnd, DateTime? createdAt
});




}
/// @nodoc
class _$AgentSubscriptionCopyWithImpl<$Res>
    implements $AgentSubscriptionCopyWith<$Res> {
  _$AgentSubscriptionCopyWithImpl(this._self, this._then);

  final AgentSubscription _self;
  final $Res Function(AgentSubscription) _then;

/// Create a copy of AgentSubscription
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? agentId = null,Object? planId = null,Object? status = null,Object? currentPeriodStart = freezed,Object? currentPeriodEnd = freezed,Object? createdAt = freezed,}) {
  return _then(AgentSubscription(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,agentId: null == agentId ? _self.agentId : agentId // ignore: cast_nullable_to_non_nullable
as String,planId: null == planId ? _self.planId : planId // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as SubscriptionStatus,currentPeriodStart: freezed == currentPeriodStart ? _self.currentPeriodStart : currentPeriodStart // ignore: cast_nullable_to_non_nullable
as DateTime?,currentPeriodEnd: freezed == currentPeriodEnd ? _self.currentPeriodEnd : currentPeriodEnd // ignore: cast_nullable_to_non_nullable
as DateTime?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [AgentSubscription].
extension AgentSubscriptionPatterns on AgentSubscription {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AgentSubscription value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AgentSubscription() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AgentSubscription value)  $default,){
final _that = this;
switch (_that) {
case _AgentSubscription():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AgentSubscription value)?  $default,){
final _that = this;
switch (_that) {
case _AgentSubscription() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String agentId,  String planId,  SubscriptionStatus status,  DateTime? currentPeriodStart,  DateTime? currentPeriodEnd,  DateTime? createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AgentSubscription() when $default != null:
return $default(_that.id,_that.agentId,_that.planId,_that.status,_that.currentPeriodStart,_that.currentPeriodEnd,_that.createdAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String agentId,  String planId,  SubscriptionStatus status,  DateTime? currentPeriodStart,  DateTime? currentPeriodEnd,  DateTime? createdAt)  $default,) {final _that = this;
switch (_that) {
case _AgentSubscription():
return $default(_that.id,_that.agentId,_that.planId,_that.status,_that.currentPeriodStart,_that.currentPeriodEnd,_that.createdAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String agentId,  String planId,  SubscriptionStatus status,  DateTime? currentPeriodStart,  DateTime? currentPeriodEnd,  DateTime? createdAt)?  $default,) {final _that = this;
switch (_that) {
case _AgentSubscription() when $default != null:
return $default(_that.id,_that.agentId,_that.planId,_that.status,_that.currentPeriodStart,_that.currentPeriodEnd,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _AgentSubscription implements AgentSubscription {
  const _AgentSubscription({required this.id, required this.agentId, required this.planId, this.status = SubscriptionStatus.none, this.currentPeriodStart, this.currentPeriodEnd, this.createdAt});
  factory _AgentSubscription.fromJson(Map<String, dynamic> json) => _$AgentSubscriptionFromJson(json);

@override final  String id;
@override final  String agentId;
@override final  String planId;
@override@JsonKey() final  SubscriptionStatus status;
@override final  DateTime? currentPeriodStart;
@override final  DateTime? currentPeriodEnd;
@override final  DateTime? createdAt;

/// Create a copy of AgentSubscription
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AgentSubscriptionCopyWith<_AgentSubscription> get copyWith => __$AgentSubscriptionCopyWithImpl<_AgentSubscription>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AgentSubscriptionToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AgentSubscription&&(identical(other.id, id) || other.id == id)&&(identical(other.agentId, agentId) || other.agentId == agentId)&&(identical(other.planId, planId) || other.planId == planId)&&(identical(other.status, status) || other.status == status)&&(identical(other.currentPeriodStart, currentPeriodStart) || other.currentPeriodStart == currentPeriodStart)&&(identical(other.currentPeriodEnd, currentPeriodEnd) || other.currentPeriodEnd == currentPeriodEnd)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,agentId,planId,status,currentPeriodStart,currentPeriodEnd,createdAt);
}

@override
String toString() {
    return 'AgentSubscription(id: $id, agentId: $agentId, planId: $planId, status: $status, currentPeriodStart: $currentPeriodStart, currentPeriodEnd: $currentPeriodEnd, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$AgentSubscriptionCopyWith<$Res> implements $AgentSubscriptionCopyWith<$Res> {
  factory _$AgentSubscriptionCopyWith(_AgentSubscription value, $Res Function(_AgentSubscription) _then) = __$AgentSubscriptionCopyWithImpl;
@override @useResult
$Res call({
 String id, String agentId, String planId, SubscriptionStatus status, DateTime? currentPeriodStart, DateTime? currentPeriodEnd, DateTime? createdAt
});




}
/// @nodoc
class __$AgentSubscriptionCopyWithImpl<$Res>
    implements _$AgentSubscriptionCopyWith<$Res> {
  __$AgentSubscriptionCopyWithImpl(this._self, this._then);

  final _AgentSubscription _self;
  final $Res Function(_AgentSubscription) _then;

/// Create a copy of AgentSubscription
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? agentId = null,Object? planId = null,Object? status = null,Object? currentPeriodStart = freezed,Object? currentPeriodEnd = freezed,Object? createdAt = freezed,}) {
  return _then(_AgentSubscription(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,agentId: null == agentId ? _self.agentId : agentId // ignore: cast_nullable_to_non_nullable
as String,planId: null == planId ? _self.planId : planId // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as SubscriptionStatus,currentPeriodStart: freezed == currentPeriodStart ? _self.currentPeriodStart : currentPeriodStart // ignore: cast_nullable_to_non_nullable
as DateTime?,currentPeriodEnd: freezed == currentPeriodEnd ? _self.currentPeriodEnd : currentPeriodEnd // ignore: cast_nullable_to_non_nullable
as DateTime?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}


/// @nodoc
mixin _$VerificationDocument {

 String get id; VerificationDocumentType get type; String get fileName; String get storagePath; DateTime get uploadedAt;
/// Create a copy of VerificationDocument
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$VerificationDocumentCopyWith<VerificationDocument> get copyWith => _$VerificationDocumentCopyWithImpl<VerificationDocument>(this as VerificationDocument, _$identity);

  /// Serializes this VerificationDocument to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as VerificationDocument;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is VerificationDocument&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.type, _this.type) || other.type == _this.type)&&(identical(other.fileName, _this.fileName) || other.fileName == _this.fileName)&&(identical(other.storagePath, _this.storagePath) || other.storagePath == _this.storagePath)&&(identical(other.uploadedAt, _this.uploadedAt) || other.uploadedAt == _this.uploadedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as VerificationDocument;
  return Object.hash(runtimeType,_this.id,_this.type,_this.fileName,_this.storagePath,_this.uploadedAt);
}

@override
String toString() {
  final _this = this as VerificationDocument;
  return 'VerificationDocument(id: ${_this.id}, type: ${_this.type}, fileName: ${_this.fileName}, storagePath: ${_this.storagePath}, uploadedAt: ${_this.uploadedAt})';
}


}

/// @nodoc
abstract mixin class $VerificationDocumentCopyWith<$Res>  {
  factory $VerificationDocumentCopyWith(VerificationDocument value, $Res Function(VerificationDocument) _then) = _$VerificationDocumentCopyWithImpl;
@useResult
$Res call({
 String id, VerificationDocumentType type, String fileName, String storagePath, DateTime uploadedAt
});




}
/// @nodoc
class _$VerificationDocumentCopyWithImpl<$Res>
    implements $VerificationDocumentCopyWith<$Res> {
  _$VerificationDocumentCopyWithImpl(this._self, this._then);

  final VerificationDocument _self;
  final $Res Function(VerificationDocument) _then;

/// Create a copy of VerificationDocument
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? type = null,Object? fileName = null,Object? storagePath = null,Object? uploadedAt = null,}) {
  return _then(VerificationDocument(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as VerificationDocumentType,fileName: null == fileName ? _self.fileName : fileName // ignore: cast_nullable_to_non_nullable
as String,storagePath: null == storagePath ? _self.storagePath : storagePath // ignore: cast_nullable_to_non_nullable
as String,uploadedAt: null == uploadedAt ? _self.uploadedAt : uploadedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [VerificationDocument].
extension VerificationDocumentPatterns on VerificationDocument {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _VerificationDocument value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _VerificationDocument() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _VerificationDocument value)  $default,){
final _that = this;
switch (_that) {
case _VerificationDocument():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _VerificationDocument value)?  $default,){
final _that = this;
switch (_that) {
case _VerificationDocument() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  VerificationDocumentType type,  String fileName,  String storagePath,  DateTime uploadedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _VerificationDocument() when $default != null:
return $default(_that.id,_that.type,_that.fileName,_that.storagePath,_that.uploadedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  VerificationDocumentType type,  String fileName,  String storagePath,  DateTime uploadedAt)  $default,) {final _that = this;
switch (_that) {
case _VerificationDocument():
return $default(_that.id,_that.type,_that.fileName,_that.storagePath,_that.uploadedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  VerificationDocumentType type,  String fileName,  String storagePath,  DateTime uploadedAt)?  $default,) {final _that = this;
switch (_that) {
case _VerificationDocument() when $default != null:
return $default(_that.id,_that.type,_that.fileName,_that.storagePath,_that.uploadedAt);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _VerificationDocument implements VerificationDocument {
  const _VerificationDocument({required this.id, required this.type, required this.fileName, required this.storagePath, required this.uploadedAt});
  factory _VerificationDocument.fromJson(Map<String, dynamic> json) => _$VerificationDocumentFromJson(json);

@override final  String id;
@override final  VerificationDocumentType type;
@override final  String fileName;
@override final  String storagePath;
@override final  DateTime uploadedAt;

/// Create a copy of VerificationDocument
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$VerificationDocumentCopyWith<_VerificationDocument> get copyWith => __$VerificationDocumentCopyWithImpl<_VerificationDocument>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$VerificationDocumentToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _VerificationDocument&&(identical(other.id, id) || other.id == id)&&(identical(other.type, type) || other.type == type)&&(identical(other.fileName, fileName) || other.fileName == fileName)&&(identical(other.storagePath, storagePath) || other.storagePath == storagePath)&&(identical(other.uploadedAt, uploadedAt) || other.uploadedAt == uploadedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,type,fileName,storagePath,uploadedAt);
}

@override
String toString() {
    return 'VerificationDocument(id: $id, type: $type, fileName: $fileName, storagePath: $storagePath, uploadedAt: $uploadedAt)';
}


}

/// @nodoc
abstract mixin class _$VerificationDocumentCopyWith<$Res> implements $VerificationDocumentCopyWith<$Res> {
  factory _$VerificationDocumentCopyWith(_VerificationDocument value, $Res Function(_VerificationDocument) _then) = __$VerificationDocumentCopyWithImpl;
@override @useResult
$Res call({
 String id, VerificationDocumentType type, String fileName, String storagePath, DateTime uploadedAt
});




}
/// @nodoc
class __$VerificationDocumentCopyWithImpl<$Res>
    implements _$VerificationDocumentCopyWith<$Res> {
  __$VerificationDocumentCopyWithImpl(this._self, this._then);

  final _VerificationDocument _self;
  final $Res Function(_VerificationDocument) _then;

/// Create a copy of VerificationDocument
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? type = null,Object? fileName = null,Object? storagePath = null,Object? uploadedAt = null,}) {
  return _then(_VerificationDocument(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as VerificationDocumentType,fileName: null == fileName ? _self.fileName : fileName // ignore: cast_nullable_to_non_nullable
as String,storagePath: null == storagePath ? _self.storagePath : storagePath // ignore: cast_nullable_to_non_nullable
as String,uploadedAt: null == uploadedAt ? _self.uploadedAt : uploadedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}


/// @nodoc
mixin _$VerificationApplication {

 String get id; String get agentId; VerificationStatus get status; String? get planId; String get legalName; String? get businessName; String? get cacNumber; IdDocumentKind? get idKind; String get idNumber; String get phone; String get officeAddress; String? get state; String? get city; List<VerificationDocument> get documents; DateTime? get submittedAt; DateTime? get reviewedAt; String? get reviewNote;
/// Create a copy of VerificationApplication
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$VerificationApplicationCopyWith<VerificationApplication> get copyWith => _$VerificationApplicationCopyWithImpl<VerificationApplication>(this as VerificationApplication, _$identity);

  /// Serializes this VerificationApplication to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as VerificationApplication;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is VerificationApplication&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.agentId, _this.agentId) || other.agentId == _this.agentId)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.planId, _this.planId) || other.planId == _this.planId)&&(identical(other.legalName, _this.legalName) || other.legalName == _this.legalName)&&(identical(other.businessName, _this.businessName) || other.businessName == _this.businessName)&&(identical(other.cacNumber, _this.cacNumber) || other.cacNumber == _this.cacNumber)&&(identical(other.idKind, _this.idKind) || other.idKind == _this.idKind)&&(identical(other.idNumber, _this.idNumber) || other.idNumber == _this.idNumber)&&(identical(other.phone, _this.phone) || other.phone == _this.phone)&&(identical(other.officeAddress, _this.officeAddress) || other.officeAddress == _this.officeAddress)&&(identical(other.state, _this.state) || other.state == _this.state)&&(identical(other.city, _this.city) || other.city == _this.city)&&const DeepCollectionEquality().equals(other.documents, _this.documents)&&(identical(other.submittedAt, _this.submittedAt) || other.submittedAt == _this.submittedAt)&&(identical(other.reviewedAt, _this.reviewedAt) || other.reviewedAt == _this.reviewedAt)&&(identical(other.reviewNote, _this.reviewNote) || other.reviewNote == _this.reviewNote));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as VerificationApplication;
  return Object.hash(runtimeType,_this.id,_this.agentId,_this.status,_this.planId,_this.legalName,_this.businessName,_this.cacNumber,_this.idKind,_this.idNumber,_this.phone,_this.officeAddress,_this.state,_this.city,const DeepCollectionEquality().hash(_this.documents),_this.submittedAt,_this.reviewedAt,_this.reviewNote);
}

@override
String toString() {
  final _this = this as VerificationApplication;
  return 'VerificationApplication(id: ${_this.id}, agentId: ${_this.agentId}, status: ${_this.status}, planId: ${_this.planId}, legalName: ${_this.legalName}, businessName: ${_this.businessName}, cacNumber: ${_this.cacNumber}, idKind: ${_this.idKind}, idNumber: ${_this.idNumber}, phone: ${_this.phone}, officeAddress: ${_this.officeAddress}, state: ${_this.state}, city: ${_this.city}, documents: ${_this.documents}, submittedAt: ${_this.submittedAt}, reviewedAt: ${_this.reviewedAt}, reviewNote: ${_this.reviewNote})';
}


}

/// @nodoc
abstract mixin class $VerificationApplicationCopyWith<$Res>  {
  factory $VerificationApplicationCopyWith(VerificationApplication value, $Res Function(VerificationApplication) _then) = _$VerificationApplicationCopyWithImpl;
@useResult
$Res call({
 String id, String agentId, VerificationStatus status, String? planId, String legalName, String? businessName, String? cacNumber, IdDocumentKind? idKind, String idNumber, String phone, String officeAddress, String? state, String? city, List<VerificationDocument> documents, DateTime? submittedAt, DateTime? reviewedAt, String? reviewNote
});




}
/// @nodoc
class _$VerificationApplicationCopyWithImpl<$Res>
    implements $VerificationApplicationCopyWith<$Res> {
  _$VerificationApplicationCopyWithImpl(this._self, this._then);

  final VerificationApplication _self;
  final $Res Function(VerificationApplication) _then;

/// Create a copy of VerificationApplication
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? agentId = null,Object? status = null,Object? planId = freezed,Object? legalName = null,Object? businessName = freezed,Object? cacNumber = freezed,Object? idKind = freezed,Object? idNumber = null,Object? phone = null,Object? officeAddress = null,Object? state = freezed,Object? city = freezed,Object? documents = null,Object? submittedAt = freezed,Object? reviewedAt = freezed,Object? reviewNote = freezed,}) {
  return _then(VerificationApplication(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,agentId: null == agentId ? _self.agentId : agentId // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as VerificationStatus,planId: freezed == planId ? _self.planId : planId // ignore: cast_nullable_to_non_nullable
as String?,legalName: null == legalName ? _self.legalName : legalName // ignore: cast_nullable_to_non_nullable
as String,businessName: freezed == businessName ? _self.businessName : businessName // ignore: cast_nullable_to_non_nullable
as String?,cacNumber: freezed == cacNumber ? _self.cacNumber : cacNumber // ignore: cast_nullable_to_non_nullable
as String?,idKind: freezed == idKind ? _self.idKind : idKind // ignore: cast_nullable_to_non_nullable
as IdDocumentKind?,idNumber: null == idNumber ? _self.idNumber : idNumber // ignore: cast_nullable_to_non_nullable
as String,phone: null == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String,officeAddress: null == officeAddress ? _self.officeAddress : officeAddress // ignore: cast_nullable_to_non_nullable
as String,state: freezed == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as String?,city: freezed == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String?,documents: null == documents ? _self.documents : documents // ignore: cast_nullable_to_non_nullable
as List<VerificationDocument>,submittedAt: freezed == submittedAt ? _self.submittedAt : submittedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,reviewedAt: freezed == reviewedAt ? _self.reviewedAt : reviewedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,reviewNote: freezed == reviewNote ? _self.reviewNote : reviewNote // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [VerificationApplication].
extension VerificationApplicationPatterns on VerificationApplication {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _VerificationApplication value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _VerificationApplication() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _VerificationApplication value)  $default,){
final _that = this;
switch (_that) {
case _VerificationApplication():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _VerificationApplication value)?  $default,){
final _that = this;
switch (_that) {
case _VerificationApplication() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String agentId,  VerificationStatus status,  String? planId,  String legalName,  String? businessName,  String? cacNumber,  IdDocumentKind? idKind,  String idNumber,  String phone,  String officeAddress,  String? state,  String? city,  List<VerificationDocument> documents,  DateTime? submittedAt,  DateTime? reviewedAt,  String? reviewNote)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _VerificationApplication() when $default != null:
return $default(_that.id,_that.agentId,_that.status,_that.planId,_that.legalName,_that.businessName,_that.cacNumber,_that.idKind,_that.idNumber,_that.phone,_that.officeAddress,_that.state,_that.city,_that.documents,_that.submittedAt,_that.reviewedAt,_that.reviewNote);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String agentId,  VerificationStatus status,  String? planId,  String legalName,  String? businessName,  String? cacNumber,  IdDocumentKind? idKind,  String idNumber,  String phone,  String officeAddress,  String? state,  String? city,  List<VerificationDocument> documents,  DateTime? submittedAt,  DateTime? reviewedAt,  String? reviewNote)  $default,) {final _that = this;
switch (_that) {
case _VerificationApplication():
return $default(_that.id,_that.agentId,_that.status,_that.planId,_that.legalName,_that.businessName,_that.cacNumber,_that.idKind,_that.idNumber,_that.phone,_that.officeAddress,_that.state,_that.city,_that.documents,_that.submittedAt,_that.reviewedAt,_that.reviewNote);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String agentId,  VerificationStatus status,  String? planId,  String legalName,  String? businessName,  String? cacNumber,  IdDocumentKind? idKind,  String idNumber,  String phone,  String officeAddress,  String? state,  String? city,  List<VerificationDocument> documents,  DateTime? submittedAt,  DateTime? reviewedAt,  String? reviewNote)?  $default,) {final _that = this;
switch (_that) {
case _VerificationApplication() when $default != null:
return $default(_that.id,_that.agentId,_that.status,_that.planId,_that.legalName,_that.businessName,_that.cacNumber,_that.idKind,_that.idNumber,_that.phone,_that.officeAddress,_that.state,_that.city,_that.documents,_that.submittedAt,_that.reviewedAt,_that.reviewNote);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
class _VerificationApplication extends VerificationApplication {
  const _VerificationApplication({required this.id, required this.agentId, this.status = VerificationStatus.draft, this.planId, this.legalName = '', this.businessName, this.cacNumber, this.idKind, this.idNumber = '', this.phone = '', this.officeAddress = '', this.state, this.city,  List<VerificationDocument> documents = const <VerificationDocument>[], this.submittedAt, this.reviewedAt, this.reviewNote}): _documents = documents,super._();
  factory _VerificationApplication.fromJson(Map<String, dynamic> json) => _$VerificationApplicationFromJson(json);

@override final  String id;
@override final  String agentId;
@override@JsonKey() final  VerificationStatus status;
@override final  String? planId;
@override@JsonKey() final  String legalName;
@override final  String? businessName;
@override final  String? cacNumber;
@override final  IdDocumentKind? idKind;
@override@JsonKey() final  String idNumber;
@override@JsonKey() final  String phone;
@override@JsonKey() final  String officeAddress;
@override final  String? state;
@override final  String? city;
 final  List<VerificationDocument> _documents;
@override@JsonKey() List<VerificationDocument> get documents {
  if (_documents is EqualUnmodifiableListView) return _documents;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_documents);
}

@override final  DateTime? submittedAt;
@override final  DateTime? reviewedAt;
@override final  String? reviewNote;

/// Create a copy of VerificationApplication
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$VerificationApplicationCopyWith<_VerificationApplication> get copyWith => __$VerificationApplicationCopyWithImpl<_VerificationApplication>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$VerificationApplicationToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _VerificationApplication&&(identical(other.id, id) || other.id == id)&&(identical(other.agentId, agentId) || other.agentId == agentId)&&(identical(other.status, status) || other.status == status)&&(identical(other.planId, planId) || other.planId == planId)&&(identical(other.legalName, legalName) || other.legalName == legalName)&&(identical(other.businessName, businessName) || other.businessName == businessName)&&(identical(other.cacNumber, cacNumber) || other.cacNumber == cacNumber)&&(identical(other.idKind, idKind) || other.idKind == idKind)&&(identical(other.idNumber, idNumber) || other.idNumber == idNumber)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.officeAddress, officeAddress) || other.officeAddress == officeAddress)&&(identical(other.state, state) || other.state == state)&&(identical(other.city, city) || other.city == city)&&const DeepCollectionEquality().equals(other.documents, _documents)&&(identical(other.submittedAt, submittedAt) || other.submittedAt == submittedAt)&&(identical(other.reviewedAt, reviewedAt) || other.reviewedAt == reviewedAt)&&(identical(other.reviewNote, reviewNote) || other.reviewNote == reviewNote));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,agentId,status,planId,legalName,businessName,cacNumber,idKind,idNumber,phone,officeAddress,state,city,const DeepCollectionEquality().hash(_documents),submittedAt,reviewedAt,reviewNote);
}

@override
String toString() {
    return 'VerificationApplication(id: $id, agentId: $agentId, status: $status, planId: $planId, legalName: $legalName, businessName: $businessName, cacNumber: $cacNumber, idKind: $idKind, idNumber: $idNumber, phone: $phone, officeAddress: $officeAddress, state: $state, city: $city, documents: $documents, submittedAt: $submittedAt, reviewedAt: $reviewedAt, reviewNote: $reviewNote)';
}


}

/// @nodoc
abstract mixin class _$VerificationApplicationCopyWith<$Res> implements $VerificationApplicationCopyWith<$Res> {
  factory _$VerificationApplicationCopyWith(_VerificationApplication value, $Res Function(_VerificationApplication) _then) = __$VerificationApplicationCopyWithImpl;
@override @useResult
$Res call({
 String id, String agentId, VerificationStatus status, String? planId, String legalName, String? businessName, String? cacNumber, IdDocumentKind? idKind, String idNumber, String phone, String officeAddress, String? state, String? city, List<VerificationDocument> documents, DateTime? submittedAt, DateTime? reviewedAt, String? reviewNote
});




}
/// @nodoc
class __$VerificationApplicationCopyWithImpl<$Res>
    implements _$VerificationApplicationCopyWith<$Res> {
  __$VerificationApplicationCopyWithImpl(this._self, this._then);

  final _VerificationApplication _self;
  final $Res Function(_VerificationApplication) _then;

/// Create a copy of VerificationApplication
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? agentId = null,Object? status = null,Object? planId = freezed,Object? legalName = null,Object? businessName = freezed,Object? cacNumber = freezed,Object? idKind = freezed,Object? idNumber = null,Object? phone = null,Object? officeAddress = null,Object? state = freezed,Object? city = freezed,Object? documents = null,Object? submittedAt = freezed,Object? reviewedAt = freezed,Object? reviewNote = freezed,}) {
  return _then(_VerificationApplication(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,agentId: null == agentId ? _self.agentId : agentId // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as VerificationStatus,planId: freezed == planId ? _self.planId : planId // ignore: cast_nullable_to_non_nullable
as String?,legalName: null == legalName ? _self.legalName : legalName // ignore: cast_nullable_to_non_nullable
as String,businessName: freezed == businessName ? _self.businessName : businessName // ignore: cast_nullable_to_non_nullable
as String?,cacNumber: freezed == cacNumber ? _self.cacNumber : cacNumber // ignore: cast_nullable_to_non_nullable
as String?,idKind: freezed == idKind ? _self.idKind : idKind // ignore: cast_nullable_to_non_nullable
as IdDocumentKind?,idNumber: null == idNumber ? _self.idNumber : idNumber // ignore: cast_nullable_to_non_nullable
as String,phone: null == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String,officeAddress: null == officeAddress ? _self.officeAddress : officeAddress // ignore: cast_nullable_to_non_nullable
as String,state: freezed == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as String?,city: freezed == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String?,documents: null == documents ? _self._documents : documents // ignore: cast_nullable_to_non_nullable
as List<VerificationDocument>,submittedAt: freezed == submittedAt ? _self.submittedAt : submittedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,reviewedAt: freezed == reviewedAt ? _self.reviewedAt : reviewedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,reviewNote: freezed == reviewNote ? _self.reviewNote : reviewNote // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
