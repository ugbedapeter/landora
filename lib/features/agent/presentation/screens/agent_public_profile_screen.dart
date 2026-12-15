import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/utils/share_links.dart';
import '../../../../core/widgets/adaptive_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/feedback_widgets.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../core/widgets/responsive_layout.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/models/agent_profile.dart';
import '../../../../shared/models/property.dart';
import '../../../authentication/presentation/widgets/sign_in_prompt.dart';
import '../../../messaging/presentation/widgets/contact_agent_sheet.dart';
import '../../../properties/presentation/widgets/property_card.dart';
import '../../../reports/presentation/widgets/report_sheet.dart';
import '../../../properties/providers/property_providers.dart';
import '../../providers/agent_providers.dart';

/// Public agent page: identity, biography, verification status, contact
/// details and active listings. Landora does not show ratings or reviews.
class AgentPublicProfileScreen extends ConsumerWidget {
  const AgentPublicProfileScreen({super.key, required this.agentId});

  final String agentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final agent = ref.watch(agentByIdProvider(agentId));
    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 400),
        child: agent.when(
          loading: () => const _ProfileSkeleton(key: ValueKey('loading')),
          error: (e, _) => SafeArea(
            key: const ValueKey('error'),
            child: InlineRetry(
              message: describeError(e),
              onRetry: () => ref.invalidate(agentByIdProvider(agentId)),
            ),
          ),
          data: (a) => a == null
              ? SafeArea(
                  key: const ValueKey('missing'),
                  child: EmptyState(
                    icon: Icons.person_off_outlined,
                    title: 'Agent not found',
                    message: 'This profile is no longer available.',
                    actionLabel: 'Browse properties',
                    onAction: () => context.goNamed(RouteNames.properties),
                  ),
                )
              : _ProfileBody(key: ValueKey(a.id), agent: a),
        ),
      ),
    );
  }
}

void _leave(BuildContext context) =>
    context.canPop() ? context.pop() : context.goNamed(RouteNames.properties);

String _firstName(AgentProfile a) =>
    a.fullName.trim().split(RegExp(r'\s+')).first;

String _joined(DateTime d) => Formatters.date(d).split(', ').last;

/// Cities the agent currently has listings in, falling back to their base.
List<String> _activeAreas(AgentProfile a, List<Property> listings) {
  final areas = <String>{
    for (final p in listings)
      if (p.city.trim().isNotEmpty) p.city.trim(),
  };
  if (areas.isEmpty && (a.city?.isNotEmpty ?? false)) areas.add(a.city!);
  return areas.toList();
}

class _ProfileBody extends ConsumerStatefulWidget {
  const _ProfileBody({super.key, required this.agent});
  final AgentProfile agent;

  @override
  ConsumerState<_ProfileBody> createState() => _ProfileBodyState();
}

class _ProfileBodyState extends ConsumerState<_ProfileBody> {
  bool _phoneShown = false;

  AgentProfile get agent => widget.agent;

