// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'messaging.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Conversation {

 String get id; String get customerId; String get agentId; String get customerName; String get agentName; DateTime get createdAt; String? get agentAvatarUrl; String? get propertyId; String? get propertyTitle; String? get propertyImageUrl; String? get lastMessage; DateTime? get lastMessageAt; String? get lastSenderId;/// Messages the viewer hasn't read yet.
 int get unreadCount;
/// Create a copy of Conversation
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ConversationCopyWith<Conversation> get copyWith => _$ConversationCopyWithImpl<Conversation>(this as Conversation, _$identity);

  /// Serializes this Conversation to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Conversation;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Conversation&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.customerId, _this.customerId) || other.customerId == _this.customerId)&&(identical(other.agentId, _this.agentId) || other.agentId == _this.agentId)&&(identical(other.customerName, _this.customerName) || other.customerName == _this.customerName)&&(identical(other.agentName, _this.agentName) || other.agentName == _this.agentName)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.agentAvatarUrl, _this.agentAvatarUrl) || other.agentAvatarUrl == _this.agentAvatarUrl)&&(identical(other.propertyId, _this.propertyId) || other.propertyId == _this.propertyId)&&(identical(other.propertyTitle, _this.propertyTitle) || other.propertyTitle == _this.propertyTitle)&&(identical(other.propertyImageUrl, _this.propertyImageUrl) || other.propertyImageUrl == _this.propertyImageUrl)&&(identical(other.lastMessage, _this.lastMessage) || other.lastMessage == _this.lastMessage)&&(identical(other.lastMessageAt, _this.lastMessageAt) || other.lastMessageAt == _this.lastMessageAt)&&(identical(other.lastSenderId, _this.lastSenderId) || other.lastSenderId == _this.lastSenderId)&&(identical(other.unreadCount, _this.unreadCount) || other.unreadCount == _this.unreadCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Conversation;
  return Object.hash(runtimeType,_this.id,_this.customerId,_this.agentId,_this.customerName,_this.agentName,_this.createdAt,_this.agentAvatarUrl,_this.propertyId,_this.propertyTitle,_this.propertyImageUrl,_this.lastMessage,_this.lastMessageAt,_this.lastSenderId,_this.unreadCount);
}

@override
String toString() {
  final _this = this as Conversation;
  return 'Conversation(id: ${_this.id}, customerId: ${_this.customerId}, agentId: ${_this.agentId}, customerName: ${_this.customerName}, agentName: ${_this.agentName}, createdAt: ${_this.createdAt}, agentAvatarUrl: ${_this.agentAvatarUrl}, propertyId: ${_this.propertyId}, propertyTitle: ${_this.propertyTitle}, propertyImageUrl: ${_this.propertyImageUrl}, lastMessage: ${_this.lastMessage}, lastMessageAt: ${_this.lastMessageAt}, lastSenderId: ${_this.lastSenderId}, unreadCount: ${_this.unreadCount})';
}


}

