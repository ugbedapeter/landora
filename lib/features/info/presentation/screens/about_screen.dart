import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../domain/info_pages.dart';
import '../widgets/info_widgets.dart';

const _pillars = [
  (
    Icons.fact_check_outlined,
    'Reviewed listings',
    'Every listing is checked by our team before it goes live, and taken down '
        'when it breaks the rules.',
  ),
  (
    Icons.verified_user_outlined,
    'Verified agents',
    'Agents can earn a badge by proving their identity, photo and office '
        'address — so you know who you’re talking to.',
  ),
  (
    Icons.event_available_outlined,
    'Inspections made simple',
    'Book a viewing in a few taps, get it confirmed, and keep every detail in '
        'one place.',
  ),
  (
    Icons.forum_outlined,
    'One inbox',
    'Talk to agents in Landora, with a record of every message and inspection '
        'request.',
  ),
];

const _seekerSteps = [
  ('Search', 'Filter by location, budget and type to find homes worth seeing.'),
  ('Shortlist', 'Save favourites and compare them side by side later.'),
  ('Inspect', 'Message the agent and book an inspection that suits you.'),
  ('Decide', 'Check the documents, agree terms, and move in with confidence.'),
];

const _agentSteps = [
  ('Join', 'Create an agent account and set up your public profile.'),
  ('List', 'Add properties with great photos — we review them quickly.'),
  ('Get verified', 'Earn the verified badge that serious clients look for.'),
  ('Grow', 'Answer enquiries, run inspections and promote your best homes.'),
];