  Future<void> _launch(Uri uri) async {
    if (requireSignIn(context, ref, 'Sign in to contact agents.') == null) {
      return;
    }
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      context.showSnack('Couldn’t open that app on this device.');
    }
  }

  void _phone() {
    final phone = agent.phone;
    if (phone == null || phone.isEmpty) return;
    if (_phoneShown) {
      _launch(Uri(scheme: 'tel', path: phone));
    } else if (requireSignIn(
          context,
          ref,
          'Sign in to see the agent’s number.',
        ) !=
        null) {
      setState(() => _phoneShown = true);
    }
  }

  /// Copies a link to this profile that anyone can open (or the agent's
  /// name, when the app has no website to link to).
  Future<void> _share() async {
    final link = ref.read(shareLinksProvider).agent(agent.id);
    final copied = await copyToClipboard(
      link ?? '${agent.fullName} on Landora',
    );
    if (!mounted) return;
    if (!copied) {
      context.showSnack(
        'Couldn’t copy on this browser. Copy the address bar instead.',
        isError: true,
      );
      return;
    }
    context.showSnack(
      link != null
          ? 'Profile link copied. Share it anywhere.'
          : 'Profile details copied.',
    );
  }

  void _report() =>
      reportAgent(context, ref, agentId: agent.id, agentName: agent.fullName);

  /// Conversations are always about a listing, so pick one first.
  Future<void> _message(List<Property> listings) async {
    final user = requireSignIn(context, ref, 'Sign in to message agents.');
    if (user == null) return;
    if (user.id == agent.id) {
      context.showSnack('This is your profile.');
      return;
    }
    if (listings.isEmpty) {
      context.showSnack(
        '${_firstName(agent)} has no active listings to ask about right now.',
      );
      return;
    }
    final property = listings.length == 1
        ? listings.first
        : await showAdaptiveSheet<Property>(
            context,
            builder: (_) => _PickListingSheet(listings: listings),
          );
    if (property == null || !mounted) return;
    await showContactAgentSheet(
      context,
      property: property,
      agent: agent,
      user: user,
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = agent;
    final listingsAsync = ref.watch(agentPublishedListingsProvider(a.id));
    final listings = listingsAsync.value ?? const <Property>[];
    final areas = _activeAreas(a, listings);
    final isMobile = context.isMobile;
    final isWide = context.isDesktop;

    final about = _AboutCard(agent: a, areas: areas);
    final contact = _ContactCard(
      agent: a,
      phoneShown: _phoneShown,
      onPhone: _phone,
      onEmail: () => _launch(Uri(scheme: 'mailto', path: a.email)),
      onWhatsApp: (digits) => _launch(Uri.https('wa.me', '/$digits')),
      onMessage: () => _message(listings),
    );

    final listingsSection = _ListingsSection(
      agent: a,
      listings: listingsAsync,
      onRetry: () => ref.invalidate(agentPublishedListingsProvider(a.id)),
    );

    if (isMobile) {
      return CustomScrollView(
        slivers: [
          SliverAppBar(
            floating: true,
            snap: true,
            leading: IconButton(
              tooltip: 'Back',
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => _leave(context),
            ),
            title: const Text('Agent profile'),
            actions: [
              IconButton(
                key: const Key('report-agent'),
                tooltip: 'Report agent',
                onPressed: _report,
                icon: const Icon(Icons.flag_outlined, size: 20),
              ),
              IconButton(
                tooltip: 'Copy profile link',
                onPressed: _share,
                icon: const Icon(Icons.ios_share_rounded, size: 20),
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: ContentContainer(
              verticalPadding: AppSpacing.sm,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Reveal(
                    child: _MobileHero(
                      agent: a,
                      areas: areas,
                      listingCount: listingsAsync.value?.length,
                      onMessage: () => _message(listings),
                      onShare: _share,
                    ),
                  ),
                  if (a.hasContactDetails) ...[
                    const SizedBox(height: AppSpacing.lg),
                    Reveal(child: contact),
                  ],
                  const SizedBox(height: AppSpacing.xxl),
                  listingsSection,
                  const SizedBox(height: AppSpacing.huge),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: _HeaderBand(
            agent: a,
            listingCount: listingsAsync.value?.length,
            phoneShown: _phoneShown,
            onMessage: () => _message(listings),
            onPhone: _phone,
            onShare: _share,
            onReport: _report,
          ),
        ),
        SliverToBoxAdapter(
          child: ContentContainer(
            verticalPadding: AppSpacing.xxl + 8,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (isWide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Reveal(
                          delay: const Duration(milliseconds: 120),
                          child: about,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xxl + 8),
                      SizedBox(
                        width: 400,
                        child: Reveal(
                          delay: const Duration(milliseconds: 240),
                          offset: const Offset(32, 0),
                          child: contact,
                        ),
                      ),
                    ],
                  )
                else ...[
                  Reveal(child: about),
                  const SizedBox(height: AppSpacing.xl),
                  Reveal(child: contact),
                ],
                const SizedBox(height: AppSpacing.xxxl),
                listingsSection,
                const SizedBox(height: AppSpacing.huge),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Rounded-square portrait; initials on brand green when there's no photo.
class _Portrait extends StatelessWidget {
  const _Portrait({required this.agent, required this.size, this.ring = false});

  final AgentProfile agent;
  final double size;
  final bool ring;

  @override
  Widget build(BuildContext context) {
    final url = agent.avatarUrl;
    final radius = BorderRadius.circular(size * 0.22);
    final portrait = ClipRRect(
      borderRadius: radius,
      child: SizedBox.square(
        dimension: size,
        child: url == null || url.isEmpty
            ? DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.primary, AppColors.primaryDeep],
                  ),
                ),
                child: Center(
                  child: Text(
                    agent.initials,
                    style: AppTextStyles.headlineMedium.copyWith(
                      color: Colors.white,
                      fontSize: size * 0.3,
                    ),
                  ),
                ),
              )
            : AppNetworkImage(url, semanticLabel: agent.fullName),
      ),
    );
    final framed = ring
        ? Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: context.colors.surface,
              borderRadius: BorderRadius.circular(size * 0.22 + 4),
              boxShadow: AppShadows.md,
            ),
            child: portrait,
          )
        : portrait;
    if (reduceMotion(context)) return framed;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.82, end: 1),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutBack,
      child: framed,
      builder: (context, v, child) => Transform.scale(
        scale: v,
        child: Opacity(opacity: ((v - 0.82) / 0.18).clamp(0, 1), child: child),
      ),
    );
  }
}

class _VerifiedPill extends StatelessWidget {
  const _VerifiedPill();

  @override
  Widget build(BuildContext context) {
    final gold = context.tokens.accent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: gold.withValues(alpha: 0.16),
        borderRadius: AppRadius.brPill,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.verified_outlined,
            size: 15,
            color: Color.lerp(gold, Colors.black, 0.35),
          ),
          const SizedBox(width: 6),
          Text(
            'VERIFIED',
            style: AppTextStyles.overline.copyWith(
              color: Color.lerp(gold, Colors.black, 0.35),
              letterSpacing: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: context.tokens.textSecondary),
        const SizedBox(width: 6),
        Flexible(child: Text(text, style: context.text.bodyMedium)),
      ],
    );
  }
}

