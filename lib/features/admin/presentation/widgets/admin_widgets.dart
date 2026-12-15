import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/count_badge.dart';
import '../../../../core/widgets/feedback_widgets.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../providers/admin_providers.dart';

/// Page frame for admin sections: title, subtitle, actions, then content.
class AdminPage extends StatelessWidget {
  const AdminPage({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
    this.filters,
    required this.child,
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final Widget? filters;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final gutter = context.pageGutter;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        gutter,
        AppSpacing.xl,
        gutter,
        AppSpacing.huge,
      ),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1280),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: AppSpacing.lg,
                runSpacing: AppSpacing.md,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: context.isMobile
                            ? context.text.headlineSmall
                            : context.text.headlineMedium,
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(subtitle!, style: context.text.bodyMedium),
                      ],
                    ],
                  ),
                  if (actions.isNotEmpty)
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: actions,
                    ),
                ],
              ),
              if (filters != null) ...[
                const SizedBox(height: AppSpacing.lg),
                filters!,
              ],
              const SizedBox(height: AppSpacing.lg),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

/// Loading, error and empty handling for an admin list.
class AdminAsync<T> extends StatelessWidget {
  const AdminAsync({
    super.key,
    required this.value,
    required this.onRetry,
    required this.builder,
    this.isEmpty,
    this.emptyTitle = 'Nothing here',
    this.emptyMessage = 'Nothing matches the current filters.',
    this.emptyIcon = Icons.inbox_outlined,
  });

  final AsyncValue<T> value;
  final VoidCallback onRetry;
  final Widget Function(T data) builder;
  final bool Function(T data)? isEmpty;
  final String emptyTitle;
  final String emptyMessage;
  final IconData emptyIcon;

  @override
  Widget build(BuildContext context) => value.when(
    skipLoadingOnRefresh: true,
    loading: () => const Column(
      children: [
        SkeletonBox(height: 72),
        SizedBox(height: AppSpacing.md),
        SkeletonBox(height: 72),
        SizedBox(height: AppSpacing.md),
        SkeletonBox(height: 72),
      ],
    ),
    error: (e, _) => InlineRetry(message: describeError(e), onRetry: onRetry),
    data: (d) => (isEmpty?.call(d) ?? false)
        ? EmptyState(icon: emptyIcon, title: emptyTitle, message: emptyMessage)
        : builder(d),
  );
}

class AdminCard extends StatelessWidget {
  const AdminCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
  });
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  // A Material (not a coloured box) so list tiles inside paint their ink
  // and selection on the card.
  Widget build(BuildContext context) => Material(
    color: context.colors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: AppRadius.brLg,
      side: BorderSide(color: context.tokens.border),
    ),
    clipBehavior: Clip.antiAlias,
    child: Padding(padding: padding, child: child),
  );
}

/// A row in an admin list: leading, title/subtitle/meta, actions. Actions
/// wrap below the text on narrow screens.
class AdminRow extends StatelessWidget {
  const AdminRow({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    this.meta = const [],
    this.actions = const [],
  });

  final Widget? leading;
  final String title;
  final String? subtitle;
  final List<Widget> meta;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: context.text.titleSmall,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        if (subtitle != null && subtitle!.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            subtitle!,
            style: context.text.bodySmall,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
        if (meta.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: meta,
          ),
        ],
      ],
    );
    final actionBar = Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      alignment: WrapAlignment.end,
      children: actions,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: AdminCard(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: LayoutBuilder(
          builder: (context, c) {
            final wide = c.maxWidth >= 720;
            final head = Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (leading != null) ...[
                  leading!,
                  const SizedBox(width: AppSpacing.md),
                ],
                Expanded(child: text),
                if (wide && actions.isNotEmpty) ...[
                  const SizedBox(width: AppSpacing.md),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: c.maxWidth * 0.5),
                    child: actionBar,
                  ),
                ],
              ],
            );
            if (wide || actions.isEmpty) return head;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                head,
                const SizedBox(height: AppSpacing.sm),
                Align(alignment: Alignment.centerRight, child: actionBar),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// A filter segment's label with how many items it holds, so the admin
/// sees every queue at a glance. Queues that need action ([alert]) show a
/// red badge; the rest a quiet number. No number while [count] is loading.
class FilterLabel extends StatelessWidget {
  const FilterLabel(this.label, {super.key, this.count, this.alert = false});

  final String label;
  final int? count;
  final bool alert;

