import 'package:freezed_annotation/freezed_annotation.dart';

import '../enums/notification_type.dart';

part 'app_notification.freezed.dart';
part 'app_notification.g.dart';

/// An entry in the notification centre (`notifications` table). Created by
/// the backend when something happens; users can only read and dismiss
/// their own.
@freezed
abstract class AppNotification with _$AppNotification {
  const AppNotification._();

  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory AppNotification({
    required String id,
    required String userId,
    required NotificationType type,
    required String title,
    required DateTime createdAt,
    @Default('') String body,

    /// In-app path to open, e.g. `/chat/<id>`.
    String? route,
    DateTime? readAt,
  }) = _AppNotification;

  factory AppNotification.fromJson(Map<String, dynamic> json) =>
      _$AppNotificationFromJson(json);

  bool get isRead => readAt != null;
}
