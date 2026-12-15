import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/feedback_widgets.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../core/widgets/responsive_layout.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../shared/enums/notification_type.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/models/app_notification.dart';
import '../../../authentication/providers/auth_providers.dart';
import '../../domain/notification_repository.dart';
import '../../providers/notification_providers.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  NotificationType? _filter;

  Future<void> _open(AppNotification n) async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    if (!n.isRead) {
      try {
        await ref.read(notificationRepositoryProvider).markRead(user.id, n.id);
      } catch (_) {
        // Opening still works; the dot remains until the next attempt.
      }
    }
    final route = safeNotificationRoute(n.route);
    if (route != null && mounted) unawaited(context.push(route));
  }

  Future<void> _markAll() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    try {
      await ref.read(notificationRepositoryProvider).markAllRead(user.id);
    } catch (e) {
      if (mounted) context.showSnack(describeError(e), isError: true);
    }
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      final user = ref.read(currentUserProvider);
      context.go(
        user?.isAgent ?? false ? RoutePaths.agentDashboard : RoutePaths.home,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final notifications = ref.watch(notificationsProvider);
    final unread = ref.watch(unreadNotificationsProvider);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          onPressed: _back,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text('Notifications'),
        actions: [
          if (unread > 0)
            TextButton(
              key: const Key('mark-all-read'),
              onPressed: _markAll,
              child: const Text('Mark all read'),
            ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: ContentContainer(
        maxWidth: 760,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Row(
                children: [
                  ChoiceChip(
                    label: const Text('All'),
                    selected: _filter == null,
                    onSelected: (_) => setState(() => _filter = null),
                  ),
                  for (final t in NotificationType.values)
                    Padding(
                      padding: const EdgeInsets.only(left: AppSpacing.sm),
                      child: ChoiceChip(
                        label: Text(t.label),
                        selected: _filter == t,
                        onSelected: (_) =>
                            setState(() => _filter = _filter == t ? null : t),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: notifications.when(
                loading: () => const Column(
                  children: [
                    SkeletonBox(height: 72),
                    SizedBox(height: 12),
                    SkeletonBox(height: 72),
                  ],
                ),
                error: (e, _) => InlineRetry(
                  message: describeError(e),
                  onRetry: () => ref.invalidate(notificationsProvider),
                ),
                data: (all) {
                  final items = _filter == null
                      ? all
                      : all.where((n) => n.type == _filter).toList();
                  if (items.isEmpty) {
                    return const Center(
                      child: EmptyState(
                        icon: Icons.notifications_none_rounded,
                        title: 'You’re all caught up',
                        message: 'Updates about messages, listings, inspections, verification and subscriptions appear here.',
                      ),
                    );
                  }
                  final rows = <Object>[];
                  String? group;
                  for (final n in items) {
                    final g = _dayGroup(n.createdAt);
                    if (g != group) rows.add(group = g);
                    rows.add(n);
                  }
                  return SwitchFade(
                    trigger: _filter ?? 'all',
                    child: ListView.builder(
                      padding: const EdgeInsets.only(bottom: AppSpacing.huge),
                      itemCount: rows.length,
                      itemBuilder: (_, i) => switch (rows[i]) {
                        final String label => Padding(
                          padding: EdgeInsets.fromLTRB(
                            4,
                            i == 0 ? AppSpacing.xs : AppSpacing.lg,
                            4,
                            AppSpacing.sm,
                          ),
                          child: Text(
                            label,
                            style: context.text.labelLarge?.copyWith(
                              color: context.tokens.textSecondary,
                            ),
                          ),
                        ),
                        final AppNotification n => Reveal(
                          key: ValueKey(n.id),
                          delay: Duration(milliseconds: 50 * (i % 8)),
                          child: Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.xs,
                            ),
                            child: _NotificationTile(
                              notification: n,
                              onTap: () => _open(n),
                            ),
                          ),
                        ),
                        _ => const SizedBox.shrink(),
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _dayGroup(DateTime at, {DateTime? now}) {
  final ref = now ?? DateTime.now();
  final local = at.toLocal();
  final today = DateTime(ref.year, ref.month, ref.day);
  final days = today
      .difference(DateTime(local.year, local.month, local.day))
      .inDays;
  return switch (days) {
    <= 0 => 'Today',
    1 => 'Yesterday',
    < 7 => 'This week',
    _ => 'Earlier',
  };
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.notification, required this.onTap});

  final AppNotification notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final n = notification;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: n.isRead ? Colors.transparent : context.tokens.subtleSurface,
        borderRadius: AppRadius.brMd,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: Key('notification-${n.id}'),
          borderRadius: AppRadius.brMd,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: n.isRead
                        ? context.tokens.subtleSurface
                        : context.colors.surface,
                    borderRadius: AppRadius.brSm,
                  ),
                  child: Icon(
                    n.type.icon,
                    size: 19,
                    color: context.colors.primary,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        n.title,
                        style: context.text.titleSmall?.copyWith(
                          fontWeight: n.isRead
                              ? FontWeight.w500
                              : FontWeight.w700,
                        ),
                      ),
                      if (n.body.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          n.body,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.bodySmall,
                        ),
                      ],
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        '${n.type.label}, ${Formatters.relativeDate(n.createdAt).toLowerCase()} at ${Formatters.time(n.createdAt.toLocal())}',
                        style: context.text.labelSmall,
                      ),
                    ],
                  ),
                ),
                AnimatedScale(
                  scale: n.isRead ? 0 : 1,
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutBack,
                  child: Padding(
                    padding: const EdgeInsets.only(
                      left: AppSpacing.sm,
                      top: AppSpacing.xs,
                    ),
                    child: Icon(
                      Icons.circle,
                      size: 10,
                      color: context.colors.primary,
                      semanticLabel: n.isRead ? null : 'Unread',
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
