import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/services/file_picker_service.dart';
import '../../../../core/services/image_validator.dart';
import '../../../../core/services/memory_image_store.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/feedback_widgets.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/models/messaging.dart';
import '../../../authentication/providers/auth_providers.dart';
import '../../../reports/presentation/widgets/report_sheet.dart';
import '../../domain/messaging_repository.dart';
import '../../providers/messaging_providers.dart';
import 'conversation_tile.dart';
import '../../../../core/widgets/adaptive.dart';

/// Delivery state of a message as the sender sees it. Only [sent] and
/// [read] come from the backend; the others are local and never shown as
/// delivered.
enum DeliveryState { sending, failed, sent, read }

class _Outgoing {
  _Outgoing(this.localId, this.body, this.createdAt, {this.image});
  final String localId;
  final String body;
  final DateTime createdAt;

  /// A photo being sent with (or instead of) the text.
  final PickedFile? image;
  bool failed = false;
  String? error;
}

/// A conversation: header, message list and composer.
class ChatView extends ConsumerStatefulWidget {
  const ChatView({
    super.key,
    required this.conversationId,
    this.showBack = false,
  });

  final String conversationId;
  final bool showBack;

  @override
  ConsumerState<ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends ConsumerState<ChatView> {
  final _input = TextEditingController();
  final _focus = FocusNode();
  final List<_Outgoing> _outgoing = [];

  /// Stored by the backend but not yet seen in the live stream.
  final Map<String, ChatMessage> _confirmed = {};
  int _seq = 0;
  bool _marking = false;

  /// Message ids that should not animate in: the first batch loaded, and
  /// stored copies of messages already shown as local bubbles.
  Set<String>? _settled;
  String? _inputError;

  /// Photo chosen in the composer, not yet sent.
  PickedFile? _pending;

  /// Bytes of photos this device sent, by stored message id, so a sent
  /// photo never re-downloads or flickers when the stored copy arrives.
  final Map<String, Uint8List> _localImages = {};

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(ChatView old) {
    super.didUpdateWidget(old);
    if (old.conversationId != widget.conversationId) {
      _outgoing.clear();
      _confirmed.clear();
      _settled = null;
      _input.clear();
      _inputError = null;
      _pending = null;
      _localImages.clear();
    }
  }

  Future<void> _markReadIfNeeded(
    List<ChatMessage> messages,
    String userId,
  ) async {
    if (_marking) return;
    if (!messages.any((m) => m.senderId != userId && m.readAt == null)) return;
    _marking = true;
    try {
      await ref
          .read(messagingRepositoryProvider)
          .markRead(userId, widget.conversationId);
    } catch (_) {
      // Read receipts are best effort; the badge stays until the next try.
    } finally {
      _marking = false;
    }
  }

  Future<void> _deliver(_Outgoing out) async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    setState(() {
      out
        ..failed = false
        ..error = null;
    });
    try {
      final repo = ref.read(messagingRepositoryProvider);
      final image = out.image;
      final saved = image == null
          ? await repo.send(user.id, widget.conversationId, out.body)
          : await repo.sendImage(
              user.id,
              widget.conversationId,
              image,
              caption: out.body,
            );
      if (!mounted) return;
      setState(() {
        _outgoing.remove(out);
        _confirmed[saved.id] = saved;
        _settled?.add(saved.id);
        if (image != null) _localImages[saved.id] = image.bytes;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        out
          ..failed = true
          ..error = describeError(e);
      });
    }
  }

  void _send() {
    final text = _input.text;
    final image = _pending;
    final error = MessageValidator.body(text, hasImage: image != null);
    if (error != null) {
      setState(() => _inputError = text.trim().isEmpty ? null : error);
      return;
    }
    final out = _Outgoing(
      'local-${_seq++}',
      text.trim(),
      DateTime.now(),
      image: image,
    );
    setState(() {
      _inputError = null;
      _outgoing.add(out);
      _input.clear();
      _pending = null;
    });
    _focus.requestFocus();
    _deliver(out);
  }

