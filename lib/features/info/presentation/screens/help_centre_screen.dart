import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../domain/help_content.dart';
import '../../domain/info_pages.dart';
import '../widgets/info_widgets.dart';

class HelpCentreScreen extends StatefulWidget {
  const HelpCentreScreen({super.key});

  @override
  State<HelpCentreScreen> createState() => _HelpCentreScreenState();
}

class _HelpCentreScreenState extends State<HelpCentreScreen> {
  final _search = TextEditingController();
  String _query = '';
  FaqTopic? _topic;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Faq> get _shown => [
    for (final f in faqs)
      if ((_topic == null || f.topic == _topic) && f.matches(_query)) f,
  ];

  void _pickTopic(FaqTopic t) =>
      setState(() => _topic = _topic == t ? null : t);

  void _clear() {
    _search.clear();
    setState(() {
      _query = '';
      _topic = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final shown = _shown;
    final searching = _query.trim().isNotEmpty;
    return InfoPageScaffold(
      page: InfoPage.help,
      hero: InfoHero(
        icon: Icons.support_agent_rounded,
        eyebrow: 'Help centre',
        title: 'How can we help?',
        subtitle:
            'Quick answers about searching, inspections, messaging agents and '
            'managing your account.',
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: _HeroSearch(
            controller: _search,
            onChanged: (v) => setState(() => _query = v),
            onClear: _clear,
          ),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Reveal(
            child: InfoHeading(
              title: 'Browse by topic',
              subtitle: 'Choose a topic to narrow the questions below.',
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          InfoGrid(
            minTileWidth: context.isMobile ? 150 : 200,
            maxColumns: 3,
            spacing: AppSpacing.md,
            children: [
              for (final t in FaqTopic.values)
                _TopicCard(
                  topic: t,
                  count: faqs.where((f) => f.topic == t).length,
                  selected: _topic == t,
                  onTap: () => _pickTopic(t),
                ),
            ],
          ),
          SizedBox(height: context.isMobile ? AppSpacing.xxl : AppSpacing.huge),
          Reveal(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: InfoHeading(
                    title: searching
                        ? 'Results for “${_query.trim()}”'
                        : (_topic?.label ?? 'Frequently asked questions'),
                  ),
                ),
                if (searching || _topic != null)
                  TextButton.icon(
                    key: const Key('help-clear'),
                    onPressed: _clear,
                    icon: const Icon(Icons.close_rounded, size: 18),
                    label: const Text('Clear'),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: SwitchFade(
              trigger: '$_query|${_topic?.name}',
              child: shown.isEmpty
                  ? _NoResults(onClear: _clear)
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (i, f) in shown.indexed)
                          Reveal(
                            key: ValueKey(f.question),
                            delay: Duration(milliseconds: 50 * (i % 6)),
                            child: FaqTile(
                              question: f.question,
                              answer: f.answer,
                            ),
                          ),
                      ],
                    ),
            ),
          ),
          SizedBox(height: context.isMobile ? AppSpacing.xxl : AppSpacing.huge),
          InfoCtaBand(
            title: 'Still need a hand?',
            message:
                'Our support team reads every message. Tell us what’s going on '
                'and we’ll help you sort it out.',
            actions: [
              GoldButton(
                label: 'Contact us',
                icon: Icons.mail_outline_rounded,
                onPressed: () => openInfoPage(context, InfoPage.contact),
              ),
              GhostButton(
                label: 'Safety tips',
                icon: Icons.shield_outlined,
                onPressed: () => openInfoPage(context, InfoPage.safety),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// White search field sitting on the dark hero.
class _HeroSearch extends StatelessWidget {
  const _HeroSearch({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: AppRadius.brPill,
      elevation: 0,
      child: SizedBox(
        height: AppDimensions.inputHeight + 4,
        child: Row(
          children: [
            const SizedBox(width: AppSpacing.lg + 2),
            const Icon(Icons.search_rounded, color: AppColors.textSecondary),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: TextField(
                key: const Key('help-search'),
                controller: controller,
                onChanged: onChanged,
                textInputAction: TextInputAction.search,
                style: AppTextStyles.bodyLarge.copyWith(
                  color: AppColors.textPrimary,
                ),
                cursorColor: AppColors.primary,
                decoration: InputDecoration(
                  hintText: 'Search for answers, e.g. “inspection”',
                  hintStyle: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  isCollapsed: true,
                ),
              ),
            ),
            ValueListenableBuilder(
              valueListenable: controller,
              builder: (context, value, _) => AnimatedOpacity(
                opacity: value.text.isEmpty ? 0 : 1,
                duration: AppDurations.medium,
                child: IconButton(
                  tooltip: 'Clear search',
                  onPressed: value.text.isEmpty ? null : onClear,
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
        ),
      ),
    );
  }
}

class _TopicCard extends StatelessWidget {
  const _TopicCard({
    required this.topic,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final FaqTopic topic;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primary = context.colors.primary;
    return HoverLift(
      onTap: onTap,
      borderRadius: AppRadius.brLg,
      restShadow: const [],
      hoverShadow: AppShadows.md,
      child: Semantics(
        button: true,
        selected: selected,
        child: AnimatedContainer(
          key: Key('help-topic-${topic.name}'),
          duration: AppDurations.medium,
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: selected ? primary : context.colors.surface,
            borderRadius: AppRadius.brLg,
            border: Border.all(
              color: selected ? primary : context.tokens.border,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InfoIconTile(
                icon: topic.icon,
                size: 40,
                color: selected ? context.colors.onPrimary : primary,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                topic.label,
                style: context.text.titleSmall?.copyWith(
                  color: selected ? context.colors.onPrimary : null,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$count articles',
                style: context.text.bodySmall?.copyWith(
                  color: selected
                      ? context.colors.onPrimary.withValues(alpha: 0.8)
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoResults extends StatelessWidget {
  const _NoResults({required this.onClear});
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return InfoCard(
      child: Column(
        children: [
          InfoIconTile(
            icon: Icons.search_off_rounded,
            size: 56,
            color: context.tokens.textSecondary,
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('No answers match that', style: context.text.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Try different words, browse a topic, or ask our team directly.',
            textAlign: TextAlign.center,
            style: context.text.bodySmall,
          ),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            alignment: WrapAlignment.center,
            children: [
              OutlinedButton(
                onPressed: onClear,
                child: const Text('Show all questions'),
              ),
              FilledButton(
                onPressed: () => openInfoPage(context, InfoPage.contact),
                child: const Text('Contact us'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
