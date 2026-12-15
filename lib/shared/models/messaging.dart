import 'package:freezed_annotation/freezed_annotation.dart';

part 'messaging.freezed.dart';
part 'messaging.g.dart';

/// A conversation between a customer and an agent, usually about a listing
/// (`conversation_summaries` view). Only the two participants can read it.
@freezed
abstract class Conversation with _$Conversation {
  const Conversation._();

  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory Conversation({
    required String id,
    required String customerId,
    required String agentId,
    required String customerName,
    required String agentName,
    required DateTime createdAt,
    String? agentAvatarUrl,
    String? propertyId,
    String? propertyTitle,
    String? propertyImageUrl,
    String? lastMessage,
    DateTime? lastMessageAt,
    String? lastSenderId,

    /// Messages the viewer hasn't read yet.
    @Default(0) int unreadCount,
  }) = _Conversation;

  factory Conversation.fromJson(Map<String, dynamic> json) =>
      _$ConversationFromJson(json);

  bool isAgentSide(String userId) => userId == agentId;

  /// The other participant's name, from [userId]'s point of view.
  String counterpartName(String userId) =>
      isAgentSide(userId) ? customerName : agentName;

  String counterpartId(String userId) =>
      isAgentSide(userId) ? customerId : agentId;

  DateTime get activityAt => lastMessageAt ?? createdAt;
}

/// A text message (`messages` table). [readAt] is set by the recipient's
/// app when they open the conversation; it is never set by the sender.
@freezed
abstract class ChatMessage with _$ChatMessage {
  const ChatMessage._();

  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory ChatMessage({
    required String id,
    required String conversationId,
    required String senderId,
    required String body,
    required DateTime createdAt,
    DateTime? readAt,

    /// Storage path of an attached photo (private `chat-attachments`
    /// bucket). The body may be empty when a photo is attached.
    String? imagePath,

    /// Displayable (signed or in-memory) URL for [imagePath], filled in by
    /// the repository.
    @JsonKey(includeFromJson: false, includeToJson: false) String? imageUrl,
  }) = _ChatMessage;

  factory ChatMessage.fromJson(Map<String, dynamic> json) =>
      _$ChatMessageFromJson(json);

  bool get isRead => readAt != null;

  bool get hasImage => imagePath != null || imageUrl != null;
}