  /// Lets the user pick a photo; phones offer the camera too.
  Future<void> _attach() async {
    final picker = ref.read(filePickerServiceProvider);
    var camera = false;
    if (context.isMobile && !kIsWeb) {
      final choice = await showChoiceSheet<bool>(
        context,
        actions: const [
          SheetAction(
            label: 'Take a photo',
            value: true,
            icon: Icons.photo_camera_outlined,
          ),
          SheetAction(
            label: 'Choose from gallery',
            value: false,
            icon: Icons.photo_library_outlined,
          ),
        ],
      );
      if (choice == null) return;
      camera = choice;
    }
    try {
      final file = await picker.pickImage(camera: camera);
      if (file == null || !mounted) return;
      final error = ImageValidator.validate(file.name, file.bytes);
      if (error != null) {
        context.showSnack(error, isError: true);
        return;
      }
      setState(() {
        _pending = file;
        _inputError = null;
      });
      _focus.requestFocus();
    } catch (_) {
      if (mounted) {
        context.showSnack('Couldn’t open your photos.', isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    if (user == null) return const SizedBox.shrink();
    final conversation = ref.watch(conversationProvider(widget.conversationId));
    final messages = ref.watch(messagesProvider(widget.conversationId));

    ref.listen(messagesProvider(widget.conversationId), (_, next) {
      final list = next.value;
      if (list != null) _markReadIfNeeded(list, user.id);
    });

    return conversation.when(
      loading: () => const Center(child: CircularProgressIndicator.adaptive()),
      error: (e, _) => Center(
        child: EmptyState(
          icon: Icons.lock_outline_rounded,
          title: 'Conversation unavailable',
          message: e is NotFoundFailure
              ? 'This conversation doesn’t exist or you’re not part of it.'
              : describeError(e),
          actionLabel: widget.showBack ? 'Back to messages' : null,
          onAction: widget.showBack ? () => _back(context, user.isAgent) : null,
        ),
      ),
      data: (c) => Column(
        children: [
          Reveal(
            offset: const Offset(0, -10),
            duration: const Duration(milliseconds: 420),
            child: _Header(
              conversation: c,
              viewerId: user.id,
              showBack: widget.showBack,
              onBack: () => _back(context, user.isAgent),
              onReport: () => c.isAgentSide(user.id)
                  ? reportCustomer(
                      context,
                      ref,
                      customerId: c.customerId,
                      customerName: c.customerName,
                    )
                  : reportAgent(
                      context,
                      ref,
                      agentId: c.agentId,
                      agentName: c.agentName,
                    ),
            ),
          ),
          Divider(height: 1, color: context.tokens.border),
          if (c.propertyId != null) ...[
            Reveal(
              delay: const Duration(milliseconds: 90),
              offset: const Offset(0, -8),
              duration: const Duration(milliseconds: 420),
              child: _ListingStrip(conversation: c),
            ),
            Divider(height: 1, color: context.tokens.border),
          ],
          Expanded(
            child: messages.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  children: [
                    SkeletonBox(height: 48),
                    SizedBox(height: 12),
                    SkeletonBox(height: 48),
                  ],
                ),
              ),
              error: (e, _) => InlineRetry(
                message: describeError(e),
                onRetry: () =>
                    ref.invalidate(messagesProvider(widget.conversationId)),
              ),
              data: (list) {
                // Drop confirmations once the live stream has them.
                final ids = {for (final m in list) m.id};
                _confirmed.removeWhere((id, _) => ids.contains(id));
                final all = [...list, ..._confirmed.values];
                final settled = _settled ??= {for (final m in all) m.id};
                return _MessageList(
                  messages: all,
                  outgoing: _outgoing,
                  localImages: _localImages,
                  viewerId: user.id,
                  settledIds: settled,
                  onRetry: _deliver,
                  onDiscard: (o) => setState(() => _outgoing.remove(o)),
                );
              },
            ),
          ),
          Divider(height: 1, color: context.tokens.border),
          _Composer(
            controller: _input,
            focusNode: _focus,
            error: _inputError,
            pending: _pending,
            onAttach: _attach,
            onRemovePending: () => setState(() => _pending = null),
            onSend: _send,
          ),
        ],
      ),
    );
  }

