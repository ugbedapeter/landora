import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../domain/info_pages.dart';
import '../widgets/info_widgets.dart';

const _rules = [
  (
    Icons.home_work_outlined,
    'Inspect before you pay',
    'Never pay a deposit, rent or “inspection fee” for a property you haven’t '
        'seen in person — or through someone you trust.',
  ),
  (
    Icons.verified_user_outlined,
    'Know who you’re dealing with',
    'Look for the verified badge, meet at the property, and ask to see the '
        'agent’s authority from the owner or landlord.',
  ),
  (
    Icons.description_outlined,
    'Check the documents',
    'Before buying land or property, have a lawyer confirm the title (such as a '
        'C of O) at the state land registry.',
  ),
];

const _groups = [
  (
    Icons.payments_outlined,
    'Before you pay',
    [
      'Pay into an account in the agency’s or landlord’s name — never a '
          'personal account you can’t link to them.',
      'Get a written receipt, and a signed tenancy or sale agreement, for '
          'every payment.',
      'Avoid cash payments to people you’ve just met.',
      'Never share your card PIN, OTP or bank login with anyone.',
    ],
  ),
  (
    Icons.event_available_outlined,
    'At the inspection',
    [
      'Go during the day and take someone with you.',
      'Tell a friend or relative where you’re going and who you’re meeting.',
      'Check that the address and the property match the listing.',
      'Test the water, power and doors, and walk around the neighbourhood.',
      'Ask to meet the landlord or caretaker where possible.',
    ],
  ),
  (
    Icons.chat_bubble_outline_rounded,
    'Talking to agents',
    [
      'Keep conversations in Landora Messages so there’s a record.',
      'Share only what’s needed — you don’t need to send ID before an '
          'inspection.',
      'Be wary if someone pushes you to move to another app straight away.',
    ],
  ),
  (
    Icons.badge_outlined,
    'For agents',
    [
      'Meet new clients at your office or at the property.',
      'Use client details only for their enquiry.',
      'Report listings that use your photos or pretend to be your agency.',
    ],
  ),
];

const _redFlags = [
  'The agent can’t show you the property — they’re “out of town” or “abroad”.',
  'You’re asked to pay before an inspection, or to “secure” a viewing.',
  'Pressure to decide now: “three people are paying today”.',
  'A price far below similar homes in the area.',
  'Payment requested in gift cards, crypto or to a third party’s account.',
  'Photos that don’t match the property, or appear on other listings.',
];

