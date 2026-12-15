import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/models/agent_profile.dart';
import '../../../../shared/widgets/verified_badge.dart';

void openAgentProfile(BuildContext context, String agentId) =>
    context.pushNamed(RouteNames.agentProfile, pathParameters: {'id': agentId});

/// Circular agent photo, falling back to initials.
class AgentAvatar extends StatelessWidget {
  const AgentAvatar({
    super.key,
    required this.agent,
    this.size = 52,
    this.showBadge = false,
  });

  final AgentProfile agent;
  final double size;
  final bool showBadge;

  @override
  Widget build(BuildContext context) {
    final url = agent.avatarUrl;
    final photo = ClipOval(
      child: SizedBox.square(
        dimension: size,
        child: url == null || url.isEmpty
            ? ColoredBox(
                color: context.tokens.subtleSurface,
                child: Center(
                  child: Text(
                    agent.initials,
                    style: context.text.titleMedium?.copyWith(
                      color: context.colors.primary,
                      fontSize: size * 0.34,
                    ),
                  ),
                ),
              )
            : AppNetworkImage(url, semanticLabel: agent.fullName),
      ),
    );
    if (!showBadge || !agent.isVerified) return photo;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        photo,
        Positioned(
          right: -2,
          bottom: -2,
          child: Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: context.colors.surface,
              shape: BoxShape.circle,
            ),
            child: const VerifiedBadge(compact: true, label: 'Verified agent'),
          ),
        ),
      ],
    );
  }
}

/// Discovery card for an agent. Shows only facts Landora holds: name,
/// agency, location and verification — no ratings or review counts.
class AgentCard extends StatelessWidget {
  const AgentCard({super.key, required this.agent, this.onTap});

  final AgentProfile agent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.brLg,
        side: BorderSide(color: context.tokens.border),
      ),
      child: InkWell(
        borderRadius: AppRadius.brLg,
        onTap: onTap ?? () => openAgentProfile(context, agent.id),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            children: [
              AgentAvatar(agent: agent, size: 76, showBadge: true),
              const SizedBox(height: AppSpacing.lg),
              Text(
                agent.fullName,
                style: context.text.titleMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (agent.agencyName != null) ...[
                const SizedBox(height: 2),
                Text(
                  agent.agencyName!,
                  style: context.text.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              if (agent.isVerified)
                const VerifiedBadge(label: 'Verified agent'),
              if (agent.locationLabel.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 14,
                      color: context.tokens.textSecondary,
                    ),
                    const SizedBox(width: 2),
                    Flexible(
                      child: Text(
                        agent.locationLabel,
                        style: context.text.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              Text(
                'View profile',
                style: context.text.labelLarge?.copyWith(
                  color: context.colors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Agent block on listing pages: identity, verification status and a link
/// to the public profile.
class ListingAgentCard extends StatelessWidget {
  const ListingAgentCard({
    super.key,
    required this.agent,
    this.showProfileLink = true,
  });

  final AgentProfile agent;
  final bool showProfileLink;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        AgentAvatar(agent: agent, size: 56),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                agent.fullName,
                style: context.text.titleMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (agent.agencyName != null)
                Text(
                  agent.agencyName!,
                  style: context.text.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              const SizedBox(height: AppSpacing.xs),
              AgentVerificationLabel(isVerified: agent.isVerified),
            ],
          ),
        ),
        if (showProfileLink)
          TextButton(
            onPressed: () => openAgentProfile(context, agent.id),
            child: const Text('View profile'),
          ),
      ],
    );
  }
}

/// "Verified agent" or "Not yet verified" — always stated, never implied.
class AgentVerificationLabel extends StatelessWidget {
  const AgentVerificationLabel({super.key, required this.isVerified});
  final bool isVerified;

  @override
  Widget build(BuildContext context) {
    if (isVerified) return const VerifiedBadge(label: 'Verified agent');
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.info_outline_rounded,
          size: 14,
          color: context.tokens.textSecondary,
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            'Not yet verified',
            style: context.text.labelSmall?.copyWith(
              color: context.tokens.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}
