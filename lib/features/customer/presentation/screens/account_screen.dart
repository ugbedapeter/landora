import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/count_badge.dart';
import '../../../agent/providers/agent_task_providers.dart';

import '../../../../core/widgets/confirm_sign_out.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/date_leaf.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../core/widgets/responsive_layout.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/models/app_user.dart';
import '../../../authentication/providers/auth_providers.dart';
import '../../../inspections/providers/inspection_providers.dart';
import '../../../messaging/providers/messaging_providers.dart';
import '../../../notifications/presentation/widgets/notification_bell.dart';
import '../../../notifications/providers/push_providers.dart';
import '../../../favourites/providers/favourites_providers.dart';
import '../../../../core/widgets/theme_selector.dart';
import '../widgets/account_widgets.dart';
import '../../../info/domain/info_pages.dart';
import '../../../info/presentation/widgets/info_widgets.dart';

/// Account tab. Guests see sign-in options; signed-in customers get their
/// dashboard (saved properties, inspections, messages) and settings.
class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          child: ContentContainer(
            maxWidth: 880,
            verticalPadding: AppSpacing.xl,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        user == null ? 'Account' : 'Hello, ${user.firstName}',
                        style: context.responsive(
                          mobile: context.text.headlineMedium,
                          desktop: context.text.headlineLarge,
                        ),
                      ),
                    ),
                    // Phones show the bell in the shared top bar.
                    if (!context.isMobile) const NotificationBell(),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                if (user == null) ...[
                  const Reveal(child: _GuestCard()),
                  const SizedBox(height: AppSpacing.xxl),
                  const SectionLabel('Appearance'),
                  const ThemeSelector(),
                  const SizedBox(height: AppSpacing.xl),
                  const _HelpAndLegal(),
                ] else ...[
                  Reveal(child: _ProfileCard(user: user)),
                  if (user.isAgent) ...[
                    const SizedBox(height: AppSpacing.md),
                    const Reveal(
                      delay: Duration(milliseconds: 80),
                      child: _AgentBanner(),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  const Reveal(
                    delay: Duration(milliseconds: 120),
                    child: _UpcomingInspections(),
                  ),
                  const SectionLabel('Account'),
                  SettingsGroup(
                    children: [
                      SettingsTile(
                        icon: Icons.person_outline_rounded,
                        title: 'Profile',
                        subtitle: 'Name and phone number',
                        onTap: () => context.goNamed(RouteNames.accountProfile),
                      ),
                      SettingsTile(
                        key: const Key('account-adverts'),
                        icon: Icons.campaign_outlined,
                        title: 'Advertise',
                        subtitle: 'Apply for an advert and track it',
                        onTap: () => context.goNamed(RouteNames.accountAdverts),
                      ),
                      SettingsTile(
                        icon: Icons.settings_outlined,
                        title: 'Settings',
                        subtitle: 'Appearance, password and sign out',
                        onTap: () =>
                            context.goNamed(RouteNames.accountSettings),
                      ),
                      SettingsTile(
                        icon: Icons.logout_rounded,
                        title: 'Sign out',
                        destructive: true,
                        onTap: () => signOut(context, ref),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  const _HelpAndLegal(),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Signs out after the user confirms.
Future<void> signOut(BuildContext context, WidgetRef ref) async {
  if (!await confirmSignOut(context) || !context.mounted) return;
  try {
    // While still signed in, so the account can unlink this phone.
    await ref.read(pushControllerProvider)?.forgetDevice();
    await ref.read(authRepositoryProvider).signOut();
    if (context.mounted) context.goNamed(RouteNames.home);
  } catch (e) {
    if (context.mounted) context.showSnack(describeError(e), isError: true);
  }
}

class _GuestCard extends StatelessWidget {
  const _GuestCard();

  @override
  Widget build(BuildContext context) {
    Widget perk(IconData icon, String text) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.accentGold),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: context.text.bodyMedium?.copyWith(color: Colors.white),
            ),
          ),
        ],
      ),
    );
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: const BoxDecoration(
        borderRadius: AppRadius.brXl,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryDeep],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'You’re browsing as a guest',
            style: context.text.headlineSmall?.copyWith(color: Colors.white),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Sign in to save properties, contact agents and schedule inspections.',
            style: context.text.bodyMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.75),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          perk(
            Icons.favorite_border_rounded,
            'Keep a shortlist across devices',
          ),
          perk(Icons.forum_outlined, 'Chat with verified agents'),
          perk(
            Icons.event_available_outlined,
            'Book inspections in a few taps',
          ),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.md,
            children: [
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.primaryDeep,
                ),
                onPressed: () => context.goNamed(RouteNames.login),
                child: const Text('Sign in'),
              ),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.4)),
                ),
                onPressed: () => context.goNamed(RouteNames.register),
                child: const Text('Create account'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The member card: who you are, and your three numbers underneath.
class _ProfileCard extends ConsumerWidget {
  const _ProfileCard({required this.user});
  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(favouritesProvider).value?.length;
    final inspections = ref.watch(myInspectionsProvider).value;
    final upcoming = inspections
        ?.where(
          (i) => i.status.isActive && i.displayTime.isAfter(DateTime.now()),
        )
        .length;
    final conversations = ref.watch(conversationsProvider).value?.length;
    final muted = Colors.white.withValues(alpha: 0.72);

    return Container(
      decoration: const BoxDecoration(
        borderRadius: AppRadius.brXl,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryDeep],
        ),
        boxShadow: AppShadows.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.xl,
              AppSpacing.xl,
              AppSpacing.lg,
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.accentGold,
                  ),
                  child: CircleAvatar(
                    radius: AppDimensions.avatarLg / 2 - 3,
                    backgroundColor: AppColors.primaryDeep,
                    child: Text(
                      user.initials,
                      style: context.text.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.fullName,
                        style: context.text.titleLarge?.copyWith(
                          color: Colors.white,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user.email,
                        style: context.text.bodyMedium?.copyWith(color: muted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.accentGold.withValues(alpha: 0.2),
                          borderRadius: AppRadius.brPill,
                        ),
                        child: Text(
                          user.role.label,
                          style: context.text.labelSmall?.copyWith(
                            color: AppColors.accentGold,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (!context.isMobile)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(
                        color: Colors.white.withValues(alpha: 0.35),
                      ),
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Edit profile'),
                    onPressed: () => context.goNamed(RouteNames.accountProfile),
                  ),
              ],
            ),
          ),
          Container(
            margin: const EdgeInsets.fromLTRB(6, 0, 6, 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.07),
              borderRadius: const BorderRadius.all(Radius.circular(22)),
            ),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  _CardStat(
                    label: 'Saved properties',
                    value: saved,
                    onTap: () => context.goNamed(RouteNames.saved),
                  ),
                  const _StatDivider(),
                  _CardStat(
                    label: 'Upcoming inspections',
                    value: upcoming,
                    onTap: () => context.goNamed(RouteNames.accountInspections),
                  ),
                  const _StatDivider(),
                  _CardStat(
                    label: 'Conversations',
                    value: conversations,
                    onTap: () => context.goNamed(RouteNames.messages),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatDivider extends StatelessWidget {
  const _StatDivider();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
    child: VerticalDivider(
      width: 1,
      color: Colors.white.withValues(alpha: 0.14),
    ),
  );
}

class _CardStat extends StatelessWidget {
  const _CardStat({required this.label, required this.value, this.onTap});
  final String label;
  final int? value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: const BorderRadius.all(Radius.circular(22)),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.md,
          ),
          child: Column(
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: (value ?? 0).toDouble()),
                duration: reduceMotion(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 900),
                curve: Curves.easeOutCubic,
                builder: (context, v, _) => Text(
                  value == null ? '—' : '${v.round()}',
                  style: context.text.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: context.text.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.72),
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AgentBanner extends ConsumerWidget {
  const _AgentBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final waiting = ref.watch(agentTasksProvider).workspace;
    return Material(
      color: context.colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.brLg,
        side: BorderSide(color: context.tokens.border),
      ),
      child: InkWell(
        borderRadius: AppRadius.brLg,
        onTap: () => context.goNamed(RouteNames.agentDashboard),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: context.tokens.subtleSurface,
                  borderRadius: AppRadius.brMd,
                ),
                child: Icon(
                  Icons.dashboard_outlined,
                  color: context.colors.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Agent dashboard', style: context.text.titleMedium),
                    Text(
                      waiting > 0
                          ? '$waiting thing${waiting == 1 ? '' : 's'} waiting for you'
                          : 'Manage listings, messages, inspections and verification',
                      style: context.text.bodySmall,
                    ),
                  ],
                ),
              ),
              CountPill(key: const Key('account-agent-badge'), count: waiting),
              const SizedBox(width: AppSpacing.xs),
              Icon(
                Icons.chevron_right_rounded,
                color: context.tokens.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UpcomingInspections extends ConsumerWidget {
  const _UpcomingInspections();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = (ref.watch(myInspectionsProvider).value ?? const [])
        .where(
          (i) => i.status.isActive && i.displayTime.isAfter(DateTime.now()),
        )
        .take(3)
        .toList();
    if (items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(child: SectionLabel('Upcoming inspections')),
              TextButton(
                onPressed: () => context.goNamed(RouteNames.accountInspections),
                child: const Text('See all'),
              ),
            ],
          ),
          SettingsGroup(
            children: [
              for (final i in items)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: 4,
                  ),
                  leading: DateLeaf(date: i.displayTime),
                  title: Text(
                    i.propertyTitle ?? 'Property inspection',
                    style: context.text.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    '${Formatters.time(i.displayTime)}, ${i.status.label.toLowerCase()}',
                    style: context.text.bodySmall,
                  ),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: context.tokens.textSecondary,
                  ),
                  onTap: () => context.goNamed(RouteNames.accountInspections),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Links to the help, safety, contact and legal pages.
class _HelpAndLegal extends StatelessWidget {
  const _HelpAndLegal();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel('Help & legal'),
        SettingsGroup(
          children: [
            for (final page in InfoPage.values)
              SettingsTile(
                key: Key('account-info-${page.name}'),
                icon: page.icon,
                title: page.label,
                subtitle: page.blurb,
                onTap: () => openInfoPage(context, page),
              ),
          ],
        ),
      ],
    );
  }
}
