import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:landora/core/utils/upload_names.dart';

import '../../../core/errors/failure.dart';
import '../../../core/errors/supabase_errors.dart';
import '../../../core/services/file_picker_service.dart';
import '../../../core/services/image_validator.dart';
import '../../../core/services/memory_image_store.dart';
import '../../../core/services/realtime.dart';
import '../../../shared/data/demo/demo_store.dart';
import '../../../shared/enums/listing_status.dart';
import '../../../shared/enums/notification_type.dart';
import '../../../shared/models/app_user.dart';
import '../../../shared/models/messaging.dart';
import '../../../shared/models/property.dart';
import '../domain/messaging_repository.dart';

String _preview(String body) => body.isEmpty
    ? MessageValidator.photoPreview
    : body.length <= 80
    ? body
    : '${body.substring(0, 77)}…';

/// Checks a chat photo, throwing a [ValidationFailure] the UI can show.
ImageFormat _requireImage(PickedFile image) {
  final error = ImageValidator.validate(image.name, image.bytes);
  if (error != null) throw ValidationFailure(error);
  return ImageValidator.sniff(image.bytes)!;
}

class DemoMessagingRepository implements MessagingRepository {
  DemoMessagingRepository(this._store);

  final DemoStore _store;

  Conversation _withUnread(Conversation c, String userId) => c.copyWith(
    unreadCount: _store.messages
        .where(
          (m) =>
              m.conversationId == c.id &&
              m.senderId != userId &&
              m.readAt == null,
        )
        .length,
  );

  Conversation _require(String userId, String id) {
    final c = _store.conversations.where((c) => c.id == id).firstOrNull;
    // Same answer for "missing" and "not yours", as with RLS.
    if (c == null || (c.customerId != userId && c.agentId != userId)) {
      throw const NotFoundFailure();
    }
    return c;
  }

  Future<List<Conversation>> _list(String userId) async {
    await _store.delay();
    return _store.conversations
        .where((c) => c.customerId == userId || c.agentId == userId)
        .map((c) => _withUnread(c, userId))
        .toList()
      ..sort((a, b) => b.activityAt.compareTo(a.activityAt));
  }

  @override
  Stream<List<Conversation>> watchConversations(String userId) => _store.watch({
    DemoTable.conversations,
    DemoTable.messages,
  }, () => _list(userId));

  @override
  Future<Conversation> conversation(String userId, String id) async {
    await _store.delay();
    return _withUnread(_require(userId, id), userId);
  }

  @override
  Future<Conversation> startConversation({
    required Property property,
    required AppUser customer,
    required String message,
  }) async {
    await _store.delay();
    final error = MessageValidator.body(message);
    if (error != null) throw ValidationFailure(error);
    if (_store.isSuspended(customer.id)) {
      throw const AuthFailure('Your account is suspended.');
    }
    final listing = _store.properties[property.id];
    if (listing == null || listing.status != ListingStatus.published) {
      throw const NotFoundFailure('This listing is no longer available.');
    }
    if (listing.agentId == customer.id) {
      throw const ValidationFailure(
        'You can’t message yourself about your own listing.',
      );
    }
    var conversation = _store.conversations
        .where(
          (c) => c.propertyId == property.id && c.customerId == customer.id,
        )
        .firstOrNull;
    if (conversation == null) {
      final agent = _store.agents[listing.agentId];
      conversation = Conversation(
        id: _store.newId('conv'),
        customerId: customer.id,
        agentId: listing.agentId,
        customerName: customer.fullName,
        agentName: agent?.fullName ?? 'Agent',
        agentAvatarUrl: agent?.avatarUrl,
        propertyId: listing.id,
        propertyTitle: listing.title,
        propertyImageUrl: listing.coverImage.isEmpty
            ? null
            : listing.coverImage,
        createdAt: DateTime.now(),
      );
      _store.conversations.add(conversation);
    }
    await send(customer.id, conversation.id, message);
    return conversation;
  }