  void _back(BuildContext context, bool isAgent) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(isAgent ? RoutePaths.agentMessages : RoutePaths.messages);
    }
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.conversation,
    required this.viewerId,
    required this.showBack,
    required this.onBack,
    required this.onReport,
  });

  final Conversation conversation;
  final String viewerId;
  final bool showBack;
  final VoidCallback onBack;

  /// Reports the other person: the customer, or the agent.
  final VoidCallback onReport;

  @override
  Widget build(BuildContext context) {
    final c = conversation;
    final agentSide = c.isAgentSide(viewerId);
    final compact = context.isMobile;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        showBack ? AppSpacing.sm : AppSpacing.xl,
        compact ? AppSpacing.md : AppSpacing.lg,
        AppSpacing.md,
        compact ? AppSpacing.md : AppSpacing.lg,
      ),
      child: Row(
        children: [
          if (showBack) ...[
            IconButton(
              tooltip: 'Back',
              onPressed: onBack,
              color: context.tokens.textSecondary,
              icon: const Icon(Icons.arrow_back_rounded),
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
          Container(
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: context.tokens.border, width: 1.5),
            ),
            child: CounterpartAvatar(
              conversation: c,
              viewerId: viewerId,
              radius: compact ? 22 : 26,
            ),
          ),
          const SizedBox(width: AppSpacing.md + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  c.counterpartName(viewerId),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.titleMedium?.copyWith(fontSize: 17),
                ),
                const SizedBox(height: 2),
                Text(
                  agentSide ? 'Customer' : 'Agent',
                  style: context.text.bodyMedium,
                ),
              ],
            ),
          ),
          if (!agentSide)
            IconButton(
              tooltip: 'Agent profile',
              color: context.tokens.textSecondary,
              onPressed: () => context.pushNamed(
                RouteNames.agentProfile,
                pathParameters: {'id': c.agentId},
              ),
              icon: const Icon(Icons.person_outline_rounded),
            ),
          IconButton(
            key: const Key('chat-report'),
            tooltip: agentSide ? 'Report customer' : 'Report agent',
            color: context.tokens.textSecondary,
            onPressed: onReport,
            icon: const Icon(Icons.flag_outlined),
          ),
        ],
      ),
    );
  }
}

/// The listing a conversation is about, pinned under the header.
class _ListingStrip extends StatefulWidget {
  const _ListingStrip({required this.conversation});
  final Conversation conversation;

  @override
  State<_ListingStrip> createState() => _ListingStripState();
}

