import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/extensions/context_extensions.dart';

/// Lets a new user choose Customer or Agent. Only
/// [UserRole.publicRegistrationRoles] are ever rendered.
class AccountTypeSelector extends StatelessWidget {
  const AccountTypeSelector({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final UserRole value;
  final ValueChanged<UserRole> onChanged;

  static const _icons = {
    UserRole.customer: Icons.home_outlined,
    UserRole.agent: Icons.badge_outlined,
  };

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Account type',
      child: Row(
        children: [
          for (final role in UserRole.publicRegistrationRoles) ...[
            if (role != UserRole.publicRegistrationRoles.first)
              const SizedBox(width: AppSpacing.md),
            Expanded(
              child: _Option(
                role: role,
                icon: _icons[role]!,
                selected: role == value,
                onTap: () => onChanged(role),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.role,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final UserRole role;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primary = context.colors.primary;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      label: role.label,
      child: Material(
        color: selected ? context.tokens.subtleSurface : context.colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.brMd,
          side: BorderSide(
            color: selected ? primary : context.tokens.border,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const RoundedRectangleBorder(
            borderRadius: AppRadius.brMd,
          ),
          child: AnimatedContainer(
            duration: AppDurations.fast,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      icon,
                      color: selected ? primary : context.tokens.textSecondary,
                    ),
                    const Spacer(),
                    Icon(
                      selected
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      size: 20,
                      color: selected ? primary : context.tokens.border,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(role.label, style: context.text.titleMedium),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  role.description,
                  style: context.text.bodySmall,
                  maxLines: 2,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
