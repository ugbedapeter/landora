import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/failure.dart';
import '../../../core/errors/supabase_errors.dart';
import '../../../core/services/realtime.dart';
import '../../../shared/data/demo/demo_store.dart';
import '../../../shared/models/app_notification.dart';
import '../domain/notification_repository.dart';

class DemoNotificationRepository implements NotificationRepository {
  DemoNotificationRepository(this._store);

  final DemoStore _store;

  @override
  Stream<List<AppNotification>> watch(String userId) =>
      _store.watch({DemoTable.notifications}, () async {
        await _store.delay();
        return _store.notifications.where((n) => n.userId == userId).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      });

  @override
  Future<void> markRead(String userId, String id) async {
    await _store.delay();
    final i = _store.notifications.indexWhere((n) => n.id == id);
    if (i < 0 || _store.notifications[i].userId != userId) {
      throw const NotFoundFailure();
    }
    if (_store.notifications[i].readAt != null) return;
    _store.notifications[i] = _store.notifications[i].copyWith(
      readAt: DateTime.now(),
    );
    _store.emit(DemoTable.notifications);
  }

  @override
  Future<void> markAllRead(String userId) async {
    await _store.delay();
    final now = DateTime.now();
    for (var i = 0; i < _store.notifications.length; i++) {
      final n = _store.notifications[i];
      if (n.userId == userId && n.readAt == null) {
        _store.notifications[i] = n.copyWith(readAt: now);
      }
    }
    _store.emit(DemoTable.notifications);
  }
}

/// Reads go through RLS (own rows only). Marking read uses a database
/// function so clients never get a general update grant on the table.
class SupabaseNotificationRepository implements NotificationRepository {
  SupabaseNotificationRepository(this._client);

  final SupabaseClient _client;

  @override
  Stream<List<AppNotification>> watch(String userId) => watchQuery(
    _client,
    name: 'notifications-$userId',
    sources: [(table: 'notifications', column: 'user_id', value: userId)],
    load: () => guardSupabase(() async {
      final rows = await _client
          .from('notifications')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .limit(100);
      return rows.map(AppNotification.fromJson).toList();
    }),
  );

  @override
  Future<void> markRead(String userId, String id) => guardSupabase(
    () => _client.rpc<void>(
      'mark_notifications_read',
      params: {
        'p_ids': [id],
      },
    ),
  );

  @override
  Future<void> markAllRead(String userId) => guardSupabase(
    () => _client.rpc<void>('mark_notifications_read', params: {'p_ids': null}),
  );
}