class _ListingStripState extends State<_ListingStrip> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.conversation;
    final id = c.propertyId;
    if (id == null) return const SizedBox.shrink();
    final bg = context.isDark
        ? context.tokens.imagePlaceholder
        : const Color(0xFFF6F6F4);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: () => context.push(RoutePaths.property(id)),
        child: AnimatedContainer(
          duration: AppDurations.medium,
          color: _hover ? Color.lerp(bg, context.tokens.border, 0.5) : bg,
          padding: EdgeInsets.symmetric(
            horizontal: context.isMobile ? AppSpacing.lg : AppSpacing.xl,
            vertical: AppSpacing.md + 2,
          ),
          child: Row(
            children: [
              SizedBox(
                width: 76,
                height: 54,
                child: AppNetworkImage(
                  c.propertyImageUrl ?? '',
                  borderRadius: AppRadius.brSm,
                ),
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.propertyTitle ?? 'Listing',
                      style: context.text.titleSmall?.copyWith(fontSize: 15),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text.rich(
                      TextSpan(
                        children: [
                          const TextSpan(text: 'Property enquiry · '),
                          TextSpan(
                            text: 'view listing',
                            style: TextStyle(
                              color: _hover ? context.colors.primary : null,
                              decoration: _hover
                                  ? TextDecoration.underline
                                  : null,
                            ),
                          ),
                        ],
                      ),
                      style: context.text.bodyMedium,
                    ),
                  ],
                ),
              ),
              AnimatedSlide(
                duration: AppDurations.medium,
                offset: Offset(_hover ? 0.25 : 0, 0),
                child: Icon(
                  Icons.chevron_right_rounded,
                  color: context.tokens.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MessageList extends StatelessWidget {
  const _MessageList({
    required this.messages,
    required this.outgoing,
    required this.localImages,
    required this.viewerId,
    required this.settledIds,
    required this.onRetry,
    required this.onDiscard,
  });

  final List<ChatMessage> messages;
  final List<_Outgoing> outgoing;
  final Map<String, Uint8List> localImages;
  final String viewerId;

  /// Messages that were already on screen (or replace a local bubble);
  /// everything else animates in.
  final Set<String> settledIds;
  final ValueChanged<_Outgoing> onRetry;
  final ValueChanged<_Outgoing> onDiscard;

  @override
  Widget build(BuildContext context) {
    final sorted = [...messages]
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final items = <Widget>[];
    DateTime? lastDay;
    void dayHeader(DateTime t) {
      final local = t.toLocal();
      final day = DateTime(local.year, local.month, local.day);
      if (day != lastDay) {
        items.add(_DaySeparator(day: day));
        lastDay = day;
      }
    }

    for (final m in sorted) {
      dayHeader(m.createdAt);
      final mine = m.senderId == viewerId;
      items.add(
        _Bubble(
          key: Key('message-${m.id}'),
          body: m.body,
          imageUrl: m.imageUrl,
          imageBytes: localImages[m.id],
          hasImage: m.hasImage,
          time: m.createdAt,
          mine: mine,
          animate: !settledIds.contains(m.id),
          state: mine
              ? (m.isRead ? DeliveryState.read : DeliveryState.sent)
              : null,
        ),
      );
    }
    for (final o in outgoing) {
      dayHeader(o.createdAt);
      items.add(
        _Bubble(
          key: Key('outgoing-${o.localId}'),
          body: o.body,
          imageBytes: o.image?.bytes,
          hasImage: o.image != null,
          time: o.createdAt,
          mine: true,
          animate: true,
          state: o.failed ? DeliveryState.failed : DeliveryState.sending,
          error: o.error,
          onRetry: () => onRetry(o),
          onDiscard: () => onDiscard(o),
        ),
      );
    }

    if (items.isEmpty) {
      return const Center(
        child: SingleChildScrollView(
          child: EmptyState(
            icon: Icons.chat_bubble_outline_rounded,
            title: 'No messages yet',
            message: 'Say hello to start the conversation.',
          ),
        ),
      );
    }

    // Reversed so the newest message sits at the bottom and stays in view.
    final reversed = items.reversed.toList();
    final side = context.isMobile ? AppSpacing.lg : AppSpacing.xl + 4;
    return ListView.builder(
      reverse: true,
      padding: EdgeInsets.fromLTRB(side, AppSpacing.lg, side, AppSpacing.lg),
      itemCount: reversed.length,
      itemBuilder: (_, i) => reversed[i],
    );
  }
}

class _DaySeparator extends StatelessWidget {
  const _DaySeparator({required this.day});
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final label = day == today
        ? 'Today'
        : today.difference(day).inDays == 1
        ? 'Yesterday'
        : Formatters.date(day);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Row(
        children: [
          Expanded(child: Divider(color: context.tokens.border)),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: context.colors.surface,
              borderRadius: AppRadius.brPill,
              border: Border.all(color: context.tokens.border),
            ),
            child: Text(label, style: context.text.labelSmall),
          ),
          Expanded(child: Divider(color: context.tokens.border)),
        ],
      ),
    );
  }
}

class _Bubble extends StatefulWidget {
  const _Bubble({
    super.key,
    required this.body,
    required this.time,
    required this.mine,
    this.imageUrl,
    this.imageBytes,
    this.hasImage = false,
    this.animate = false,
    this.state,
    this.error,
    this.onRetry,
    this.onDiscard,
  });

  final String body;
  final DateTime time;
  final bool mine;

  /// Photo to show: local bytes when this device sent it, else the URL.
  final String? imageUrl;
  final Uint8List? imageBytes;
  final bool hasImage;
  final bool animate;
  final DeliveryState? state;
  final String? error;
  final VoidCallback? onRetry;
  final VoidCallback? onDiscard;

  @override
  State<_Bubble> createState() => _BubbleState();
}

