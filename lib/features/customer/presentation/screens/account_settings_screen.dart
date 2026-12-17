import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../core/widgets/responsive_layout.dart';
import '../../../authentication/providers/auth_providers.dart';
import '../../../notifications/presentation/widgets/email_preferences_section.dart';
import '../../../../core/widgets/theme_selector.dart';
import '../widgets/account_widgets.dart';
import 'account_screen.dart';

class AccountSettingsScreen extends ConsumerWidget {
  const AccountSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        leading: BackButton(
          onPressed: () => context.canPop()
              ? context.pop()
              : context.goNamed(RouteNames.account),
        ),
      ),
      body: SingleChildScrollView(
        child: ContentContainer(
          maxWidth: 720,
          verticalPadding: AppSpacing.xl,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Reveal(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [SectionLabel('Appearance'), ThemeSelector()],
                ),
              ),
              if (user != null) ...[
                const SizedBox(height: AppSpacing.xl),
                Reveal(
                  delay: const Duration(milliseconds: 60),
                  child: EmailPreferencesSection(user: user),
                ),
                const SizedBox(height: AppSpacing.xl),
                const Reveal(
                  delay: Duration(milliseconds: 90),
                  child: SectionLabel('Security'),
                ),
                Reveal(
                  delay: const Duration(milliseconds: 140),
                  child: SettingsGroup(
                    children: [
                      SettingsTile(
                        icon: Icons.lock_outline_rounded,
                        title: 'Change password',
                        onTap: () => context.goNamed(RouteNames.resetPassword),
                      ),
                      SettingsTile(
                        icon: Icons.logout_rounded,
                        title: 'Sign out',
                        destructive: true,
                        onTap: () => signOut(context, ref),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
