import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';

/// Platform-native building blocks: iOS (and macOS) get Cupertino
/// dialogs, action sheets and pickers; Android, web and desktop keep
/// Material, which is Android's native look.
///
/// For simple controls prefer Flutter's own adaptive constructors
/// (`Switch.adaptive`, `Checkbox.adaptive`, `CircularProgressIndicator
/// .adaptive`, `RefreshIndicator.adaptive`); these helpers cover the
/// interactions that have no adaptive constructor.

/// True where Apple-style controls are expected. Follows the theme's
/// platform, so tests can switch it with `debugDefaultTargetPlatformOverride`.
bool useCupertino(BuildContext context) {
  final platform = Theme.of(context).platform;
  return platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;
}

/// One option in [showChoiceSheet].
class SheetAction<T> {
  const SheetAction({
    required this.label,
    required this.value,
    this.icon,
    this.destructive = false,
    this.key,
  });

  final String label;
  final T value;
  final IconData? icon;
  final bool destructive;
  final Key? key;
}

/// A list of choices: a Cupertino action sheet on iOS, a Material bottom
/// sheet elsewhere. Resolves to the chosen value, or null if dismissed.
Future<T?> showChoiceSheet<T>(
  BuildContext context, {
  required List<SheetAction<T>> actions,
  String? title,
  String? message,
  String cancelLabel = 'Cancel',
}) {
  if (useCupertino(context)) {
    return showCupertinoModalPopup<T>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: title == null ? null : Text(title),
        message: message == null ? null : Text(message),
        actions: [
          for (final a in actions)
            CupertinoActionSheetAction(
              key: a.key,
              isDestructiveAction: a.destructive,
              onPressed: () => Navigator.pop(context, a.value),
              child: Text(a.label),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.pop(context),
          child: Text(cancelLabel),
        ),
      ),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    showDragHandle: true,
    builder: (context) {
      final theme = Theme.of(context);
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null || message != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  0,
                  AppSpacing.xl,
                  AppSpacing.sm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (title != null)
                      Text(title, style: theme.textTheme.titleMedium),
                    if (message != null)
                      Text(message, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            for (final a in actions)
              ListTile(
                key: a.key,
                leading: a.icon == null
                    ? null
                    : Icon(
                        a.icon,
                        color: a.destructive ? theme.colorScheme.error : null,
                      ),
                title: Text(
                  a.label,
                  style: a.destructive
                      ? TextStyle(color: theme.colorScheme.error)
                      : null,
                ),
                onTap: () => Navigator.pop(context, a.value),
              ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      );
    },
  );
}

/// Yes/no confirmation: a Cupertino alert on iOS, a Material dialog
/// elsewhere. Resolves to true only when [confirmLabel] is tapped.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Cancel',
  bool destructive = false,
  Key? confirmKey,
  Key? cancelKey,
}) async {
  final ok = await showAdaptiveDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (context) {
      final cupertino = useCupertino(context);
      final scheme = Theme.of(context).colorScheme;
      return AlertDialog.adaptive(
        title: Text(title),
        content: Text(message),
        actions: cupertino
            ? [
                CupertinoDialogAction(
                  key: cancelKey,
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(cancelLabel),
                ),
                CupertinoDialogAction(
                  key: confirmKey,
                  isDefaultAction: !destructive,
                  isDestructiveAction: destructive,
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(confirmLabel),
                ),
              ]
            : [
                TextButton(
                  key: cancelKey,
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(cancelLabel),
                ),
                FilledButton(
                  key: confirmKey,
                  style: destructive
                      ? FilledButton.styleFrom(
                          backgroundColor: scheme.error,
                          foregroundColor: scheme.onError,
                        )
                      : null,
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(confirmLabel),
                ),
              ],
      );
    },
  );
  return ok ?? false;
}

/// A date picker: the iOS wheel on iOS, the Material calendar elsewhere.
/// Days for which [selectable] returns false can't be confirmed.
Future<DateTime?> pickDate(
  BuildContext context, {
  required DateTime initial,
  required DateTime first,
  required DateTime last,
  bool Function(DateTime day)? selectable,
  String? helpText,
  String unavailableMessage = 'This day isn’t available',
}) {
  if (!useCupertino(context)) {
    return showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
      selectableDayPredicate: selectable,
      helpText: helpText,
    );
  }
  return showCupertinoModalPopup<DateTime>(
    context: context,
    builder: (context) => _CupertinoDateSheet(
      initial: initial,
      first: first,
      last: last,
      selectable: selectable,
      title: helpText,
      unavailableMessage: unavailableMessage,
    ),
  );
}

class _CupertinoDateSheet extends StatefulWidget {
  const _CupertinoDateSheet({
    required this.initial,
    required this.first,
    required this.last,
    required this.selectable,
    required this.title,
    required this.unavailableMessage,
  });

  final DateTime initial;
  final DateTime first;
  final DateTime last;
  final bool Function(DateTime day)? selectable;
  final String? title;
  final String unavailableMessage;

  @override
  State<_CupertinoDateSheet> createState() => _CupertinoDateSheetState();
}

class _CupertinoDateSheetState extends State<_CupertinoDateSheet> {
  late DateTime _value = widget.initial;

  bool get _ok => widget.selectable?.call(_value) ?? true;

  @override
  Widget build(BuildContext context) {
    final bg = CupertinoColors.systemBackground.resolveFrom(context);
    return Container(
      height: 320,
      color: bg,
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Row(
              children: [
                CupertinoButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                Expanded(
                  child: Text(
                    _ok ? (widget.title ?? '') : widget.unavailableMessage,
                    textAlign: TextAlign.center,
                    style: CupertinoTheme.of(context).textTheme.textStyle
                        .copyWith(
                          fontSize: 14,
                          color: _ok
                              ? null
                              : CupertinoColors.systemRed.resolveFrom(context),
                        ),
                  ),
                ),
                CupertinoButton(
                  key: const Key('date-done'),
                  onPressed: _ok
                      ? () {
                          HapticFeedback.selectionClick();
                          Navigator.pop(
                            context,
                            DateTime(_value.year, _value.month, _value.day),
                          );
                        }
                      : null,
                  child: const Text(
                    'Done',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            Expanded(
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.date,
                initialDateTime: widget.initial,
                minimumDate: widget.first,
                maximumDate: widget.last,
                onDateTimeChanged: (d) => setState(() => _value = d),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