  @override
  Stream<List<ChatMessage>> watchMessages(
    String userId,
    String conversationId,
  ) => _store.watch({DemoTable.messages}, () async {
    await _store.delay();
    _require(userId, conversationId);
    return _store.messages
        .where((m) => m.conversationId == conversationId)
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  });

  @override
  Future<ChatMessage> send(
    String userId,
    String conversationId,
    String body,
  ) async {
    await _store.delay();
    return _post(userId, conversationId, body);
  }

  @override
  Future<ChatMessage> sendImage(
    String userId,
    String conversationId,
    PickedFile image, {
    String caption = '',
  }) async {
    await _store.delay();
    _requireImage(image);
    _require(userId, conversationId);
    // Demo photos stay in memory, like listing photos.
    final url = MemoryImageStore.put(image.bytes);
    return _post(userId, conversationId, caption, imageUrl: url);
  }

  ChatMessage _post(
    String userId,
    String conversationId,
    String body, {
    String? imageUrl,
  }) {
    final error = MessageValidator.body(body, hasImage: imageUrl != null);
    if (error != null) throw ValidationFailure(error);
    final c = _require(userId, conversationId);
    if (_store.isSuspended(userId)) {
      throw const AuthFailure('Your account is suspended.');
    }
    final message = ChatMessage(
      id: _store.newId('msg'),
      conversationId: conversationId,
      senderId: userId,
      body: body.trim(),
      createdAt: DateTime.now(),
      imageUrl: imageUrl,
    );
    _store.messages.add(message);
    _store.emit(DemoTable.messages);
    _store.refreshConversation(conversationId);
    final fromAgent = userId == c.agentId;
    _store.notify(
      fromAgent ? c.customerId : c.agentId,
      NotificationType.message,
      'New message from ${fromAgent ? c.agentName : c.customerName}',
      body: _preview(message.body),
      route: '/chat/$conversationId',
    );
    return message;
  }

  @override
  Future<void> markRead(String userId, String conversationId) async {
    await _store.delay();
    _require(userId, conversationId);
    final now = DateTime.now();
    var changed = false;
    for (var i = 0; i < _store.messages.length; i++) {
      final m = _store.messages[i];
      if (m.conversationId == conversationId &&
          m.senderId != userId &&
          m.readAt == null) {
        _store.messages[i] = m.copyWith(readAt: now);
        changed = true;
      }
    }
    if (changed) _store.emit(DemoTable.messages);
  }
}

/// Supabase implementation.
///
/// * `conversation_summaries` is a security-invoker view, so it only
///   returns the caller's conversations, with their unread count.
/// * `start_conversation` and `mark_conversation_read` are database
///   functions that check the caller is allowed.
/// * Messages are inserted directly; RLS checks the sender is a
///   participant and is the signed-in user.
class SupabaseMessagingRepository implements MessagingRepository {
  SupabaseMessagingRepository(this._client);

  final SupabaseClient _client;

  /// Private bucket: `<conversation id>/<sender id>/<file>`. Storage
  /// policies let only the conversation's two participants read or add.
  static const attachmentsBucket = 'chat-attachments';
  static const _signedUrlLifetime = Duration(hours: 1);

  /// Signed links are reused until shortly before they expire, so live
  /// reloads don't re-download every photo.
  final Map<String, ({String url, DateTime expires})> _signed = {};

  Future<List<ChatMessage>> _withImageUrls(List<ChatMessage> messages) async {
    final now = DateTime.now();
    final missing = {
      for (final m in messages)
        if (m.imagePath case final path?)
          if ((_signed[path]?.expires.isBefore(now) ?? true)) path,
    }.toList();
    if (missing.isNotEmpty) {
      try {
        final links = await _client.storage
            .from(attachmentsBucket)
            .createSignedUrlsResult(missing, _signedUrlLifetime.inSeconds);
        final expires = now.add(
          _signedUrlLifetime - const Duration(minutes: 5),
        );
        for (final l in links) {
          if (l case SignedUrlSuccess(:final path, :final signedUrl)) {
            _signed[path] = (url: signedUrl, expires: expires);
          }
        }
      } catch (_) {
        // A photo that can't be linked shows its placeholder; text still loads.
      }
    }
    return [
      for (final m in messages)
        m.imagePath == null
            ? m
            : m.copyWith(imageUrl: _signed[m.imagePath]?.url),
    ];
  }

