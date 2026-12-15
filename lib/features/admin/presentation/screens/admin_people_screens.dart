import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/models/agent_profile.dart';
import '../../../../shared/models/content_report.dart';
import '../../../../shared/models/user_account.dart';
import '../../../authentication/providers/auth_providers.dart';
import '../../../reports/presentation/widgets/high_risk_widgets.dart';
import '../../../reports/providers/report_providers.dart';
import '../../domain/admin_repository.dart';
import '../../providers/admin_providers.dart';
import '../widgets/admin_widgets.dart';

class AdminUsersScreen extends ConsumerStatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  ConsumerState<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends ConsumerState<AdminUsersScreen> {
  String _query = '';
  UserRole? _role;

  Future<void> _toggle(UserAccount u) async {
    final suspend = !u.isSuspended;
    final ok = await confirmAdmin(
      context,
      title: suspend ? 'Suspend ${u.fullName}?' : 'Reactivate ${u.fullName}?',
      message: suspend
          ? 'They will be signed out and can’t sign in, post listings, send messages or book inspections until reactivated.'
          : 'They will be able to sign in and use Landora again.',
      confirm: suspend ? 'Suspend' : 'Reactivate',
      destructive: suspend,
    );
    if (!ok || !mounted) return;
    await runAdminAction(
      context,
      ref,
      () => ref
          .read(adminRepositoryProvider)
          .setSuspended(u.id, suspended: suspend),
      success: suspend ? 'Account suspended.' : 'Account reactivated.',
      refresh: [adminUsersProvider, adminStatsProvider],
    );
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(currentUserProvider);
    final users = ref.watch(adminUsersProvider((query: _query, role: _role)));
    final risky = ref.watch(adminHighRiskIdsProvider);
    return AdminPage(
      title: 'Users',
      subtitle: 'Every account on Landora.',
      filters: Wrap(
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.md,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          AdminSearchField(
            hint: 'Search name, email or phone',
            onChanged: (v) => setState(() => _query = v),
          ),
          SegmentedButton<UserRole?>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: null, label: Text('All')),
              ButtonSegment(value: UserRole.customer, label: Text('Customers')),
              ButtonSegment(value: UserRole.agent, label: Text('Agents')),
              ButtonSegment(value: UserRole.admin, label: Text('Admins')),
            ],
            selected: {_role},
            onSelectionChanged: (s) => setState(() => _role = s.first),
          ),
        ],
      ),
      child: AdminAsync<List<UserAccount>>(
        value: users,
        onRetry: () => ref.invalidate(adminUsersProvider),
        isEmpty: (l) => l.isEmpty,
        emptyTitle: 'No users found',
        builder: (list) => Column(
          children: [
            for (final u in list)
              AdminRow(
                key: Key('user-${u.id}'),
                leading: CircleAvatar(
                  backgroundColor: context.tokens.subtleSurface,
                  child: Text(
                    u.fullName.isEmpty ? '?' : u.fullName[0].toUpperCase(),
                  ),
                ),
                title: u.fullName.isEmpty ? '(no name)' : u.fullName,
                subtitle: [
                  u.email,
                  ?u.phone,
                ].where((s) => s.isNotEmpty).join(' · '),
                meta: [
                  StatusPill(u.role.label),
                  if (risky.contains(u.id)) const HighRiskPill(),
                  if (u.isSuspended)
                    StatusPill('Suspended', color: context.colors.error),
                  Text(
                    'Joined ${Formatters.date(u.createdAt)}',
                    style: context.text.labelSmall,
                  ),
                ],
                actions: [
                  // Admin accounts and your own are managed by staff.
                  if (risky.contains(u.id))
                    OutlinedButton(
                      key: Key('clear-high-risk-${u.id}'),
                      onPressed: () => clearHighRisk(
                        context,
                        ref,
                        target: u.role == UserRole.agent
                            ? ReportTarget.agent
                            : ReportTarget.customer,
                        subjectId: u.id,
                        name: u.fullName,
                      ),
                      child: const Text('Clear high risk'),
                    )
                  else if (u.role != UserRole.admin && u.id != me?.id)
                    u.isSuspended
                        ? OutlinedButton(
                            key: Key('reactivate-${u.id}'),
                            onPressed: () => _toggle(u),
                            child: const Text('Reactivate'),
                          )
                        : OutlinedButton(
                            key: Key('suspend-${u.id}'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: context.colors.error,
                            ),
                            onPressed: () => _toggle(u),
                            child: const Text('Suspend'),
                          ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class AdminAgentsScreen extends ConsumerStatefulWidget {
  const AdminAgentsScreen({super.key});

  @override
  ConsumerState<AdminAgentsScreen> createState() => _AdminAgentsScreenState();
}

class _AdminAgentsScreenState extends ConsumerState<AdminAgentsScreen> {
  String _query = '';

  Future<void> _revoke(AgentProfile a) async {
    final reason = await askReason(
      context,
      title: 'Remove ${a.fullName}’s verified badge?',
      label: 'Reason (shared with the agent)',
      confirm: 'Remove badge',
      validator: AdminValidator.reason,
    );
    if (reason == null || !mounted) return;
    await runAdminAction(
      context,
      ref,
      () => ref
          .read(adminRepositoryProvider)
          .revokeVerification(a.id, reason: reason),
      success: 'Verification removed.',
      refresh: [adminAgentsProvider, adminStatsProvider],
    );
  }

  Future<void> _suspend(AgentProfile a, {required bool suspend}) async {
    final ok = await confirmAdmin(
      context,
      title: suspend ? 'Suspend ${a.fullName}?' : 'Reactivate ${a.fullName}?',
      message: suspend
          ? 'They lose access to the agent workspace and can’t publish, message or accept inspections. Their listings stay as they are.'
          : 'They will be able to sign in again.',
      confirm: suspend ? 'Suspend' : 'Reactivate',
      destructive: suspend,
    );
    if (!ok || !mounted) return;
    await runAdminAction(
      context,
      ref,
      () => ref
          .read(adminRepositoryProvider)
          .setSuspended(a.id, suspended: suspend),
      success: suspend ? 'Agent suspended.' : 'Agent reactivated.',
      refresh: [adminUsersProvider, adminAgentsProvider, adminStatsProvider],
    );
  }

  @override
  Widget build(BuildContext context) {
    final agents = ref.watch(adminAgentsProvider(_query));
    // Suspension state lives on the account.
    final accounts =
        ref
            .watch(adminUsersProvider((query: '', role: UserRole.agent)))
            .value ??
        const [];
    final suspended = {
      for (final u in accounts)
        if (u.isSuspended) u.id,
    };
    final risky = ref.watch(adminHighRiskIdsProvider);
    return AdminPage(
      title: 'Agents',
      subtitle: 'Agent profiles, verification and access. Agents are verified only by approving an application.',
      filters: AdminSearchField(
        hint: 'Search name, agency, email or city',
        onChanged: (v) => setState(() => _query = v),
      ),
      child: AdminAsync<List<AgentProfile>>(
        value: agents,
        onRetry: () => ref.invalidate(adminAgentsProvider),
        isEmpty: (l) => l.isEmpty,
        emptyTitle: 'No agents found',
        builder: (list) => Column(
          children: [
            for (final a in list)
              AdminRow(
                key: Key('agent-${a.id}'),
                leading: a.avatarUrl == null
                    ? CircleAvatar(
                        backgroundColor: context.tokens.subtleSurface,
                        child: Text(
                          a.fullName.isEmpty
                              ? '?'
                              : a.fullName[0].toUpperCase(),
                        ),
                      )
                    : ClipOval(
                        child: SizedBox.square(
                          dimension: 40,
                          child: AppNetworkImage(a.avatarUrl!),
                        ),
                      ),
                title: a.fullName,
                subtitle: [
                  ?a.agencyName,
                  ?a.email,
                  ?a.phone,
                  if (a.city != null) '${a.city}, ${a.state ?? ''}',
                ].join(' · '),
                meta: [
                  a.isVerified
                      ? StatusPill('Verified', color: context.colors.primary)
                      : const StatusPill('Not verified'),
                  if (risky.contains(a.id)) const HighRiskPill(),
                  if (suspended.contains(a.id))
                    StatusPill('Suspended', color: context.colors.error),
                  if (a.verifiedAt != null)
                    Text(
                      'Verified ${Formatters.date(a.verifiedAt!)}',
                      style: context.text.labelSmall,
                    ),
                ],
                actions: [
                  if (a.isVerified)
                    OutlinedButton(
                      key: Key('revoke-${a.id}'),
                      onPressed: () => _revoke(a),
                      child: const Text('Remove badge'),
                    ),
                  if (risky.contains(a.id))
                    OutlinedButton(
                      key: Key('clear-high-risk-${a.id}'),
                      onPressed: () => clearHighRisk(
                        context,
                        ref,
                        target: ReportTarget.agent,
                        subjectId: a.id,
                        name: a.fullName,
                      ),
                      child: const Text('Clear high risk'),
                    )
                  else
                    suspended.contains(a.id)
                        ? OutlinedButton(
                            onPressed: () => _suspend(a, suspend: false),
                            child: const Text('Reactivate'),
                          )
                        : OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: context.colors.error,
                            ),
                            onPressed: () => _suspend(a, suspend: true),
                            child: const Text('Suspend'),
                          ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
