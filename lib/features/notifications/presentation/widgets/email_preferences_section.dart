import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/models/app_user.dart';
import '../../../customer/presentation/widgets/account_widgets.dart';
import '../../domain/email_preferences.dart';
import '../../providers/notification_providers.dart';

/// "Email notifications" switches for the signed-in user. Each change is
/// saved straight away, and undone if saving fails.
class EmailPreferencesSection extends ConsumerStatefulWidget {
  const EmailPreferencesSection({super.key, required this.user});

  final AppUser user;

  @override
  ConsumerState<EmailPreferencesSection> createState() =>
      _EmailPreferencesSectionState();
}

class _EmailPreferencesSectionState
    extends ConsumerState<EmailPreferencesSection> {
  /// What the switches show; set from the server, then from the user.
  EmailPreferences? _shown;

  Future<void> _toggle(EmailCategory category, bool on) async {
    final before = _shown;
    if (before == null) return;
    final after = before.withCategory(category, on);
    setState(() => _shown = after);
    try {
      await ref
          .read(emailPreferencesRepositoryProvider)
          .save(widget.user.id, after);
    } catch (e) {
      if (!mounted) return;
      setState(() => _shown = before);
      context.showSnack(describeError(e), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loaded = ref.watch(emailPreferencesProvider);
    _shown ??= loaded.value;
    final shown = _shown;
    final categories = EmailCategory.forRole(isAgent: widget.user.isAgent);

    final Widget body;
    if (shown != null) {
      body = SettingsGroup(
        children: [
          for (final c in categories)
            _EmailSwitch(
              category: c,
              value: shown.isOn(c),
              onChanged: (on) => _toggle(c, on),
            ),
        ],
      );
    } else if (loaded.hasError) {
      body = SettingsGroup(
        children: [
          ListTile(
            title: const Text('Couldn’t load your email settings'),
            subtitle: Text(describeError(loaded.error!)),
            trailing: TextButton(
              onPressed: () => ref.invalidate(emailPreferencesProvider),
              child: const Text('Retry'),
            ),
          ),
        ],
      );
    } else {
      body = const Padding(
        padding: EdgeInsets.all(AppSpacing.lg),
        child: Center(child: CircularProgressIndicator.adaptive()),
      );
    }

    return Column(
      key: const Key('email-preferences'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel('Email notifications'),
        body,
        Padding(
          padding: const EdgeInsets.fromLTRB(4, AppSpacing.sm, 4, 0),
          child: Text(
            'We always email you about your account and security, like '
            'sign-in codes and password resets. These are sent to '
            '${widget.user.email}.',
            style: context.text.bodySmall,
          ),
        ),
      ],
    );
  }
}

class _EmailSwitch extends StatelessWidget {
  const _EmailSwitch({
    required this.category,
    required this.value,
    required this.onChanged,
  });

  final EmailCategory category;
  final bool value;
  final ValueChanged<bool> onChanged;

  IconData get _icon => switch (category) {
    EmailCategory.messages => Icons.chat_bubble_outline_rounded,
    EmailCategory.inspections => Icons.event_available_outlined,
    EmailCategory.listings => Icons.home_work_outlined,
    EmailCategory.billing => Icons.receipt_long_outlined,
  };

  @override
  Widget build(BuildContext context) {
    return SwitchListTile.adaptive(
      key: Key('email-${category.name}'),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: 2,
      ),
      secondary: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: context.tokens.subtleSurface,
          borderRadius: AppRadius.brSm,
        ),
        child: Icon(_icon, size: 20, color: context.colors.primary),
      ),
      title: Text(category.label, style: context.text.titleSmall),
      subtitle: Text(category.description, style: context.text.bodySmall),
      value: value,
      onChanged: onChanged,
    );
  }
}