  Future<List<Conversation>> _list() async {
    final rows = await _client
        .from('conversation_summaries')
        .select()
        .order('last_message_at', ascending: false, nullsFirst: false)
        .limit(200);
    return rows.map(Conversation.fromJson).toList();
  }

  @override
  Stream<List<Conversation>> watchConversations(String userId) => watchQuery(
    _client,
    name: 'conversations',
    sources: [
      (table: 'conversations', column: null, value: null),
      (table: 'messages', column: null, value: null),
    ],
    load: () => guardSupabase(_list),
  );

  @override
  Future<Conversation> conversation(String userId, String id) =>
      guardSupabase(() async {
        final row = await _client
            .from('conversation_summaries')
            .select()
            .eq('id', id)
            .maybeSingle();
        if (row == null) throw const NotFoundFailure();
        return Conversation.fromJson(row);
      });

  @override
  Future<Conversation> startConversation({
    required Property property,
    required AppUser customer,
    required String message,
  }) => guardSupabase(() async {
    final error = MessageValidator.body(message);
    if (error != null) throw ValidationFailure(error);
    final id = await _client.rpc<String>(
      'start_conversation',
      params: {'p_property_id': property.id, 'p_body': message.trim()},
    );
    return conversation(customer.id, id);
  });

  @override
  Stream<List<ChatMessage>> watchMessages(
    String userId,
    String conversationId,
  ) => watchQuery(
    _client,
    name: 'messages-$conversationId',
    sources: [
      (table: 'messages', column: 'conversation_id', value: conversationId),
    ],
    load: () => guardSupabase(() async {
      final rows = await _client
          .from('messages')
          .select()
          .eq('conversation_id', conversationId)
          .order('created_at')
          .limit(500);
      return _withImageUrls(rows.map(ChatMessage.fromJson).toList());
    }),
  );

  @override
  Future<ChatMessage> send(String userId, String conversationId, String body) =>
      guardSupabase(() async {
        final error = MessageValidator.body(body);
        if (error != null) throw ValidationFailure(error);
        final row = await _client
            .from('messages')
            .insert({
              'conversation_id': conversationId,
              'sender_id': userId,
              'body': body.trim(),
            })
            .select()
            .single();
        return ChatMessage.fromJson(row);
      });

  @override
  Future<ChatMessage> sendImage(
    String userId,
    String conversationId,
    PickedFile image, {
    String caption = '',
  }) => guardSupabase(() async {
    final format = _requireImage(image);
    final error = MessageValidator.body(caption, hasImage: true);
    if (error != null) throw ValidationFailure(error);
    final name = uniqueUploadName();
    final path = '$conversationId/$userId/$name.${format.extension}';
    await _client.storage
        .from(attachmentsBucket)
        .uploadBinary(
          path,
          image.bytes,
          fileOptions: FileOptions(contentType: format.contentType),
        );
    final row = await _client
        .from('messages')
        .insert({
          'conversation_id': conversationId,
          'sender_id': userId,
          'body': caption.trim(),
          'image_path': path,
        })
        .select()
        .single();
    final saved = await _withImageUrls([ChatMessage.fromJson(row)]);
    return saved.single;
  });

  @override
  Future<void> markRead(String userId, String conversationId) => guardSupabase(
    () => _client.rpc<void>(
      'mark_conversation_read',
      params: {'p_conversation_id': conversationId},
    ),
  );
}
