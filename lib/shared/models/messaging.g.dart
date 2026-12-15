// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'messaging.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Conversation _$ConversationFromJson(Map<String, dynamic> json) =>
    _Conversation(
      id: json['id'] as String,
      customerId: json['customer_id'] as String,
      agentId: json['agent_id'] as String,
      customerName: json['customer_name'] as String,
      agentName: json['agent_name'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      agentAvatarUrl: json['agent_avatar_url'] as String?,
      propertyId: json['property_id'] as String?,
      propertyTitle: json['property_title'] as String?,
      propertyImageUrl: json['property_image_url'] as String?,
      lastMessage: json['last_message'] as String?,
      lastMessageAt: json['last_message_at'] == null
          ? null
          : DateTime.parse(json['last_message_at'] as String),
      lastSenderId: json['last_sender_id'] as String?,
      unreadCount: (json['unread_count'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> _$ConversationToJson(_Conversation instance) =>
    <String, dynamic>{
      'id': instance.id,
      'customer_id': instance.customerId,
      'agent_id': instance.agentId,
      'customer_name': instance.customerName,
      'agent_name': instance.agentName,
      'created_at': instance.createdAt.toIso8601String(),
      'agent_avatar_url': instance.agentAvatarUrl,
      'property_id': instance.propertyId,
      'property_title': instance.propertyTitle,
      'property_image_url': instance.propertyImageUrl,
      'last_message': instance.lastMessage,
      'last_message_at': instance.lastMessageAt?.toIso8601String(),
      'last_sender_id': instance.lastSenderId,
      'unread_count': instance.unreadCount,
    };

_ChatMessage _$ChatMessageFromJson(Map<String, dynamic> json) => _ChatMessage(
  id: json['id'] as String,
  conversationId: json['conversation_id'] as String,
  senderId: json['sender_id'] as String,
  body: json['body'] as String,
  createdAt: DateTime.parse(json['created_at'] as String),
  readAt: json['read_at'] == null
      ? null
      : DateTime.parse(json['read_at'] as String),
  imagePath: json['image_path'] as String?,
);

Map<String, dynamic> _$ChatMessageToJson(_ChatMessage instance) =>
    <String, dynamic>{
      'id': instance.id,
      'conversation_id': instance.conversationId,
      'sender_id': instance.senderId,
      'body': instance.body,
      'created_at': instance.createdAt.toIso8601String(),
      'read_at': instance.readAt?.toIso8601String(),
      'image_path': instance.imagePath,
    };