class _BubbleState extends State<_Bubble> with SingleTickerProviderStateMixin {
  late final AnimationController _in = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
    value: widget.animate ? 0 : 1,
  );

  @override
  void initState() {
    super.initState();
    if (widget.animate) _in.forward();
  }

  @override
  void dispose() {
    _in.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mine = widget.mine;
    final state = widget.state;
    final failed = state == DeliveryState.failed;
    final sending = state == DeliveryState.sending;
    final incomingBg = context.isDark
        ? context.tokens.imagePlaceholder
        : const Color(0xFFF6F6F4);
    final bg = mine ? context.colors.primary : incomingBg;
    final fg = mine ? context.colors.onPrimary : context.tokens.textPrimary;
    final meta = mine
        ? context.colors.onPrimary.withValues(alpha: 0.72)
        : context.tokens.textSecondary;
    final (IconData? icon, String? label) = switch (state) {
      DeliveryState.sending => (Icons.schedule_rounded, 'Sending…'),
      DeliveryState.failed => (Icons.error_outline_rounded, 'Not sent'),
      DeliveryState.sent => (Icons.done_rounded, 'Sent'),
      DeliveryState.read => (Icons.done_all_rounded, 'Read'),
      null => (null, null),
    };
    final width = MediaQuery.sizeOf(context).width;
    final maxWidth = (width * (context.isMobile ? 0.8 : 0.62)).clamp(0, 520.0);
    final metaStyle = context.text.bodySmall?.copyWith(
      color: meta,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    final metaRow = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(Formatters.time(widget.time.toLocal()), style: metaStyle),
        if (icon != null) ...[
          Text(' · ', style: metaStyle),
          Icon(
            icon,
            size: 13,
            color: failed ? context.colors.error : meta,
            semanticLabel: label,
          ),
          const SizedBox(width: 3),
          ExcludeSemantics(
            child: Text(
              label!,
              style: metaStyle?.copyWith(
                color: failed ? context.colors.error : null,
              ),
            ),
          ),
        ],
      ],
    );
    final text = widget.body.isEmpty
        ? null
        : SelectableText(
            widget.body,
            style: context.text.bodyLarge?.copyWith(color: fg, height: 1.55),
          );

    final bubble = Container(
      padding: widget.hasImage
          ? const EdgeInsets.all(5)
          : const EdgeInsets.fromLTRB(18, 13, 18, 11),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(22),
        border: failed ? Border.all(color: context.colors.error) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: widget.hasImage
            ? [
                _ChatPhoto(
                  url: widget.imageUrl,
                  bytes: widget.imageBytes,
                  uploading: sending,
                  width: (maxWidth.toDouble() - 10).clamp(160.0, 300.0),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(13, 8, 13, 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (text != null) ...[text, const SizedBox(height: 4)],
                      metaRow,
                    ],
                  ),
                ),
              ]
            : [?text, const SizedBox(height: 6), metaRow],
      ),
    );

    final content = Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth.toDouble()),
        child: Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md + 2),
          child: Column(
            crossAxisAlignment: mine
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            children: [
              AnimatedOpacity(
                duration: AppDurations.medium,
                opacity: sending || failed ? 0.7 : 1,
                child: bubble,
              ),
              if (failed) ...[
                if (widget.error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      widget.error!,
                      style: context.text.labelSmall?.copyWith(
                        color: context.colors.error,
                      ),
                    ),
                  ),
                Wrap(
                  children: [
                    TextButton(
                      onPressed: widget.onRetry,
                      child: const Text('Retry'),
                    ),
                    TextButton(
                      onPressed: widget.onDiscard,
                      child: const Text('Discard'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );

    if (reduceMotion(context)) return content;
    final curved = CurvedAnimation(parent: _in, curve: Curves.easeOutBack);
    return AnimatedBuilder(
      animation: _in,
      child: content,
      builder: (context, child) {
        final v = curved.value;
        final t = _in.value;
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset((mine ? 24 : -24) * (1 - v), 12 * (1 - v)),
            child: Transform.scale(
              scale: 0.92 + 0.08 * v,
              alignment: mine ? Alignment.bottomRight : Alignment.bottomLeft,
              child: child,
            ),
          ),
        );
      },
    );
  }
}

/// A photo in a chat bubble. Tapping opens it full screen.
class _ChatPhoto extends StatelessWidget {
  const _ChatPhoto({
    required this.url,
    required this.bytes,
    required this.uploading,
    required this.width,
  });

  final String? url;
  final Uint8List? bytes;
  final bool uploading;
  final double width;

  /// Where the full-size photo comes from, or null if it isn't available.
  ImageProvider? get _source {
    if (bytes != null) return MemoryImage(bytes!);
    final u = url;
    if (u == null || u.isEmpty) return null;
    if (MemoryImageStore.isMemoryUrl(u)) {
      final b = MemoryImageStore.get(u);
      return b == null ? null : MemoryImage(b);
    }
    return NetworkImage(u);
  }

  @override
  Widget build(BuildContext context) {
    final source = _source;
    final image = bytes != null
        ? Image.memory(bytes!, fit: BoxFit.cover, gaplessPlayback: true)
        : AppNetworkImage(url ?? '');
    return Semantics(
      image: true,
      label: 'Photo',
      button: source != null && !uploading,
      child: GestureDetector(
        onTap: source == null || uploading
            ? null
            : () => showChatPhoto(context, source),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: SizedBox(
            width: width,
            height: width * 0.78,
            child: Stack(
              fit: StackFit.expand,
              children: [
                image,
                IgnorePointer(
                  child: AnimatedOpacity(
                    duration: AppDurations.medium,
                    opacity: uploading ? 1 : 0,
                    child: const ColoredBox(
                      color: Color(0x66000000),
                      child: Center(
                        child: SizedBox.square(
                          dimension: 30,
                          child: CircularProgressIndicator.adaptive(
                            strokeWidth: 2.5,
                            valueColor: AlwaysStoppedAnimation(Colors.white),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens [source] full screen, above any side navigation, on the root
/// navigator.
Future<void> showChatPhoto(BuildContext context, ImageProvider source) =>
    Navigator.of(context, rootNavigator: true).push(
      PageRouteBuilder<void>(
        opaque: false,
        barrierDismissible: true,
        barrierLabel: 'Close photo',
        transitionDuration: const Duration(milliseconds: 260),
        reverseTransitionDuration: const Duration(milliseconds: 200),
        pageBuilder: (_, _, _) => _PhotoViewer(source: source),
        transitionsBuilder: (context, a, _, child) {
          final curved = CurvedAnimation(
            parent: a,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: reduceMotion(context)
                ? child
                : ScaleTransition(
                    scale: Tween(begin: 0.96, end: 1.0).animate(curved),
                    child: child,
                  ),
          );
        },
      ),
    );

/// Full-screen photo: fitted to the screen, pinch or scroll to zoom,
/// double-tap to zoom in and out. Escape or the close button dismisses it.
class _PhotoViewer extends StatefulWidget {
  const _PhotoViewer({required this.source});

  final ImageProvider source;

  @override
  State<_PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<_PhotoViewer> {
  final _zoom = TransformationController();
  TapDownDetails? _doubleTap;

  @override
  void dispose() {
    _zoom.dispose();
    super.dispose();
  }

  void _close() => Navigator.of(context).pop();

  void _toggleZoom() {
    if (_zoom.value.getMaxScaleOnAxis() > 1.01) {
      _zoom.value = Matrix4.identity();
      return;
    }
    final p = _doubleTap?.localPosition ?? Offset.zero;
    const scale = 2.5;
    _zoom.value = Matrix4.identity()
      ..translateByDouble(-p.dx * (scale - 1), -p.dy * (scale - 1), 0, 1)
      ..scaleByDouble(scale, scale, 1, 1);
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): _close},
      child: Focus(
        autofocus: true,
        child: Material(
          key: const Key('chat-photo-viewer'),
          color: Colors.black.withValues(alpha: 0.94),
          child: Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  onDoubleTapDown: (d) => _doubleTap = d,
                  onDoubleTap: _toggleZoom,
                  child: InteractiveViewer(
                    transformationController: _zoom,
                    minScale: 1,
                    maxScale: 5,
                    child: SizedBox.expand(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Image(
                          image: widget.source,
                          fit: BoxFit.contain,
                          gaplessPlayback: true,
                          semanticLabel: 'Photo',
                          loadingBuilder: (_, child, progress) =>
                              progress == null
                              ? child
                              : const Center(
                                  child: CircularProgressIndicator.adaptive(
                                    valueColor: AlwaysStoppedAnimation(
                                      Colors.white,
                                    ),
                                  ),
                                ),
                          errorBuilder: (_, _, _) => const Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.broken_image_outlined,
                                  color: Colors.white70,
                                  size: 40,
                                ),
                                SizedBox(height: AppSpacing.sm),
                                Text(
                                  'This photo couldn’t be loaded.',
                                  style: TextStyle(color: Colors.white70),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: IconButton.filledTonal(
                      key: const Key('close-chat-photo'),
                      tooltip: 'Close photo',
                      onPressed: _close,
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.focusNode,
    required this.error,
    required this.onSend,
    required this.onAttach,
    required this.onRemovePending,
    this.pending,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String? error;
  final VoidCallback onSend;
  final VoidCallback onAttach;
  final VoidCallback onRemovePending;

  /// Photo waiting to be sent, previewed above the field.
  final PickedFile? pending;

  @override
  Widget build(BuildContext context) {
    final side = context.isMobile ? AppSpacing.lg : AppSpacing.xl;
    final radius = BorderRadius.circular(28);
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: c, width: w),
    );
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          side,
          AppSpacing.md + 2,
          side,
          AppSpacing.md + 2,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AnimatedSize(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              alignment: Alignment.bottomLeft,
              child: pending == null
                  ? const SizedBox(width: double.infinity)
                  : _PendingPhoto(file: pending!, onRemove: onRemovePending),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: PressScale(
                    scale: 0.9,
                    child: Tooltip(
                      message: 'Attach a photo',
                      child: Material(
                        key: const Key('chat-attach'),
                        color: context.colors.surface,
                        shape: CircleBorder(
                          side: BorderSide(color: context.tokens.border),
                        ),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: onAttach,
                          child: SizedBox.square(
                            dimension: 54,
                            child: Icon(
                              Icons.add_photo_alternate_outlined,
                              color: context.tokens.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: CallbackShortcuts(
                    bindings: {
                      // Enter sends on desktop and web; Shift+Enter adds a line.
                      const SingleActivator(LogicalKeyboardKey.enter): onSend,
                    },
                    child: TextField(
                      key: const Key('chat-input'),
                      controller: controller,
                      focusNode: focusNode,
                      minLines: 1,
                      maxLines: 5,
                      maxLength: MessageValidator.maxLength,
                      textCapitalization: TextCapitalization.sentences,
                      style: context.text.bodyLarge,
                      decoration: InputDecoration(
                        hintText: pending == null
                            ? 'Write a message…'
                            : 'Add a caption…',
                        counterText: '',
                        errorText: error,
                        filled: true,
                        fillColor: context.colors.surface,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 16,
                        ),
                        border: border(context.tokens.border),
                        enabledBorder: border(context.tokens.border),
                        focusedBorder: border(context.colors.primary, 1.5),
                        errorBorder: border(context.colors.error),
                        focusedErrorBorder: border(context.colors.error, 1.5),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: controller,
                  builder: (context, value, _) {
                    final ready =
                        value.text.trim().isNotEmpty || pending != null;
                    return PressScale(
                      scale: 0.9,
                      child: Tooltip(
                        message: 'Send',
                        child: Material(
                          key: const Key('chat-send'),
                          color: Colors.transparent,
                          shape: const CircleBorder(),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: onSend,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 260),
                              curve: Curves.easeOutCubic,
                              width: 54,
                              height: 54,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: ready
                                    ? context.colors.primary
                                    : context.colors.primary.withValues(
                                        alpha: 0.38,
                                      ),
                                boxShadow: ready
                                    ? [
                                        BoxShadow(
                                          color: context.colors.primary
                                              .withValues(alpha: 0.3),
                                          blurRadius: 14,
                                          offset: const Offset(0, 6),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: AnimatedRotation(
                                turns: ready ? -0.08 : 0,
                                duration: const Duration(milliseconds: 260),
                                child: Icon(
                                  Icons.send_outlined,
                                  size: 22,
                                  color: context.colors.onPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The chosen photo above the composer, before it is sent.
class _PendingPhoto extends StatelessWidget {
  const _PendingPhoto({required this.file, required this.onRemove});

  final PickedFile file;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final kb = file.sizeInBytes / 1024;
    final size = kb >= 1024
        ? '${(kb / 1024).toStringAsFixed(1)} MB'
        : '${kb.round()} KB';
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Reveal(
        offset: const Offset(0, 12),
        scale: 0.92,
        duration: const Duration(milliseconds: 360),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Container(
            key: const Key('chat-pending-photo'),
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: context.tokens.subtleSurface,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(13),
                  child: Image.memory(
                    file.bytes,
                    width: 64,
                    height: 64,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Photo ready', style: context.text.titleSmall),
                    Text(size, style: context.text.bodySmall),
                  ],
                ),
                const SizedBox(width: AppSpacing.sm),
                IconButton(
                  tooltip: 'Remove photo',
                  onPressed: onRemove,
                  icon: const Icon(Icons.close_rounded, size: 20),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
