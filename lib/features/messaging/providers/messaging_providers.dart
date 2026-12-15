import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/data/backend_providers.dart';
import '../../../shared/models/messaging.dart';
import '../../authentication/providers/auth_providers.dart';
import '../data/messaging_repositories.dart';
import '../domain/messaging_repository.dart';

final messagingRepositoryProvider = Provider<MessagingRepository>((ref) {
  if (ref.watch(useDemoBackendProvider)) {
    return DemoMessagingRepository(ref.watch(demoStoreProvider));
  }
  return SupabaseMessagingRepository(ref.watch(supabaseClientProvider));
});

/// The signed-in user's conversations, live.
final conversationsProvider = StreamProvider.autoDispose<List<Conversation>>((
  ref,
) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value(const []);
  return ref.watch(messagingRepositoryProvider).watchConversations(user.id);
});

final conversationProvider = FutureProvider.autoDispose
    .family<Conversation, String>((ref, id) {
      final user = ref.watch(currentUserProvider);
      if (user == null) throw StateError('Signed out');
      // Refresh the header when the list changes (e.g. new last message).
      ref.watch(conversationsProvider);
      return ref.watch(messagingRepositoryProvider).conversation(user.id, id);
    });

/// Messages in one conversation, live.
final messagesProvider = StreamProvider.autoDispose
    .family<List<ChatMessage>, String>((ref, conversationId) {
      final user = ref.watch(currentUserProvider);
      if (user == null) return Stream.value(const []);
      return ref
          .watch(messagingRepositoryProvider)
          .watchMessages(user.id, conversationId);
    });

/// Total unread messages, for badges.
final unreadMessagesProvider = Provider.autoDispose<int>(
  (ref) =>
      ref
          .watch(conversationsProvider)
          .value
          ?.fold<int>(0, (sum, c) => sum + c.unreadCount) ??
      0,
);
