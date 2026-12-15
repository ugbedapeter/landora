import '../../../shared/models/app_notification.dart';

/// In-app notifications. They are created by the backend (database
/// triggers) when something happens to the user's conversations, listings,
/// inspections, verification or subscription; clients can only read them
/// and mark them read.
abstract interface class NotificationRepository {
  /// Newest first, live.
  Stream<List<AppNotification>> watch(String userId);

  Future<void> markRead(String userId, String id);

  Future<void> markAllRead(String userId);
}

/// Notification routes come from the backend, but are still only followed
/// when they are internal app paths.
String? safeNotificationRoute(String? route) {
  if (route == null || route.isEmpty) return null;
  if (!route.startsWith('/') || route.startsWith('//')) return null;
  if (route.contains('://') || route.contains(r'\')) return null;
  return route;
}