  @override
  Widget build(BuildContext context) {
    final n = count;
    final show = n != null && (n > 0 || !alert);
    final fg = alert ? context.colors.onError : context.tokens.textSecondary;
    // Plain widgets only: SegmentedButton sizes segments from their
    // intrinsic width, which animated badges don't report reliably.
    // FittedBox shrinks rather than overflows if a segment is too narrow.
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          if (show) ...[
            const SizedBox(width: 6),
            Container(
              key: alert ? const Key('filter-alert-count') : null,
              constraints: const BoxConstraints(minWidth: 18),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: alert
                    ? context.colors.error
                    : context.tokens.textSecondary.withValues(alpha: 0.14),
                borderRadius: AppRadius.brPill,
              ),
              child: Text(
                badgeLabel(n),
                textAlign: TextAlign.center,
                style: context.text.labelSmall?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// How many of [items] fall under each filter value; `null` is "All".
Map<K?, int> countBy<T, K>(Iterable<T> items, K Function(T) keyOf) {
  final counts = <K?, int>{null: 0};
  for (final item in items) {
    final k = keyOf(item);
    counts[k] = (counts[k] ?? 0) + 1;
    counts[null] = counts[null]! + 1;
  }
  return counts;
}

class StatusPill extends StatelessWidget {
  const StatusPill(this.label, {super.key, this.color});
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.tokens.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        borderRadius: AppRadius.brPill,
      ),
      child: Text(
        label,
        style: context.text.labelSmall?.copyWith(
          color: c,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class AdminStatTile extends StatelessWidget {
  const AdminStatTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.hint,
    this.onTap,
    this.needsAttention = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final String? hint;
  final VoidCallback? onTap;

  /// Marks a queue that has items waiting: a gold edge and dot.
  final bool needsAttention;

  @override
  Widget build(BuildContext context) {
    final n = int.tryParse(value);
    final valueStyle = context.text.headlineMedium?.copyWith(
      fontWeight: FontWeight.w700,
    );
    return PressScale(
      scale: 0.985,
      child: Material(
        color: context.colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.brLg,
          side: BorderSide(
            color: needsAttention
                ? AppColors.accentGold.withValues(alpha: 0.7)
                : context.tokens.border,
            width: needsAttention ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: AppRadius.brLg,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: context.tokens.subtleSurface,
                        borderRadius: AppRadius.brSm,
                      ),
                      child: Icon(
                        icon,
                        size: 20,
                        color: context.colors.primary,
                      ),
                    ),
                    const Spacer(),
                    if (needsAttention)
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.accentGold,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                if (n == null)
                  Text(value, style: valueStyle)
                else
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: n.toDouble()),
                    duration: reduceMotion(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 900),
                    curve: Curves.easeOutCubic,
                    builder: (context, v, _) =>
                        Text('${v.round()}', style: valueStyle),
                  ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: context.text.bodyMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (hint != null)
                  Text(
                    hint!,
                    style: context.text.labelSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AdminSearchField extends StatefulWidget {
  const AdminSearchField({
    super.key,
    required this.hint,
    required this.onChanged,
  });
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  State<AdminSearchField> createState() => _AdminSearchFieldState();
}

class _AdminSearchFieldState extends State<AdminSearchField> {
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 420),
    child: TextField(
      key: const Key('admin-search'),
      decoration: InputDecoration(
        hintText: widget.hint,
        prefixIcon: const Icon(Icons.search_rounded),
        isDense: true,
      ),
      onChanged: (v) {
        _debounce?.cancel();
        _debounce = Timer(
          const Duration(milliseconds: 300),
          () => widget.onChanged(v),
        );
      },
    ),
  );
}

/// Runs an admin action, reports success or the backend's refusal, and
/// refreshes [refresh] afterwards.
Future<bool> runAdminAction(
  BuildContext context,
  WidgetRef ref,
  Future<Object?> Function() action, {
  required String success,
  List<ProviderOrFamily> refresh = const [],
}) async {
  try {
    await action();
    for (final p in refresh) {
      ref.invalidate(p);
    }
    // Any action can clear an item from a review queue.
    ref.invalidate(adminTaskCountsProvider);
    if (context.mounted) context.showSnack(success);
    return true;
  } catch (e) {
    if (context.mounted) context.showSnack(describeError(e), isError: true);
    return false;
  }
}

Future<bool> confirmAdmin(
  BuildContext context, {
  required String title,
  required String message,
  String confirm = 'Confirm',
  bool destructive = false,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('confirm-action'),
          style: destructive
              ? FilledButton.styleFrom(
                  backgroundColor: Theme.of(c).colorScheme.error,
                )
              : null,
          onPressed: () => Navigator.pop(c, true),
          child: Text(confirm),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Asks for a required reason. Returns null if cancelled.
Future<String?> askReason(
  BuildContext context, {
  required String title,
  required String label,
  required String confirm,
  required String? Function(String?) validator,
}) => showDialog<String>(
  context: context,
  builder: (_) => _ReasonDialog(
    title: title,
    label: label,
    confirm: confirm,
    validator: validator,
  ),
);

class _ReasonDialog extends StatefulWidget {
  const _ReasonDialog({
    required this.title,
    required this.label,
    required this.confirm,
    required this.validator,
  });
  final String title;
  final String label;
  final String confirm;
  final String? Function(String?) validator;

  @override
  State<_ReasonDialog> createState() => _ReasonDialogState();
}

class _ReasonDialogState extends State<_ReasonDialog> {
  final _form = GlobalKey<FormState>();
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: SizedBox(
      width: 420,
      child: Form(
        key: _form,
        child: TextFormField(
          key: const Key('reason-field'),
          controller: _text,
          autofocus: true,
          minLines: 3,
          maxLines: 5,
          maxLength: 500,
          decoration: InputDecoration(
            labelText: widget.label,
            alignLabelWithHint: true,
          ),
          validator: widget.validator,
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        key: const Key('confirm-reason'),
        onPressed: () {
          if (_form.currentState!.validate()) {
            Navigator.pop(context, _text.text.trim());
          }
        },
        child: Text(widget.confirm),
      ),
    ],
  );
}
