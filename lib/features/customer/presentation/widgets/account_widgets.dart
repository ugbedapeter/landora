import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_extensions.dart';

// Building blocks shared by the account, settings and agent screens.

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.md, left: 4),
    child: Text(text, style: context.text.titleMedium),
  );
}

class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    // A Material (not a decorated box) so the tiles' ink splashes show.
    return Material(
      color: context.colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.brLg,
        side: BorderSide(color: context.tokens.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              Divider(height: 1, indent: 70, color: context.tokens.border),
            children[i],
          ],
        ],
      ),
    );
  }
}

class SettingsTile extends StatelessWidget {
  const SettingsTile({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.destructive = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final color = destructive
        ? context.colors.error
        : context.tokens.textPrimary;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: 2,
      ),
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: destructive
              ? context.colors.errorContainer.withValues(alpha: 0.6)
              : context.tokens.subtleSurface,
          borderRadius: AppRadius.brSm,
        ),
        child: Icon(
          icon,
          size: 20,
          color: destructive ? color : context.colors.primary,
        ),
      ),
      title: Text(
        title,
        style: context.text.titleSmall?.copyWith(color: color),
      ),
      subtitle: subtitle == null
          ? null
          : Text(subtitle!, style: context.text.bodySmall),
      trailing: destructive
          ? null
          : Icon(
              Icons.chevron_right_rounded,
              color: context.tokens.textSecondary,
            ),
      onTap: onTap,
    );
  }
}
