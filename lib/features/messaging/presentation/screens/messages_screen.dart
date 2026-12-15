import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/shell/app_top_bar.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/feedback_widgets.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/models/messaging.dart';
import '../../../agent/presentation/agent_shell.dart';
import '../../../authentication/providers/auth_providers.dart';
import '../../providers/messaging_providers.dart';
import '../widgets/chat_view.dart';
import '../widgets/conversation_tile.dart';

/// Customer inbox (a tab of the marketplace app).
class MessagesScreen extends StatelessWidget {
  const MessagesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final mobile = context.isMobile;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                context.pageGutter,
                mobile ? AppSpacing.md : AppSpacing.xl,
                context.pageGutter,
                mobile ? 0 : AppSpacing.xl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Reveal(
                    offset: const Offset(0, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Messages',
                          style:
                              (mobile
                                      ? context.text.headlineMedium
                                      : context.text.headlineLarge)
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.8,
                                  ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Ask about prices, book inspections and agree move-in dates directly with agents.',
                          style: context.text.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const Expanded(
                    child: Inbox(
                      emptyMessage: 'Contact an agent from any listing and your conversation will appear here.',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Agent inbox inside the agent workspace.
class AgentMessagesScreen extends StatelessWidget {
  const AgentMessagesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const AgentPage(
      title: 'Messages',
      subtitle: 'Conversations with customers about your listings.',
      scrollable: false,
      child: Inbox(
        emptyMessage: 'When a customer messages you about a listing, the conversation appears here.',
      ),
    );
  }
}

/// Conversation list, with the open conversation alongside it on desktop.
/// On smaller screens a conversation opens full screen at `/chat/:id`.
class Inbox extends ConsumerStatefulWidget {
  const Inbox({super.key, required this.emptyMessage});

  final String emptyMessage;

  @override
  ConsumerState<Inbox> createState() => _InboxState();
}

class _InboxState extends ConsumerState<Inbox> {
  final _search = TextEditingController();
  String? _selected;
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(Conversation c, String viewerId) {
    if (_query.isEmpty) return true;
    final q = _query.toLowerCase();
    return [
      c.counterpartName(viewerId),
      c.propertyTitle ?? '',
      c.lastMessage ?? '',
    ].any((s) => s.toLowerCase().contains(q));
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    if (user == null) return const SizedBox.shrink();
    final conversations = ref.watch(conversationsProvider);
    final split = context.isDesktop;
    final all = conversations.value ?? const <Conversation>[];

    final list = conversations.when(
      loading: () => ListView(
        padding: const EdgeInsets.only(top: AppSpacing.xs),
        children: const [
          SkeletonBox(height: 84),
          SizedBox(height: AppSpacing.md),
          SkeletonBox(height: 84),
        ],
      ),
      error: (e, _) => InlineRetry(
        message: describeError(e),
        onRetry: () => ref.invalidate(conversationsProvider),
      ),
      data: (items) {
        if (items.isEmpty) {
          return Center(
            child: SingleChildScrollView(
              child: EmptyState(
                icon: Icons.chat_bubble_outline_rounded,
                title: 'No conversations yet',
                message: widget.emptyMessage,
                actionLabel: user.isAgent ? null : 'Browse properties',
                onAction: user.isAgent
                    ? null
                    : () => context.goNamed(RouteNames.properties),
              ),
            ),
          );
        }
        final visible = [
          for (final c in items)
            if (_matches(c, user.id)) c,
        ];
        if (visible.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Text(
              'No conversations match “$_query”.',
              textAlign: TextAlign.center,
              style: context.text.bodyMedium,
            ),
          );
        }
        final selected = split ? (_selected ?? items.first.id) : null;
        return SwitchFade(
          trigger: _query,
          child: ListView.separated(
            // Room for the cards' soft shadows.
            padding: const EdgeInsets.fromLTRB(2, 4, 2, AppSpacing.xxl),
            itemCount: visible.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (_, i) {
              final c = visible[i];
              return Reveal(
                key: ValueKey(c.id),
                delay: Duration(milliseconds: 60 * (i % 8)),
                child: ConversationTile(
                  conversation: c,
                  viewerId: user.id,
                  selected: c.id == selected,
                  onTap: () => split
                      ? setState(() => _selected = c.id)
                      : context.push(RoutePaths.chat(c.id)),
                ),
              );
            },
          ),
        );
      },
    );

    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (all.isNotEmpty) ...[
          Reveal(
            delay: const Duration(milliseconds: 80),
            offset: const Offset(0, 10),
            child: _SearchField(
              controller: _search,
              onChanged: (v) => setState(() => _query = v.trim()),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        Expanded(child: list),
      ],
    );

    if (!split) return column;

    final open = _selected ?? (all.isEmpty ? null : all.first.id);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(width: 380, child: column),
        const SizedBox(width: AppSpacing.xl),
        Expanded(
          child: Reveal(
            delay: const Duration(milliseconds: 120),
            offset: const Offset(24, 0),
            child: ChatCard(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 320),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, a) => FadeTransition(
                  opacity: a,
                  child: SlideTransition(
                    position: Tween(
                      begin: const Offset(0.03, 0),
                      end: Offset.zero,
                    ).animate(a),
                    child: child,
                  ),
                ),
                child: open == null
                    ? const Center(
                        child: EmptyState(
                          icon: Icons.forum_outlined,
                          title: 'Select a conversation',
                          message: 'Your messages will appear here.',
                        ),
                      )
                    : ChatView(key: ValueKey(open), conversationId: open),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Rounded search box above the conversation list.
class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(20);
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: c, width: w),
    );
    return TextField(
      key: const Key('conversation-search'),
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      style: context.text.bodyLarge,
      decoration: InputDecoration(
        hintText: 'Search conversations',
        filled: true,
        fillColor: context.colors.surface,
        prefixIcon: Icon(
          Icons.search_rounded,
          color: context.tokens.textSecondary,
        ),
        suffixIcon: ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (_, value, _) => AnimatedSwitcher(
            duration: AppDurations.medium,
            transitionBuilder: (child, a) =>
                ScaleTransition(scale: a, child: child),
            child: value.text.isEmpty
                ? const SizedBox.shrink()
                : IconButton(
                    tooltip: 'Clear search',
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () {
                      controller.clear();
                      onChanged('');
                    },
                  ),
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 18),
        border: border(context.tokens.border),
        enabledBorder: border(context.tokens.border),
        focusedBorder: border(context.colors.primary, 1.5),
      ),
    );
  }
}

/// White rounded frame a conversation sits in.
class ChatCard extends StatelessWidget {
  const ChatCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: AppRadius.brXl,
        border: Border.all(color: context.tokens.border),
        boxShadow: AppShadows.md,
      ),
      child: child,
    );
  }
}

/// A single conversation, full screen (phones, tablets, deep links and
/// notification taps).
class ChatScreen extends StatelessWidget {
  const ChatScreen({super.key, required this.conversationId});

  final String conversationId;

  @override
  Widget build(BuildContext context) {
    final chat = ChatView(conversationId: conversationId, showBack: true);
    final mobile = context.isMobile;
    return Scaffold(
      appBar: mobile ? const AppTopBar() : null,
      body: SafeArea(
        top: !mobile,
        child: Padding(
          padding: mobile
              ? const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.xs,
                  AppSpacing.md,
                  AppSpacing.md,
                )
              : const EdgeInsets.all(AppSpacing.xl),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 860),
              child: Reveal(
                offset: const Offset(0, 24),
                scale: 0.98,
                child: ChatCard(child: chat),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