/// @nodoc
abstract mixin class $ConversationCopyWith<$Res>  {
  factory $ConversationCopyWith(Conversation value, $Res Function(Conversation) _then) = _$ConversationCopyWithImpl;
@useResult
$Res call({
 String id, String customerId, String agentId, String customerName, String agentName, DateTime createdAt, String? agentAvatarUrl, String? propertyId, String? propertyTitle, String? propertyImageUrl, String? lastMessage, DateTime? lastMessageAt, String? lastSenderId, int unreadCount
});




}
/// @nodoc
class _$ConversationCopyWithImpl<$Res>
    implements $ConversationCopyWith<$Res> {
  _$ConversationCopyWithImpl(this._self, this._then);

  final Conversation _self;
  final $Res Function(Conversation) _then;

/// Create a copy of Conversation
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? customerId = null,Object? agentId = null,Object? customerName = null,Object? agentName = null,Object? createdAt = null,Object? agentAvatarUrl = freezed,Object? propertyId = freezed,Object? propertyTitle = freezed,Object? propertyImageUrl = freezed,Object? lastMessage = freezed,Object? lastMessageAt = freezed,Object? lastSenderId = freezed,Object? unreadCount = null,}) {
  return _then(Conversation(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,customerId: null == customerId ? _self.customerId : customerId // ignore: cast_nullable_to_non_nullable
as String,agentId: null == agentId ? _self.agentId : agentId // ignore: cast_nullable_to_non_nullable
as String,customerName: null == customerName ? _self.customerName : customerName // ignore: cast_nullable_to_non_nullable
as String,agentName: null == agentName ? _self.agentName : agentName // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,agentAvatarUrl: freezed == agentAvatarUrl ? _self.agentAvatarUrl : agentAvatarUrl // ignore: cast_nullable_to_non_nullable
as String?,propertyId: freezed == propertyId ? _self.propertyId : propertyId // ignore: cast_nullable_to_non_nullable
as String?,propertyTitle: freezed == propertyTitle ? _self.propertyTitle : propertyTitle // ignore: cast_nullable_to_non_nullable
as String?,propertyImageUrl: freezed == propertyImageUrl ? _self.propertyImageUrl : propertyImageUrl // ignore: cast_nullable_to_non_nullable
as String?,lastMessage: freezed == lastMessage ? _self.lastMessage : lastMessage // ignore: cast_nullable_to_non_nullable
as String?,lastMessageAt: freezed == lastMessageAt ? _self.lastMessageAt : lastMessageAt // ignore: cast_nullable_to_non_nullable
as DateTime?,lastSenderId: freezed == lastSenderId ? _self.lastSenderId : lastSenderId // ignore: cast_nullable_to_non_nullable
as String?,unreadCount: null == unreadCount ? _self.unreadCount : unreadCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [Conversation].
extension ConversationPatterns on Conversation {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Conversation value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Conversation() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Conversation value)  $default,){
final _that = this;
switch (_that) {
case _Conversation():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Conversation value)?  $default,){
final _that = this;
switch (_that) {
case _Conversation() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String customerId,  String agentId,  String customerName,  String agentName,  DateTime createdAt,  String? agentAvatarUrl,  String? propertyId,  String? propertyTitle,  String? propertyImageUrl,  String? lastMessage,  DateTime? lastMessageAt,  String? lastSenderId,  int unreadCount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Conversation() when $default != null:
return $default(_that.id,_that.customerId,_that.agentId,_that.customerName,_that.agentName,_that.createdAt,_that.agentAvatarUrl,_that.propertyId,_that.propertyTitle,_that.propertyImageUrl,_that.lastMessage,_that.lastMessageAt,_that.lastSenderId,_that.unreadCount);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String customerId,  String agentId,  String customerName,  String agentName,  DateTime createdAt,  String? agentAvatarUrl,  String? propertyId,  String? propertyTitle,  String? propertyImageUrl,  String? lastMessage,  DateTime? lastMessageAt,  String? lastSenderId,  int unreadCount)  $default,) {final _that = this;
switch (_that) {
case _Conversation():
return $default(_that.id,_that.customerId,_that.agentId,_that.customerName,_that.agentName,_that.createdAt,_that.agentAvatarUrl,_that.propertyId,_that.propertyTitle,_that.propertyImageUrl,_that.lastMessage,_that.lastMessageAt,_that.lastSenderId,_that.unreadCount);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String customerId,  String agentId,  String customerName,  String agentName,  DateTime createdAt,  String? agentAvatarUrl,  String? propertyId,  String? propertyTitle,  String? propertyImageUrl,  String? lastMessage,  DateTime? lastMessageAt,  String? lastSenderId,  int unreadCount)?  $default,) {final _that = this;
switch (_that) {
case _Conversation() when $default != null:
return $default(_that.id,_that.customerId,_that.agentId,_that.customerName,_that.agentName,_that.createdAt,_that.agentAvatarUrl,_that.propertyId,_that.propertyTitle,_that.propertyImageUrl,_that.lastMessage,_that.lastMessageAt,_that.lastSenderId,_that.unreadCount);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _Conversation extends Conversation {
  const _Conversation({required this.id, required this.customerId, required this.agentId, required this.customerName, required this.agentName, required this.createdAt, this.agentAvatarUrl, this.propertyId, this.propertyTitle, this.propertyImageUrl, this.lastMessage, this.lastMessageAt, this.lastSenderId, this.unreadCount = 0}): super._();
  factory _Conversation.fromJson(Map<String, dynamic> json) => _$ConversationFromJson(json);

@override final  String id;
@override final  String customerId;
@override final  String agentId;
@override final  String customerName;
@override final  String agentName;
@override final  DateTime createdAt;
@override final  String? agentAvatarUrl;
@override final  String? propertyId;
@override final  String? propertyTitle;
@override final  String? propertyImageUrl;
@override final  String? lastMessage;
@override final  DateTime? lastMessageAt;
@override final  String? lastSenderId;
/// Messages the viewer hasn't read yet.
@override@JsonKey() final  int unreadCount;

/// Create a copy of Conversation
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ConversationCopyWith<_Conversation> get copyWith => __$ConversationCopyWithImpl<_Conversation>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ConversationToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Conversation&&(identical(other.id, id) || other.id == id)&&(identical(other.customerId, customerId) || other.customerId == customerId)&&(identical(other.agentId, agentId) || other.agentId == agentId)&&(identical(other.customerName, customerName) || other.customerName == customerName)&&(identical(other.agentName, agentName) || other.agentName == agentName)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.agentAvatarUrl, agentAvatarUrl) || other.agentAvatarUrl == agentAvatarUrl)&&(identical(other.propertyId, propertyId) || other.propertyId == propertyId)&&(identical(other.propertyTitle, propertyTitle) || other.propertyTitle == propertyTitle)&&(identical(other.propertyImageUrl, propertyImageUrl) || other.propertyImageUrl == propertyImageUrl)&&(identical(other.lastMessage, lastMessage) || other.lastMessage == lastMessage)&&(identical(other.lastMessageAt, lastMessageAt) || other.lastMessageAt == lastMessageAt)&&(identical(other.lastSenderId, lastSenderId) || other.lastSenderId == lastSenderId)&&(identical(other.unreadCount, unreadCount) || other.unreadCount == unreadCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,customerId,agentId,customerName,agentName,createdAt,agentAvatarUrl,propertyId,propertyTitle,propertyImageUrl,lastMessage,lastMessageAt,lastSenderId,unreadCount);
}

@override
String toString() {
    return 'Conversation(id: $id, customerId: $customerId, agentId: $agentId, customerName: $customerName, agentName: $agentName, createdAt: $createdAt, agentAvatarUrl: $agentAvatarUrl, propertyId: $propertyId, propertyTitle: $propertyTitle, propertyImageUrl: $propertyImageUrl, lastMessage: $lastMessage, lastMessageAt: $lastMessageAt, lastSenderId: $lastSenderId, unreadCount: $unreadCount)';
}


}

/// @nodoc
abstract mixin class _$ConversationCopyWith<$Res> implements $ConversationCopyWith<$Res> {
  factory _$ConversationCopyWith(_Conversation value, $Res Function(_Conversation) _then) = __$ConversationCopyWithImpl;
@override @useResult
$Res call({
 String id, String customerId, String agentId, String customerName, String agentName, DateTime createdAt, String? agentAvatarUrl, String? propertyId, String? propertyTitle, String? propertyImageUrl, String? lastMessage, DateTime? lastMessageAt, String? lastSenderId, int unreadCount
});




}
/// @nodoc
class __$ConversationCopyWithImpl<$Res>
    implements _$ConversationCopyWith<$Res> {
  __$ConversationCopyWithImpl(this._self, this._then);

  final _Conversation _self;
  final $Res Function(_Conversation) _then;

/// Create a copy of Conversation
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? customerId = null,Object? agentId = null,Object? customerName = null,Object? agentName = null,Object? createdAt = null,Object? agentAvatarUrl = freezed,Object? propertyId = freezed,Object? propertyTitle = freezed,Object? propertyImageUrl = freezed,Object? lastMessage = freezed,Object? lastMessageAt = freezed,Object? lastSenderId = freezed,Object? unreadCount = null,}) {
  return _then(_Conversation(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,customerId: null == customerId ? _self.customerId : customerId // ignore: cast_nullable_to_non_nullable
as String,agentId: null == agentId ? _self.agentId : agentId // ignore: cast_nullable_to_non_nullable
as String,customerName: null == customerName ? _self.customerName : customerName // ignore: cast_nullable_to_non_nullable
as String,agentName: null == agentName ? _self.agentName : agentName // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,agentAvatarUrl: freezed == agentAvatarUrl ? _self.agentAvatarUrl : agentAvatarUrl // ignore: cast_nullable_to_non_nullable
as String?,propertyId: freezed == propertyId ? _self.propertyId : propertyId // ignore: cast_nullable_to_non_nullable
as String?,propertyTitle: freezed == propertyTitle ? _self.propertyTitle : propertyTitle // ignore: cast_nullable_to_non_nullable
as String?,propertyImageUrl: freezed == propertyImageUrl ? _self.propertyImageUrl : propertyImageUrl // ignore: cast_nullable_to_non_nullable
as String?,lastMessage: freezed == lastMessage ? _self.lastMessage : lastMessage // ignore: cast_nullable_to_non_nullable
as String?,lastMessageAt: freezed == lastMessageAt ? _self.lastMessageAt : lastMessageAt // ignore: cast_nullable_to_non_nullable
as DateTime?,lastSenderId: freezed == lastSenderId ? _self.lastSenderId : lastSenderId // ignore: cast_nullable_to_non_nullable
as String?,unreadCount: null == unreadCount ? _self.unreadCount : unreadCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$ChatMessage {

 String get id; String get conversationId; String get senderId; String get body; DateTime get createdAt; DateTime? get readAt;/// Storage path of an attached photo (private `chat-attachments`
/// bucket). The body may be empty when a photo is attached.
 String? get imagePath;/// Displayable (signed or in-memory) URL for [imagePath], filled in by
/// the repository.
@JsonKey(includeFromJson: false, includeToJson: false) String? get imageUrl;
/// Create a copy of ChatMessage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ChatMessageCopyWith<ChatMessage> get copyWith => _$ChatMessageCopyWithImpl<ChatMessage>(this as ChatMessage, _$identity);

  /// Serializes this ChatMessage to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ChatMessage;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ChatMessage&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.conversationId, _this.conversationId) || other.conversationId == _this.conversationId)&&(identical(other.senderId, _this.senderId) || other.senderId == _this.senderId)&&(identical(other.body, _this.body) || other.body == _this.body)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.readAt, _this.readAt) || other.readAt == _this.readAt)&&(identical(other.imagePath, _this.imagePath) || other.imagePath == _this.imagePath)&&(identical(other.imageUrl, _this.imageUrl) || other.imageUrl == _this.imageUrl));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ChatMessage;
  return Object.hash(runtimeType,_this.id,_this.conversationId,_this.senderId,_this.body,_this.createdAt,_this.readAt,_this.imagePath,_this.imageUrl);
}

@override
String toString() {
  final _this = this as ChatMessage;
  return 'ChatMessage(id: ${_this.id}, conversationId: ${_this.conversationId}, senderId: ${_this.senderId}, body: ${_this.body}, createdAt: ${_this.createdAt}, readAt: ${_this.readAt}, imagePath: ${_this.imagePath}, imageUrl: ${_this.imageUrl})';
}


}

/// @nodoc
abstract mixin class $ChatMessageCopyWith<$Res>  {
  factory $ChatMessageCopyWith(ChatMessage value, $Res Function(ChatMessage) _then) = _$ChatMessageCopyWithImpl;
@useResult
$Res call({
 String id, String conversationId, String senderId, String body, DateTime createdAt, DateTime? readAt, String? imagePath,@JsonKey(includeFromJson: false, includeToJson: false) String? imageUrl
});




}
/// @nodoc
class _$ChatMessageCopyWithImpl<$Res>
    implements $ChatMessageCopyWith<$Res> {
  _$ChatMessageCopyWithImpl(this._self, this._then);

  final ChatMessage _self;
  final $Res Function(ChatMessage) _then;

/// Create a copy of ChatMessage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? conversationId = null,Object? senderId = null,Object? body = null,Object? createdAt = null,Object? readAt = freezed,Object? imagePath = freezed,Object? imageUrl = freezed,}) {
  return _then(ChatMessage(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,conversationId: null == conversationId ? _self.conversationId : conversationId // ignore: cast_nullable_to_non_nullable
as String,senderId: null == senderId ? _self.senderId : senderId // ignore: cast_nullable_to_non_nullable
as String,body: null == body ? _self.body : body // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,readAt: freezed == readAt ? _self.readAt : readAt // ignore: cast_nullable_to_non_nullable
as DateTime?,imagePath: freezed == imagePath ? _self.imagePath : imagePath // ignore: cast_nullable_to_non_nullable
as String?,imageUrl: freezed == imageUrl ? _self.imageUrl : imageUrl // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [ChatMessage].
extension ChatMessagePatterns on ChatMessage {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ChatMessage value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ChatMessage() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ChatMessage value)  $default,){
final _that = this;
switch (_that) {
case _ChatMessage():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ChatMessage value)?  $default,){
final _that = this;
switch (_that) {
case _ChatMessage() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String conversationId,  String senderId,  String body,  DateTime createdAt,  DateTime? readAt,  String? imagePath, @JsonKey(includeFromJson: false, includeToJson: false)  String? imageUrl)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ChatMessage() when $default != null:
return $default(_that.id,_that.conversationId,_that.senderId,_that.body,_that.createdAt,_that.readAt,_that.imagePath,_that.imageUrl);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String conversationId,  String senderId,  String body,  DateTime createdAt,  DateTime? readAt,  String? imagePath, @JsonKey(includeFromJson: false, includeToJson: false)  String? imageUrl)  $default,) {final _that = this;
switch (_that) {
case _ChatMessage():
return $default(_that.id,_that.conversationId,_that.senderId,_that.body,_that.createdAt,_that.readAt,_that.imagePath,_that.imageUrl);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String conversationId,  String senderId,  String body,  DateTime createdAt,  DateTime? readAt,  String? imagePath, @JsonKey(includeFromJson: false, includeToJson: false)  String? imageUrl)?  $default,) {final _that = this;
switch (_that) {
case _ChatMessage() when $default != null:
return $default(_that.id,_that.conversationId,_that.senderId,_that.body,_that.createdAt,_that.readAt,_that.imagePath,_that.imageUrl);case _:
  return null;

}
}

}

/// @nodoc

@JsonSerializable(fieldRename: FieldRename.snake)
class _ChatMessage extends ChatMessage {
  const _ChatMessage({required this.id, required this.conversationId, required this.senderId, required this.body, required this.createdAt, this.readAt, this.imagePath, @JsonKey(includeFromJson: false, includeToJson: false) this.imageUrl}): super._();
  factory _ChatMessage.fromJson(Map<String, dynamic> json) => _$ChatMessageFromJson(json);

@override final  String id;
@override final  String conversationId;
@override final  String senderId;
@override final  String body;
@override final  DateTime createdAt;
@override final  DateTime? readAt;
/// Storage path of an attached photo (private `chat-attachments`
/// bucket). The body may be empty when a photo is attached.
@override final  String? imagePath;
/// Displayable (signed or in-memory) URL for [imagePath], filled in by
/// the repository.
@override@JsonKey(includeFromJson: false, includeToJson: false) final  String? imageUrl;

/// Create a copy of ChatMessage
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ChatMessageCopyWith<_ChatMessage> get copyWith => __$ChatMessageCopyWithImpl<_ChatMessage>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ChatMessageToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ChatMessage&&(identical(other.id, id) || other.id == id)&&(identical(other.conversationId, conversationId) || other.conversationId == conversationId)&&(identical(other.senderId, senderId) || other.senderId == senderId)&&(identical(other.body, body) || other.body == body)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.readAt, readAt) || other.readAt == readAt)&&(identical(other.imagePath, imagePath) || other.imagePath == imagePath)&&(identical(other.imageUrl, imageUrl) || other.imageUrl == imageUrl));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,conversationId,senderId,body,createdAt,readAt,imagePath,imageUrl);
}