class SafetyTipsScreen extends StatelessWidget {
  const SafetyTipsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final gap = context.isMobile ? AppSpacing.xxl : AppSpacing.huge;
    return InfoPageScaffold(
      page: InfoPage.safety,
      hero: const InfoHero(
        icon: Icons.shield_outlined,
        eyebrow: 'Safety tips',
        title: 'Search, inspect and pay with confidence.',
        subtitle:
            'Most property scams follow the same patterns. A few simple habits '
            'keep you — and your money — safe.',
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Reveal(
            child: InfoHeading(
              title: 'Three rules that stop most scams',
              subtitle: 'If you remember nothing else, remember these.',
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          InfoGrid(
            minTileWidth: 280,
            children: [
              for (final (i, (icon, title, body)) in _rules.indexed)
                _RuleCard(number: i + 1, icon: icon, title: title, body: body),
            ],
          ),
          SizedBox(height: gap),
          const Reveal(
            child: InfoHeading(
              title: 'Good habits, step by step',
              subtitle: 'From the first message to the final payment.',
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          InfoGrid(
            minTileWidth: 340,
            maxColumns: 2,
            children: [
              for (final (icon, title, tips) in _groups)
                _TipGroup(icon: icon, title: title, tips: tips),
            ],
          ),
          SizedBox(height: gap),
          const Reveal(child: _RedFlags()),
          const SizedBox(height: AppSpacing.xl),
          const Reveal(child: _Emergency()),
          SizedBox(height: gap),
          InfoCtaBand(
            title: 'Seen something suspicious?',
            message:
                'Use Report on the listing or the flag on the agent’s profile. '
                'Our team reviews every report, and it stays private.',
            actions: [
              GoldButton(
                label: 'Browse listings',
                icon: Icons.travel_explore_rounded,
                onPressed: () => context.goNamed(RouteNames.properties),
              ),
              GhostButton(
                label: 'Contact us',
                icon: Icons.mail_outline_rounded,
                onPressed: () => openInfoPage(context, InfoPage.contact),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RuleCard extends StatelessWidget {
  const _RuleCard({
    required this.number,
    required this.icon,
    required this.title,
    required this.body,
  });

  final int number;
  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              InfoIconTile(icon: icon),
              const Spacer(),
              Text(
                number.toString().padLeft(2, '0'),
                style: AppTextStyles.displaySmall.copyWith(
                  color: context.tokens.accent.withValues(alpha: 0.55),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(title, style: context.text.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          Text(body, style: context.text.bodyMedium?.copyWith(height: 1.6)),
        ],
      ),
    );
  }
}

class _TipGroup extends StatelessWidget {
  const _TipGroup({
    required this.icon,
    required this.title,
    required this.tips,
  });

  final IconData icon;
  final String title;
  final List<String> tips;

  @override
  Widget build(BuildContext context) {
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              InfoIconTile(icon: icon, size: 40),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: Text(title, style: context.text.titleMedium)),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          for (final (i, tip) in tips.indexed)
            Reveal(
              delay: Duration(milliseconds: 60 * i),
              offset: const Offset(-10, 0),
              child: Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: context.colors.primary,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        tip,
                        style: context.text.bodyMedium?.copyWith(height: 1.55),
                      ),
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

class _RedFlags extends StatelessWidget {
  const _RedFlags();

  @override
  Widget build(BuildContext context) {
    final red = context.colors.error;
    final isMobile = context.isMobile;
    return Container(
      padding: EdgeInsets.all(isMobile ? AppSpacing.xl : AppSpacing.xxxl),
      decoration: BoxDecoration(
        color: red.withValues(alpha: 0.06),
        borderRadius: AppRadius.brXl,
        border: Border.all(color: red.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              InfoIconTile(icon: Icons.warning_amber_rounded, color: red),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Red flags', style: context.text.headlineSmall),
                    Text(
                      'If you notice any of these, stop and report it.',
                      style: context.text.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          LayoutBuilder(
            builder: (context, c) {
              final cols = c.maxWidth > 640 ? 2 : 1;
              final w = (c.maxWidth - AppSpacing.xl * (cols - 1)) / cols;
              return Wrap(
                spacing: AppSpacing.xl,
                runSpacing: AppSpacing.md,
                children: [
                  for (final (i, flag) in _redFlags.indexed)
                    SizedBox(
                      width: w,
                      child: Reveal(
                        delay: Duration(milliseconds: 60 * i),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.close_rounded, size: 18, color: red),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Text(
                                flag,
                                style: context.text.bodyMedium?.copyWith(
                                  color: context.tokens.textPrimary,
                                  height: 1.55,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Emergency extends StatelessWidget {
  const _Emergency();

  Future<void> _call(BuildContext context) async {
    final ok = await launchUrl(Uri(scheme: 'tel', path: '112'));
    if (!ok && context.mounted) {
      context.showSnack('Dial 112 from your phone.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return InfoCard(
      child: Wrap(
        spacing: AppSpacing.xl,
        runSpacing: AppSpacing.lg,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const InfoIconTile(
                  icon: Icons.emergency_outlined,
                  color: AppColors.error,
                ),
                const SizedBox(width: AppSpacing.lg),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'In immediate danger?',
                        style: context.text.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Leave the situation and call 112, Nigeria’s emergency '
                        'number. Then tell us what happened.',
                        style: context.text.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          PressScale(
            child: FilledButton.icon(
              key: const Key('call-112'),
              onPressed: () => _call(context),
              style: FilledButton.styleFrom(
                backgroundColor: context.colors.error,
                foregroundColor: context.colors.onError,
              ),
              icon: const Icon(Icons.call_rounded, size: 18),
              label: const Text('Call 112'),
            ),
          ),
        ],
      ),
    );
  }
}
