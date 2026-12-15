// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_notification.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_AppNotification _$AppNotificationFromJson(Map<String, dynamic> json) =>
    _AppNotification(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      type: $enumDecode(_$NotificationTypeEnumMap, json['type']),
      title: json['title'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      body: json['body'] as String? ?? '',
      route: json['route'] as String?,
      readAt: json['read_at'] == null
          ? null
          : DateTime.parse(json['read_at'] as String),
    );

Map<String, dynamic> _$AppNotificationToJson(_AppNotification instance) =>
    <String, dynamic>{
      'id': instance.id,
      'user_id': instance.userId,
      'type': _$NotificationTypeEnumMap[instance.type]!,
      'title': instance.title,
      'created_at': instance.createdAt.toIso8601String(),
      'body': instance.body,
      'route': instance.route,
      'read_at': instance.readAt?.toIso8601String(),
    };

const _$NotificationTypeEnumMap = {
  NotificationType.message: 'message',
  NotificationType.listing: 'listing',
  NotificationType.inspection: 'inspection',
  NotificationType.verification: 'verification',
  NotificationType.subscription: 'subscription',
  NotificationType.system: 'system',
};
