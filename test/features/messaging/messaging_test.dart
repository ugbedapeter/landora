import 'package:flutter_test/flutter_test.dart';
import 'package:landora/core/errors/failure.dart';
import 'package:landora/features/messaging/data/messaging_repositories.dart';
import 'package:landora/features/messaging/domain/messaging_repository.dart';
import 'package:landora/shared/data/demo/demo_seed.dart';
import 'package:landora/shared/data/demo/demo_store.dart';
import 'package:landora/shared/enums/listing_status.dart';
import 'package:landora/shared/enums/notification_type.dart';
import 'package:landora/shared/models/app_user.dart';
import 'package:landora/shared/models/user_account.dart';

void main() {
  const customer = AppUser(
    id: DemoSeed.demoCustomerId,
    email: 'c@x.ng',
    fullName: 'Adaeze Okafor',
  );
  const other = AppUser(
    id: 'cust-2',
    email: 'o@x.ng',
    fullName: 'Ibrahim Musa',
  );
  const agentId = DemoSeed.demoAgentId;

  late DemoStore store;
  late DemoMessagingRepository repo;

  setUp(() {
    store = DemoStore(latency: Duration.zero);
    repo = DemoMessagingRepository(store);
  });

  group('MessageValidator', () {
    test('needs 1–2000 characters after trimming', () {
      expect(MessageValidator.body(''), isNotNull);
      expect(MessageValidator.body('   '), isNotNull);
      expect(MessageValidator.body('Hi'), isNull);
      expect(MessageValidator.body('a' * 2000), isNull);
      expect(MessageValidator.body('a' * 2001), isNotNull);
    });
  });

  group('participants only', () {
    test('each user lists only their own conversations', () async {
      final mine = await repo.watchConversations(customer.id).first;
      expect(mine.map((c) => c.id), ['conv-1']);
      final agents = await repo.watchConversations(agentId).first;
      expect(agents.map((c) => c.id).toSet(), {'conv-1', 'conv-2'});
    });

    test('non-participants cannot open, read, send or mark read', () async {
      expect(
        () => repo.conversation(other.id, 'conv-1'),
        throwsA(isA<NotFoundFailure>()),
      );
      expect(
        repo.watchMessages(other.id, 'conv-1').first,
        throwsA(isA<NotFoundFailure>()),
      );
      expect(
        () => repo.send(other.id, 'conv-1', 'Hello'),
        throwsA(isA<NotFoundFailure>()),
      );
      expect(
        () => repo.markRead(other.id, 'conv-1'),
        throwsA(isA<NotFoundFailure>()),
      );
      expect(
        store.messages.where(
          (m) => m.senderId == other.id && m.conversationId == 'conv-1',
        ),
        isEmpty,
      );
    });
  });

  group('sending', () {
    test('a sent message is stored, updates the summary and notifies the other side', () async {
      final sent = await repo.send(
        customer.id,
        'conv-1',
        '  See you on Saturday.  ',
      );
      expect(sent.body, 'See you on Saturday.');
      expect(sent.isRead, isFalse);
      expect(store.messages.any((m) => m.id == sent.id), isTrue);

      final c = await repo.conversation(customer.id, 'conv-1');
      expect(c.lastMessage, 'See you on Saturday.');
      expect(c.lastSenderId, customer.id);

      final n = store.notifications.first;
      expect(n.userId, agentId);
      expect(n.type, NotificationType.message);
      expect(n.route, '/chat/conv-1');
    });

    test('invalid messages are refused and nothing is stored', () async {
      final before = store.messages.length;
      await expectLater(
        repo.send(customer.id, 'conv-1', '   '),
        throwsA(isA<ValidationFailure>()),
      );
      expect(store.messages.length, before);
    });

    test('suspended users cannot send', () async {
      store.accounts[customer.id] = store.accounts[customer.id]!.copyWith(
        suspendedAt: DateTime.now(),
      );
      await expectLater(
        repo.send(customer.id, 'conv-1', 'Hello'),
        throwsA(isA<AuthFailure>()),
      );
    });
  });

  group('starting a conversation', () {
    test('reuses the existing conversation for the same listing', () async {
      final property = store.properties['epe-007']!;
      final c = await repo.startConversation(
        property: property,
        customer: customer,
        message: 'Any update?',
      );
      expect(c.id, 'conv-1');
      expect(
        store.conversations.where((c) => c.customerId == customer.id),
        hasLength(1),
      );
    });

    test(
      'a new listing opens a new conversation with that listing’s agent',
      () async {
        final property = store.publishedProperties.firstWhere(
          (p) => !store.conversations.any(
            (c) => c.propertyId == p.id && c.customerId == customer.id,
          ),
        );
        final c = await repo.startConversation(
          property: property,
          customer: customer,
          message: 'Is it available?',
        );
        expect(c.agentId, property.agentId);
        expect(c.propertyId, property.id);
        final messages = await repo.watchMessages(customer.id, c.id).first;
        expect(messages.single.body, 'Is it available?');
      },
    );

    test('agents cannot message themselves about their own listing', () async {
      final own = store.publishedProperties.firstWhere(
        (p) => p.agentId == agentId,
      );
      const self = AppUser(
        id: agentId,
        email: 'a@x.ng',
        fullName: 'Tunde Bakare',
      );
      await expectLater(
        repo.startConversation(property: own, customer: self, message: 'Hi'),
        throwsA(isA<ValidationFailure>()),
      );
    });

    test('unpublished listings cannot be messaged about', () async {
      final hidden = store.properties.values.firstWhere(
        (p) => p.status != ListingStatus.published,
      );
      await expectLater(
        repo.startConversation(
          property: hidden,
          customer: customer,
          message: 'Hi',
        ),
        throwsA(isA<NotFoundFailure>()),
      );
    });
  });

  group('read status', () {
    test('unread counts are per viewer and cleared by markRead', () async {
      Future<int> unread(String user, String id) async =>
          (await repo.conversation(user, id)).unreadCount;

      expect(
        await unread(customer.id, 'conv-1'),
        1,
        reason: 'agent reply is unread',
      );
      expect(
        await unread(agentId, 'conv-1'),
        0,
        reason: 'customer message already read',
      );

      await repo.markRead(customer.id, 'conv-1');
      expect(await unread(customer.id, 'conv-1'), 0);
      // Marking read never touches the reader's own messages.
      final own = store.messages.where(
        (m) => m.conversationId == 'conv-1' && m.senderId == customer.id,
      );
      expect(own.every((m) => m.readAt != null), isTrue);
    });

    test('the message stream updates live when a message arrives', () async {
      final seen = <int>[];
      final sub = repo
          .watchMessages(customer.id, 'conv-1')
          .listen((l) => seen.add(l.length));
      await pumpEventQueue();
      await repo.send(agentId, 'conv-1', 'Reminder: bring ID.');
      await pumpEventQueue();
      await sub.cancel();
      expect(seen.first, 2);
      expect(seen.last, 3);
    });
  });

  test('accounts seed includes the participants', () {
    expect(
      store.accounts.values.whereType<UserAccount>().map((a) => a.id),
      containsAll([customer.id, other.id]),
    );
  });
}
