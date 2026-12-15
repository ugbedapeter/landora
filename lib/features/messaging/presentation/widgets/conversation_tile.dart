import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/models/messaging.dart';

String _initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
  return parts.take(2).map((p) => p[0].toUpperCase()).join();
}

/// "14:05" today, "Mon" this week, otherwise "9 Dec".
String conversationTime(DateTime t, {DateTime? now}) {
  final ref = now ?? DateTime.now();
  final local = t.toLocal();
  final today = DateTime(ref.year, ref.month, ref.day);
  final day = DateTime(local.year, local.month, local.day);
  if (day == today) return Formatters.time(local);
  if (today.difference(day).inDays < 7) {
    return const [
      'Mon',
      'Tue',
      'Wed',
      'Thu',
      'Fri',
      'Sat',
      'Sun',
    ][local.weekday - 1];
  }
  return Formatters.shortDate(local);
}

class CounterpartAvatar extends StatelessWidget {
  const CounterpartAvatar({
    super.key,
    required this.conversation,
    required this.viewerId,
    this.radius = 22,
  });

  final Conversation conversation;
  final String viewerId;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final showsAgent = !conversation.isAgentSide(viewerId);
    final url = showsAgent ? conversation.agentAvatarUrl : null;
    if (url != null && url.isNotEmpty) {
      return ClipOval(
        child: SizedBox.square(
          dimension: radius * 2,
          child: AppNetworkImage(url),
        ),
      );
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: context.tokens.subtleSurface,
      child: Text(
        _initials(conversation.counterpartName(viewerId)),
        style: context.text.labelLarge?.copyWith(color: context.colors.primary),
      ),
    );
  }
}

/// Soft tints for initial avatars, picked by name so a person keeps theirs.
const _lightTints = [
  (Color(0xFFEFF6CF), Color(0xFF3A4A12)),
  (Color(0xFFE6F0E9), Color(0xFF103629)),
  (Color(0xFFF6ECDA), Color(0xFF5C4419)),
  (Color(0xFFE4EEF2), Color(0xFF1C3D4A)),
];

/// Rounded-square avatar on inbox cards: the agent's photo when there is
/// one, otherwise a tinted initial.
class _SquareAvatar extends StatelessWidget {
  const _SquareAvatar({required this.conversation, required this.viewerId});

  final Conversation conversation;
  final String viewerId;

  static const double size = 56;

  @override
  Widget build(BuildContext context) {
    final c = conversation;
    final radius = BorderRadius.circular(18);
    final url = c.isAgentSide(viewerId) ? null : c.agentAvatarUrl;
    if (url != null && url.isNotEmpty) {
      return SizedBox.square(
        dimension: size,
        child: AppNetworkImage(url, borderRadius: radius),
      );
    }
    final name = c.counterpartName(viewerId).trim();
    final (bg, fg) = context.isDark
        ? (context.tokens.subtleSurface, context.colors.primary)
        : _lightTints[name.hashCode.abs() % _lightTints.length];
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: bg, borderRadius: radius),
      child: Text(
        name.isEmpty ? '?' : name[0].toUpperCase(),
        style: context.text.titleLarge?.copyWith(
          color: fg,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

/// One conversation in the inbox, as a rounded card.
class ConversationTile extends StatefulWidget {
  const ConversationTile({
    super.key,
    required this.conversation,
    required this.viewerId,
    required this.onTap,
    this.selected = false,
  });

  final Conversation conversation;
  final String viewerId;
  final VoidCallback onTap;
  final bool selected;

  @override
  State<ConversationTile> createState() => _ConversationTileState();
}

class _ConversationTileState extends State<ConversationTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.conversation;
    final selected = widget.selected;
    final unread = c.unreadCount > 0;
    final mine = c.lastSenderId == widget.viewerId;
    final preview = c.lastMessage == null
        ? 'No messages yet'
        : '${mine ? 'You: ' : ''}${c.lastMessage}';
    final radius = BorderRadius.circular(24);
    final lifted = (_hover || selected) && !reduceMotion(context);

    return PressScale(
      scale: 0.98,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, lifted ? -2 : 0, 0),
        decoration: BoxDecoration(
          color: selected
              ? Color.lerp(
                  context.colors.surface,
                  context.tokens.subtleSurface,
                  0.6,
                )
              : context.colors.surface,
          borderRadius: radius,
          border: Border.all(
            color: selected ? context.colors.primary : context.tokens.border,
            width: selected ? 1.5 : 1,
          ),
          boxShadow: lifted ? AppShadows.md : AppShadows.sm,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: Key('conversation-${c.id}'),
            borderRadius: radius,
            onTap: widget.onTap,
            onHover: (v) => setState(() => _hover = v),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md + 2),
              child: Row(
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      _SquareAvatar(conversation: c, viewerId: widget.viewerId),
                      Positioned(
                        right: -3,
                        top: -3,
                        child: AnimatedScale(
                          scale: unread ? 1 : 0,
                          duration: AppDurations.slow,
                          curve: Curves.easeOutBack,
                          child: Container(
                            width: 14,
                            height: 14,
                            decoration: BoxDecoration(
                              color: AppColors.accentGold,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: context.colors.surface,
                                width: 2.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                c.counterpartName(widget.viewerId),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.text.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Text(
                              conversationTime(c.activityAt),
                              style: context.text.labelMedium?.copyWith(
                                color: unread
                                    ? context.colors.primary
                                    : context.tokens.textSecondary,
                                fontWeight: unread
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        if (c.propertyTitle != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            c.propertyTitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.labelSmall?.copyWith(
                              color: context.colors.primary,
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.xs),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                preview,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.text.bodyMedium?.copyWith(
                                  color: unread
                                      ? context.tokens.textPrimary
                                      : context.tokens.textSecondary,
                                  fontWeight: unread ? FontWeight.w600 : null,
                                ),
                              ),
                            ),
                            if (unread) ...[
                              const SizedBox(width: AppSpacing.sm),
                              Badge(
                                label: Text('${c.unreadCount}'),
                                backgroundColor: context.colors.primary,
                                textColor: context.colors.onPrimary,
                              ),
                            ],
                          ],
                        ),
                      ],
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