List<Widget> _metaItems(AgentProfile a, int? listingCount) => [
  if (a.locationLabel.isNotEmpty)
    _Meta(Icons.location_on_outlined, a.locationLabel),
  if (a.createdAt != null)
    _Meta(Icons.calendar_today_outlined, 'Joined ${_joined(a.createdAt!)}'),
  if (listingCount != null)
    _Meta(
      Icons.home_work_outlined,
      '$listingCount active ${listingCount == 1 ? 'listing' : 'listings'}',
    ),
];

/// Full-width white band at the top of the page on tablet and desktop.
class _HeaderBand extends StatelessWidget {
  const _HeaderBand({
    required this.agent,
    required this.listingCount,
    required this.phoneShown,
    required this.onMessage,
    required this.onPhone,
    required this.onShare,
    required this.onReport,
  });

  final AgentProfile agent;
  final int? listingCount;
  final bool phoneShown;
  final VoidCallback onMessage;
  final VoidCallback onPhone;
  final VoidCallback onShare;
  final VoidCallback onReport;

  @override
  Widget build(BuildContext context) {
    final a = agent;
    final phone = a.phone;
    final buttons = Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.md,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        AppButton(
          label: 'Message',
          icon: Icons.chat_bubble_outline_rounded,
          onPressed: onMessage,
        ),
        if (phone != null && phone.isNotEmpty)
          PressScale(
            child: OutlinedButton.icon(
              onPressed: onPhone,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, AppDimensions.buttonHeight),
              ),
              icon: const Icon(Icons.call_outlined, size: 18),
              label: AnimatedSwitcher(
                duration: AppDurations.slow,
                child: Text(
                  phoneShown ? phone : 'Show number',
                  key: ValueKey(phoneShown),
                ),
              ),
            ),
          ),
        PressScale(
          child: OutlinedButton.icon(
            onPressed: onShare,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, AppDimensions.buttonHeight),
            ),
            icon: const Icon(Icons.ios_share_rounded, size: 18),
            label: const Text('Share'),
          ),
        ),
        IconButton(
          key: const Key('report-agent'),
          tooltip: 'Report agent',
          onPressed: onReport,
          icon: const Icon(Icons.flag_outlined, size: 20),
        ),
      ],
    );

    final identity = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Portrait(agent: a, size: context.isDesktop ? 108 : 92),
        const SizedBox(width: AppSpacing.xl),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    a.fullName,
                    style: context
                        .responsive(
                          mobile: AppTextStyles.headlineLarge,
                          desktop: AppTextStyles.displaySmall,
                        )
                        .copyWith(color: context.tokens.textPrimary),
                  ),
                  if (a.isVerified) const _VerifiedPill(),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                a.agencyName?.isNotEmpty == true
                    ? a.agencyName!
                    : 'Independent agent',
                style: context.text.bodyLarge?.copyWith(
                  color: context.tokens.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Wrap(
                spacing: AppSpacing.xl,
                runSpacing: AppSpacing.sm,
                children: _metaItems(a, listingCount),
              ),
            ],
          ),
        ),
      ],
    );

    return Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border(bottom: BorderSide(color: context.tokens.border)),
      ),
      child: SafeArea(
        bottom: false,
        child: ContentContainer(
          verticalPadding: AppSpacing.xl,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextButton.icon(
                onPressed: () => _leave(context),
                style: TextButton.styleFrom(
                  foregroundColor: context.tokens.textSecondary,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                ),
                icon: const Icon(Icons.arrow_back_rounded, size: 18),
                label: const Text('Back'),
              ),
              const SizedBox(height: AppSpacing.lg),
              Reveal(
                offset: const Offset(0, 16),
                child: context.isDesktop
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(child: identity),
                          const SizedBox(width: AppSpacing.xl),
                          buttons,
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          identity,
                          const SizedBox(height: AppSpacing.xl),
                          buttons,
                        ],
                      ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ),
        ),
      ),
    );
  }
}