const _values = [
  (
    'Only real facts',
    'We show what we actually know. No invented ratings or review counts.',
  ),
  (
    'Safety first',
    'Our rules, reviews and reports exist to keep your money and your time '
        'safe.',
  ),
  (
    'Respect for everyone',
    'Home seekers, agents and owners all deserve honesty and a quick reply.',
  ),
];

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final gap = context.isMobile ? AppSpacing.xxl + 8 : AppSpacing.huge + 16;
    return InfoPageScaffold(
      page: InfoPage.about,
      hero: const InfoHero(
        icon: Icons.apartment_rounded,
        eyebrow: 'About Landora',
        title: 'Property search, built on trust.',
        subtitle:
            'Landora connects people looking for a home in Nigeria with agents '
            'who’ve been checked — so you can search, inspect and decide with '
            'confidence.',
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Reveal(child: _Mission()),
          SizedBox(height: gap),
          const Reveal(
            child: InfoHeading(
              title: 'What makes Landora different',
              subtitle: 'Built around the problems that make house hunting stressful.',
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          InfoGrid(
            minTileWidth: 250,
            maxColumns: 4,
            children: [
              for (final (icon, title, body) in _pillars)
                InfoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      InfoIconTile(icon: icon),
                      const SizedBox(height: AppSpacing.lg),
                      Text(title, style: context.text.titleMedium),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        body,
                        style: context.text.bodyMedium?.copyWith(height: 1.6),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          SizedBox(height: gap),
          const _HowItWorks(),
          SizedBox(height: gap),
          const Reveal(child: InfoHeading(title: 'What we stand for')),
          const SizedBox(height: AppSpacing.xl),
          InfoGrid(
            minTileWidth: 260,
            children: [
              for (final (i, (title, body)) in _values.indexed)
                _ValueItem(index: i + 1, title: title, body: body),
            ],
          ),
          SizedBox(height: gap),
          InfoCtaBand(
            title: 'Ready to find your next home?',
            message:
                'Browse reviewed listings from agents across Nigeria, or list '
                'your own property today.',
            actions: [
              GoldButton(
                label: 'Explore properties',
                icon: Icons.travel_explore_rounded,
                onPressed: () => context.goNamed(RouteNames.properties),
              ),
              GhostButton(
                label: 'List a property',
                onPressed: () => context.goNamed(
                  RouteNames.register,
                  queryParameters: {'role': UserRole.agent.name},
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The mission, set large beside a gold rule.
class _Mission extends StatelessWidget {
  const _Mission();

  @override
  Widget build(BuildContext context) {
    final isMobile = context.isMobile;
    final statement = Text(
      'Finding a home shouldn’t mean gambling with your savings.',
      style:
          (isMobile ? AppTextStyles.headlineMedium : AppTextStyles.displaySmall)
              .copyWith(color: context.tokens.textPrimary),
    );
    final story = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Fake listings, “inspection fees” for homes that don’t exist, and '
          'agents who vanish after payment have made house hunting in Nigeria '
          'harder than it should be.',
          style: context.text.bodyLarge?.copyWith(
            color: context.tokens.textSecondary,
            height: 1.7,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'We built Landora to change that: a marketplace where listings are '
          'reviewed, agents can prove who they are, and every conversation and '
          'inspection is on record.',
          style: context.text.bodyLarge?.copyWith(
            color: context.tokens.textSecondary,
            height: 1.7,
          ),
        ),
      ],
    );
    final rule = Container(
      width: 4,
      decoration: BoxDecoration(
        color: context.tokens.accent,
        borderRadius: AppRadius.brPill,
      ),
    );
    if (isMobile) {
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            rule,
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  statement,
                  const SizedBox(height: AppSpacing.lg),
                  story,
                ],
              ),
            ),
          ],
        ),
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          rule,
          const SizedBox(width: AppSpacing.xxl),
          Expanded(flex: 5, child: statement),
          const SizedBox(width: AppSpacing.huge),
          Expanded(flex: 6, child: story),
        ],
      ),
    );
  }
}

/// Steps for home seekers or agents, switched with a sliding toggle.
class _HowItWorks extends StatefulWidget {
  const _HowItWorks();

  @override
  State<_HowItWorks> createState() => _HowItWorksState();
}

class _HowItWorksState extends State<_HowItWorks> {
  bool _agents = false;

  @override
  Widget build(BuildContext context) {
    final steps = _agents ? _agentSteps : _seekerSteps;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Reveal(
          child: Wrap(
            spacing: AppSpacing.xl,
            runSpacing: AppSpacing.lg,
            crossAxisAlignment: WrapCrossAlignment.end,
            alignment: WrapAlignment.spaceBetween,
            children: [
              const InfoHeading(title: 'How it works'),
              _Toggle(
                agents: _agents,
                onChanged: (v) => setState(() => _agents = v),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        SwitchFade(
          trigger: _agents,
          child: LayoutBuilder(
            builder: (context, c) {
              final cols = c.maxWidth > 900 ? 4 : (c.maxWidth > 520 ? 2 : 1);
              final w = (c.maxWidth - AppSpacing.lg * (cols - 1)) / cols;
              return Wrap(
                spacing: AppSpacing.lg,
                runSpacing: AppSpacing.lg,
                children: [
                  for (final (i, (title, body)) in steps.indexed)
                    SizedBox(
                      width: w,
                      child: Reveal(
                        delay: Duration(milliseconds: 90 * i),
                        child: _Step(
                          number: i + 1,
                          title: title,
                          body: body,
                          last: i == steps.length - 1,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({required this.agents, required this.onChanged});
  final bool agents;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    const width = 150.0;
    Widget option(String label, bool value) => SizedBox(
      width: width,
      child: GestureDetector(
        key: Key('about-toggle-${value ? 'agents' : 'seekers'}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(value),
        child: Center(
          child: AnimatedDefaultTextStyle(
            duration: AppDurations.medium,
            style: (context.text.labelLarge ?? const TextStyle()).copyWith(
              color: agents == value
                  ? context.colors.onPrimary
                  : context.tokens.textSecondary,
            ),
            child: Text(label),
          ),
        ),
      ),
    );
    return Container(
      height: 46,
      width: width * 2 + 10,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.tokens.subtleSurface,
        borderRadius: AppRadius.brPill,
        border: Border.all(color: context.tokens.border),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            alignment: agents ? Alignment.centerRight : Alignment.centerLeft,
            duration: AppDurations.slow,
            curve: Curves.easeOutBack,
            child: Container(
              width: width,
              decoration: BoxDecoration(
                color: context.colors.primary,
                borderRadius: AppRadius.brPill,
                boxShadow: AppShadows.sm,
              ),
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [option('Home seekers', false), option('Agents', true)],
          ),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.number,
    required this.title,
    required this.body,
    required this.last,
  });

  final int number;
  final String title;
  final String body;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: context.colors.primary,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$number',
                  style: context.text.titleSmall?.copyWith(
                    color: context.colors.onPrimary,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Container(
                  height: 2,
                  decoration: BoxDecoration(
                    borderRadius: AppRadius.brPill,
                    gradient: last
                        ? null
                        : LinearGradient(
                            colors: [
                              context.colors.primary.withValues(alpha: 0.4),
                              context.colors.primary.withValues(alpha: 0),
                            ],
                          ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(title, style: context.text.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(body, style: context.text.bodyMedium?.copyWith(height: 1.6)),
        ],
      ),
    );
  }
}

class _ValueItem extends StatelessWidget {
  const _ValueItem({
    required this.index,
    required this.title,
    required this.body,
  });

  final int index;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(top: AppSpacing.lg),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.tokens.accent, width: 2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            index.toString().padLeft(2, '0'),
            style: AppTextStyles.overline.copyWith(
              color: context.tokens.accent,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(title, style: context.text.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          Text(body, style: context.text.bodyMedium?.copyWith(height: 1.6)),
        ],
      ),
    );
  }
}
