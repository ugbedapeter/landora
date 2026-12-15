import 'package:material_ui/material_ui.dart';

import '../theme/app_dimensions.dart';
import 'motion.dart';

enum AppButtonVariant { primary, secondary, text }

/// Primary building block for actions. Handles the loading state so screens
/// never render a second spinner or double-submit.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.expand = false,
    this.compact = false,
  });

  const AppButton.secondary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.expand = false,
    this.compact = false,
  }) : variant = AppButtonVariant.secondary;

  const AppButton.text({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.expand = false,
    this.compact = false,
  }) : variant = AppButtonVariant.text;

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;
  final bool isLoading;

  /// Stretch to the parent's full width.
  final bool expand;

  /// Smaller height for toolbars and dense areas.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final spinnerColor = variant == AppButtonVariant.primary
        ? scheme.onPrimary
        : scheme.primary;

    final Widget child = isLoading
        ? SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator.adaptive(
              strokeWidth: 2.2,
              valueColor: AlwaysStoppedAnimation(spinnerColor),
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: AppDimensions.iconMd),
                const SizedBox(width: 8),
              ],
              Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
            ],
          );

    final height = compact
        ? AppDimensions.buttonHeightSmall
        : AppDimensions.buttonHeight;
    final style = ButtonStyle(
      minimumSize: WidgetStatePropertyAll(
        Size(expand ? double.infinity : 64, height),
      ),
      padding: compact
          ? const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 16))
          : null,
    );
    final effectiveOnPressed = isLoading ? null : onPressed;

    final button = switch (variant) {
      AppButtonVariant.primary => FilledButton(
        onPressed: effectiveOnPressed,
        style: style,
        child: child,
      ),
      AppButtonVariant.secondary => OutlinedButton(
        onPressed: effectiveOnPressed,
        style: style,
        child: child,
      ),
      AppButtonVariant.text => TextButton(
        onPressed: effectiveOnPressed,
        style: style,
        child: child,
      ),
    };

    return Semantics(
      button: true,
      label: isLoading ? '$label, loading' : null,
      // A slight press-down on every button: tactile, consistent feedback.
      child: effectiveOnPressed == null ? button : PressScale(child: button),
    );
  }
}