/// Phone layout: a card with a brand-green cover and overlapping portrait.
class _MobileHero extends StatelessWidget {
  const _MobileHero({
    required this.agent,
    required this.areas,
    required this.listingCount,
    required this.onMessage,
    required this.onShare,
  });

  final AgentProfile agent;
  final List<String> areas;
  final int? listingCount;
  final VoidCallback onMessage;
  final VoidCallback onShare;

  static const double _cover = 92;
  static const double _portrait = 88;

  @override
  Widget build(BuildContext context) {
    final a = agent;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: AppRadius.brXl,
        border: Border.all(color: context.tokens.border),
        boxShadow: AppShadows.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              const _Cover(height: _cover),
              Positioned(
                left: AppSpacing.lg + 2,
                top: _cover - _portrait / 2,
                child: _Portrait(agent: a, size: _portrait, ring: true),
              ),
              const SizedBox(height: _cover + _portrait / 2 + 4),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg + 2,
              AppSpacing.md,
              AppSpacing.lg + 2,
              AppSpacing.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        a.fullName,
                        style: context.text.headlineSmall,
                      ),
                    ),
                    if (a.isVerified) ...[
                      const SizedBox(width: 6),
                      Icon(
                        Icons.verified_rounded,
                        size: 20,
                        color: context.tokens.accent,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                _Meta(
                  Icons.apartment_outlined,
                  a.agencyName?.isNotEmpty == true
                      ? a.agencyName!
                      : 'Independent agent',
                ),
                if (a.locationLabel.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  _Meta(Icons.location_on_outlined, a.locationLabel),
                ],
                if (a.createdAt != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  _Meta(
                    Icons.calendar_today_outlined,
                    'Joined ${_joined(a.createdAt!)}',
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: 'Message agent',
                        compact: true,
                        onPressed: onMessage,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: PressScale(
                        child: OutlinedButton.icon(
                          onPressed: onShare,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(
                              0,
                              AppDimensions.buttonHeightSmall,
                            ),
                          ),
                          icon: const Icon(Icons.ios_share_rounded, size: 16),
                          label: const Text('Share profile'),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                const _Overline('About'),
                const SizedBox(height: AppSpacing.sm),
                _Bio(agent: a),
                if (areas.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xl),
                  const _Overline('Active areas'),
                  const SizedBox(height: AppSpacing.sm),
                  _AreaChips(areas: areas),
                ],
                const SizedBox(height: AppSpacing.xl),
                _StatGrid(agent: a, listingCount: listingCount),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Brand-green cover with soft decorative rings.
class _Cover extends StatelessWidget {
  const _Cover({required this.height});
  final double height;

  @override
  Widget build(BuildContext context) {
    Widget ring(double size, double alpha) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white.withValues(alpha: alpha),
          width: 1.2,
        ),
      ),
    );
    return Container(
      height: height,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryDeep],
        ),
      ),
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(right: -30, top: -50, child: ring(160, 0.10)),
          Positioned(right: 30, top: -20, child: ring(90, 0.08)),
          Positioned(left: 140, bottom: -70, child: ring(120, 0.06)),
        ],
      ),
    );
  }
}

