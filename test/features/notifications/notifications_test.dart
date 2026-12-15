import 'package:flutter_test/flutter_test.dart';
import 'package:landora/core/errors/failure.dart';
import 'package:landora/features/notifications/data/notification_repositories.dart';
import 'package:landora/features/notifications/domain/notification_repository.dart';
import 'package:landora/shared/data/demo/demo_store.dart';
import 'package:landora/shared/enums/notification_type.dart';

void main() {
  late DemoStore store;
  late DemoNotificationRepository repo;

  setUp(() {
    store = DemoStore(latency: Duration.zero);
    repo = DemoNotificationRepository(store);
    store
      ..notify(
        'u1',
        NotificationType.message,
        'New message',
        route: '/chat/conv-1',
      )
      ..notify('u1', NotificationType.listing, 'Your listing is live')
      ..notify('u2', NotificationType.system, 'Someone else’s');
  });

  test('users only see their own notifications, newest first', () async {
    final list = await repo.watch('u1').first;
    expect(list.map((n) => n.title), ['Your listing is live', 'New message']);
  });

  test('mark read and mark all read', () async {
    final list = await repo.watch('u1').first;
    await repo.markRead('u1', list.last.id);
    expect(
      (await repo.watch('u1').first).where((n) => !n.isRead),
      hasLength(1),
    );
    await repo.markAllRead('u1');
    expect((await repo.watch('u1').first).every((n) => n.isRead), isTrue);
    // Other users' notifications are untouched.
    expect((await repo.watch('u2').first).single.isRead, isFalse);
  });

  test('users cannot mark someone else’s notification', () async {
    final theirs = (await repo.watch('u2').first).single;
    await expectLater(
      repo.markRead('u1', theirs.id),
      throwsA(isA<NotFoundFailure>()),
    );
  });

  test('the stream updates when a notification arrives', () async {
    final counts = <int>[];
    final sub = repo.watch('u1').listen((l) => counts.add(l.length));
    await pumpEventQueue();
    store.notify('u1', NotificationType.inspection, 'Inspection accepted');
    await pumpEventQueue();
    await sub.cancel();
    expect(counts, [2, 3]);
  });

  test('only internal app paths are followed', () {
    expect(safeNotificationRoute('/chat/abc'), '/chat/abc');
    expect(safeNotificationRoute('/agent/inspections'), '/agent/inspections');
    expect(safeNotificationRoute('https://evil.example'), isNull);
    expect(safeNotificationRoute('//evil.example'), isNull);
    expect(safeNotificationRoute('javascript:alert(1)'), isNull);
    expect(safeNotificationRoute(''), isNull);
    expect(safeNotificationRoute(null), isNull);
  });
}
