import '../../../core/services/file_picker_service.dart';
import '../../../shared/models/app_user.dart';
import '../../../shared/models/messaging.dart';
import '../../../shared/models/property.dart';

/// Rules for message text, shared by the UI and repositories.
abstract final class MessageValidator {
  static const maxLength = 2000;

  /// Shown in the inbox and notifications for a photo without a caption.
  static const photoPreview = '📷 Photo';

  /// A message needs text unless it carries a photo ([hasImage]).
  static String? body(String? value, {bool hasImage = false}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty && !hasImage) return 'Write a message';
    if (v.length > maxLength) {
      return 'Keep messages under $maxLength characters';
    }
    return null;
  }
}

/// Customer–agent conversations. Only the two participants can read a
/// conversation or its messages (row-level security), and only they can
/// post to it.
abstract interface class MessagingRepository {
  /// The user's conversations, most recent activity first. Updates live.
  Stream<List<Conversation>> watchConversations(String userId);

  /// A conversation the user takes part in. Throws `NotFoundFailure`
  /// otherwise.
  Future<Conversation> conversation(String userId, String id);

  /// Opens (or reuses) the customer's conversation about [property] and
  /// sends [message] as its first or next message.
  Future<Conversation> startConversation({
    required Property property,
    required AppUser customer,
    required String message,
  });

  /// Messages in a conversation, oldest first. Updates live.
  Stream<List<ChatMessage>> watchMessages(String userId, String conversationId);

  /// Sends a message. Completes only once the backend has stored it.
  Future<ChatMessage> send(String userId, String conversationId, String body);

  /// Uploads [image] (JPG, PNG or WebP, up to 10 MB, checked by content)
  /// and sends it with an optional [caption]. Only the two participants
  /// can ever see the photo.
  Future<ChatMessage> sendImage(
    String userId,
    String conversationId,
    PickedFile image, {
    String caption = '',
  });

  /// Marks the other participant's messages as read.
  Future<void> markRead(String userId, String conversationId);
}