class _Overline extends StatelessWidget {
  const _Overline(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: AppTextStyles.overline.copyWith(
        color: context.tokens.textSecondary,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.8,
      ),
    );
  }
}

class _Bio extends StatelessWidget {
  const _Bio({required this.agent});
  final AgentProfile agent;

  @override
  Widget build(BuildContext context) {
    final bio = agent.bio?.trim() ?? '';
    return Text(
      bio.isNotEmpty ? bio : '${agent.fullName} hasn’t added a biography yet.',
      style: context.text.bodyLarge?.copyWith(
        color: context.tokens.textSecondary,
        height: 1.65,
      ),
    );
  }
}

class _AreaChips extends StatelessWidget {
  const _AreaChips({required this.areas});
  final List<String> areas;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (var i = 0; i < areas.length; i++)
          Reveal(
            delay: Duration(milliseconds: 50 * i),
            offset: const Offset(0, 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: context.tokens.imagePlaceholder,
                borderRadius: AppRadius.brPill,
                border: Border.all(color: context.tokens.border),
              ),
              child: Text(
                areas[i],
                style: context.text.bodyMedium?.copyWith(
                  color: context.tokens.textPrimary,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _StatGrid extends StatelessWidget {
  const _StatGrid({required this.agent, required this.listingCount});
  final AgentProfile agent;
  final int? listingCount;

  @override
  Widget build(BuildContext context) {
    final a = agent;
    final stats = [
      ('Active listings', listingCount == null ? '—' : '$listingCount'),
      ('Verified', a.isVerified ? 'Yes' : 'Not yet'),
      ('Type', a.agencyName?.isNotEmpty == true ? 'Agency' : 'Independent'),
      ('City', a.city?.isNotEmpty == true ? a.city! : (a.state ?? '—')),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = AppSpacing.sm + 2;
        final width = (constraints.maxWidth - gap) / 2;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (var i = 0; i < stats.length; i++)
              SizedBox(
                width: width,
                child: Reveal(
                  delay: Duration(milliseconds: 70 * i),
                  offset: const Offset(0, 12),
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.md + 2),
                    decoration: BoxDecoration(
                      borderRadius: AppRadius.brMd,
                      border: Border.all(color: context.tokens.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          stats[i].$1.toUpperCase(),
                          style: AppTextStyles.labelSmall.copyWith(
                            color: context.tokens.textSecondary,
                            letterSpacing: 1,
                            fontSize: 10,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          stats[i].$2,
                          style: context.text.titleMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _VerificationNote extends StatelessWidget {
  const _VerificationNote({required this.isVerified});
  final bool isVerified;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: isVerified
            ? context.tokens.subtleSurface
            : context.tokens.imagePlaceholder,
        borderRadius: AppRadius.brMd,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isVerified ? Icons.verified_user_outlined : Icons.info_outline,
            size: 20,
            color: isVerified
                ? context.colors.primary
                : context.tokens.textSecondary,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isVerified ? 'Verified agent' : 'Not yet verified',
                  style: context.text.titleSmall,
                ),
                const SizedBox(height: 2),
                Text(
                  isVerified
                      ? 'Landora has verified this agent’s identity and '
                            'credentials. Individual listings should still be '
                            'inspected before payment.'
                      : 'This agent hasn’t completed Landora verification. '
                            'Take extra care and inspect before paying.',
                  style: context.text.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final pad = context.isMobile ? AppSpacing.lg + 2 : AppSpacing.xxl;
    return Container(
      padding: EdgeInsets.all(pad),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: AppRadius.brLg,
        border: Border.all(color: context.tokens.border),
        boxShadow: AppShadows.sm,
      ),
      child: child,
    );
  }
}

class _AboutCard extends StatelessWidget {
  const _AboutCard({required this.agent, required this.areas});
  final AgentProfile agent;
  final List<String> areas;

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('About ${_firstName(agent)}', style: context.text.titleLarge),
          const SizedBox(height: AppSpacing.md),
          _Bio(agent: agent),
          if (areas.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xl),
            const _Overline('Active areas'),
            const SizedBox(height: AppSpacing.md),
            _AreaChips(areas: areas),
          ],
          const SizedBox(height: AppSpacing.xl),
          _VerificationNote(isVerified: agent.isVerified),
        ],
      ),
    );
  }
}

class _ContactCard extends StatelessWidget {
  const _ContactCard({
    required this.agent,
    required this.phoneShown,
    required this.onPhone,
    required this.onEmail,
    required this.onWhatsApp,
    required this.onMessage,
  });

  final AgentProfile agent;
  final bool phoneShown;
  final VoidCallback onPhone;
  final VoidCallback onEmail;
  final ValueChanged<String> onWhatsApp;
  final VoidCallback onMessage;

  @override
  Widget build(BuildContext context) {
    final a = agent;
    final digits = (a.whatsapp ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Overline('Contact'),
          const SizedBox(height: AppSpacing.md),
          if (a.phone?.isNotEmpty ?? false)
            _ContactRow(
              icon: Icons.call_outlined,
              label: phoneShown ? a.phone! : 'Show phone number',
              emphasised: phoneShown,
              onTap: onPhone,
            ),
          if (digits.isNotEmpty)
            _ContactRow(
              icon: Icons.chat_outlined,
              label: 'WhatsApp',
              onTap: () => onWhatsApp(digits),
            ),
          if (a.email?.isNotEmpty ?? false)
            _ContactRow(
              icon: Icons.mail_outline_rounded,
              label: a.email!,
              onTap: onEmail,
            ),
          if (a.locationLabel.isNotEmpty)
            _ContactRow(
              icon: Icons.location_on_outlined,
              label: a.locationLabel,
            ),
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            label: 'Send a message',
            icon: Icons.chat_bubble_outline_rounded,
            expand: true,
            onPressed: onMessage,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'For your safety, always communicate and schedule inspections '
            'through Landora.',
            style: context.text.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _ContactRow extends StatefulWidget {
  const _ContactRow({
    required this.icon,
    required this.label,
    this.onTap,
    this.emphasised = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool emphasised;

  @override
  State<_ContactRow> createState() => _ContactRowState();
}

class _ContactRowState extends State<_ContactRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final interactive = widget.onTap != null;
    final color = interactive && _hover
        ? context.colors.primary
        : context.tokens.textPrimary;
    return MouseRegion(
      cursor: interactive ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: AppRadius.brSm,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Row(
            children: [
              Icon(widget.icon, size: 18, color: context.tokens.textSecondary),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: AnimatedSwitcher(
                  duration: AppDurations.slow,
                  layoutBuilder: (current, previous) => Stack(
                    alignment: Alignment.centerLeft,
                    children: [...previous, ?current],
                  ),
                  child: Text(
                    widget.label,
                    key: ValueKey(widget.label),
                    style: context.text.bodyMedium?.copyWith(
                      color: color,
                      fontWeight: widget.emphasised
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              if (interactive)
                AnimatedSlide(
                  duration: AppDurations.medium,
                  offset: Offset(_hover ? 0.2 : 0, 0),
                  child: AnimatedOpacity(
                    duration: AppDurations.medium,
                    opacity: _hover ? 1 : 0.4,
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      size: 16,
                      color: context.colors.primary,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ListingsSection extends StatelessWidget {
  const _ListingsSection({
    required this.agent,
    required this.listings,
    required this.onRetry,
  });

  final AgentProfile agent;
  final AsyncValue<List<Property>> listings;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final count = listings.value?.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Reveal(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Listings by ${_firstName(agent)}',
                style: context.text.headlineSmall,
              ),
              if (count != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '$count active ${count == 1 ? 'listing' : 'listings'}',
                  style: context.text.bodyMedium,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg + 4),
        listings.when(
          loading: () => const ResponsiveGrid(
            minTileWidth: 270,
            maxColumns: 3,
            children: [PropertyCardSkeleton(), PropertyCardSkeleton()],
          ),
          error: (e, _) =>
              InlineRetry(message: describeError(e), onRetry: onRetry),
          data: (items) => items.isEmpty
              ? _Card(
                  child: Row(
                    children: [
                      Icon(
                        Icons.home_work_outlined,
                        color: context.tokens.textSecondary,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          'No active listings right now.',
                          style: context.text.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                )
              : ResponsiveGrid(
                  minTileWidth: 270,
                  maxColumns: 3,
                  children: [
                    for (var i = 0; i < items.length; i++)
                      Reveal(
                        delay: Duration(milliseconds: 90 * (i % 3)),
                        child: PropertyCard(property: items[i]),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

/// Lets a visitor choose which listing a new conversation is about.
class _PickListingSheet extends StatelessWidget {
  const _PickListingSheet({required this.listings});
  final List<Property> listings;

  @override
  Widget build(BuildContext context) {
    return SheetScaffold(
      title: 'Which listing is this about?',
      subtitle: 'Messages are kept with the property you ask about.',
      child: Column(
        children: [
          for (final p in listings)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Material(
                color: context.colors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: AppRadius.brMd,
                  side: BorderSide(color: context.tokens.border),
                ),
                child: InkWell(
                  borderRadius: AppRadius.brMd,
                  onTap: () => Navigator.of(context).pop(p),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 64,
                          height: 52,
                          child: AppNetworkImage(
                            p.coverImage,
                            borderRadius: AppRadius.brSm,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.title,
                                style: context.text.titleSmall,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              PriceText(
                                property: p,
                                style: AppTextStyles.labelMedium.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: context.tokens.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ProfileSkeleton extends StatelessWidget {
  const _ProfileSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ContentContainer(
        verticalPadding: AppSpacing.xl,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SkeletonBox(width: 70, height: 18),
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: [
                SkeletonBox(
                  width: context.isMobile ? 88 : 108,
                  height: context.isMobile ? 88 : 108,
                  borderRadius: AppRadius.brLg,
                ),
                const SizedBox(width: AppSpacing.xl),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonBox(width: 240, height: 30),
                      SizedBox(height: AppSpacing.md),
                      SkeletonBox(width: 140, height: 16),
                      SizedBox(height: AppSpacing.md),
                      SkeletonBox(width: 280, height: 14),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xxl),
            const SkeletonBox(height: 220, borderRadius: AppRadius.brLg),
          ],
        ),
      ),
    );
  }
}