@override
String toString() {
    return 'ChatMessage(id: $id, conversationId: $conversationId, senderId: $senderId, body: $body, createdAt: $createdAt, readAt: $readAt, imagePath: $imagePath, imageUrl: $imageUrl)';
}


}

/// @nodoc
abstract mixin class _$ChatMessageCopyWith<$Res> implements $ChatMessageCopyWith<$Res> {
  factory _$ChatMessageCopyWith(_ChatMessage value, $Res Function(_ChatMessage) _then) = __$ChatMessageCopyWithImpl;
@override @useResult
$Res call({
 String id, String conversationId, String senderId, String body, DateTime createdAt, DateTime? readAt, String? imagePath,@JsonKey(includeFromJson: false, includeToJson: false) String? imageUrl
});




}
/// @nodoc
class __$ChatMessageCopyWithImpl<$Res>
    implements _$ChatMessageCopyWith<$Res> {
  __$ChatMessageCopyWithImpl(this._self, this._then);

  final _ChatMessage _self;
  final $Res Function(_ChatMessage) _then;

/// Create a copy of ChatMessage
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? conversationId = null,Object? senderId = null,Object? body = null,Object? createdAt = null,Object? readAt = freezed,Object? imagePath = freezed,Object? imageUrl = freezed,}) {
  return _then(_ChatMessage(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,conversationId: null == conversationId ? _self.conversationId : conversationId // ignore: cast_nullable_to_non_nullable
as String,senderId: null == senderId ? _self.senderId : senderId // ignore: cast_nullable_to_non_nullable
as String,body: null == body ? _self.body : body // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,readAt: freezed == readAt ? _self.readAt : readAt // ignore: cast_nullable_to_non_nullable
as DateTime?,imagePath: freezed == imagePath ? _self.imagePath : imagePath // ignore: cast_nullable_to_non_nullable
as String?,imageUrl: freezed == imageUrl ? _self.imageUrl : imageUrl // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
