import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/enums/verification_enums.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/models/agent_profile.dart';
import '../../../../shared/models/verification.dart';
import '../../domain/admin_repository.dart';
import '../../providers/admin_providers.dart';
import '../widgets/admin_widgets.dart';

class AdminVerificationScreen extends ConsumerStatefulWidget {
  const AdminVerificationScreen({super.key});

  @override
  ConsumerState<AdminVerificationScreen> createState() =>
      _AdminVerificationScreenState();
}

class _AdminVerificationScreenState
    extends ConsumerState<AdminVerificationScreen> {
  VerificationStatus? _status = VerificationStatus.submitted;

  Future<void> _move(VerificationApplication a, VerificationStatus to) async {
    String? note;
    if (to == VerificationStatus.rejected) {
      note = await askReason(
        context,
        title: 'Request changes from ${a.legalName}',
        label: 'What should the agent fix?',
        confirm: 'Send back',
        validator: (v) => AdminValidator.reason(
          v,
          what: 'the agent a note on what to change',
        ),
      );
      if (note == null) return;
    } else if (to == VerificationStatus.approved) {
      final ok = await confirmAdmin(
        context,
        title: 'Approve ${a.legalName}?',
        message:
            'Confirm you have checked their ID and proof of address. They will get the verified badge, '
            'and a subscription awaiting payment will be opened for their chosen plan.',
        confirm: 'Approve',
      );
      if (!ok) return;
    }
    if (!mounted) return;
    await runAdminAction(
      context,
      ref,
      () => ref
          .read(adminRepositoryProvider)
          .reviewApplication(a.agentId, to, note: note),
      success: switch (to) {
        VerificationStatus.underReview => 'Marked as under review.',
        VerificationStatus.approved => 'Agent verified.',
        _ => 'Sent back to the agent.',
      },
      refresh: [
        adminApplicationsProvider,
        adminStatsProvider,
        adminAgentsProvider,
        adminSubscriptionsProvider,
      ],
    );
  }

  Future<void> _open(VerificationDocument d) async {
    try {
      final url = await ref.read(adminRepositoryProvider).documentUrl(d);
      if (d.type.isPhoto) {
        if (!mounted) return;
        await showDialog<void>(
          context: context,
          builder: (context) => Dialog(
            clipBehavior: Clip.antiAlias,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420, maxHeight: 520),
              child: AppNetworkImage(url.toString(), fit: BoxFit.contain),
            ),
          ),
        );
        return;
      }
      if (!await launchUrl(url, mode: LaunchMode.externalApplication) &&
          mounted) {
        context.showSnack('Couldn’t open the document.', isError: true);
      }
    } catch (e) {
      if (mounted) context.showSnack(describeError(e), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final apps = ref.watch(adminApplicationsProvider(_status));
    // Every application, to count what's in each filter.
    final all = ref.watch(adminApplicationsProvider(null)).value;
    final counts = all == null ? null : countBy(all, (a) => a.status);
    Widget label(String text, VerificationStatus? s, {bool alert = false}) =>
        FilterLabel(
          text,
          count: counts == null ? null : counts[s] ?? 0,
          alert: alert,
        );
    final plans = {
      for (final p
          in ref.watch(adminPlansProvider).value ?? const <SubscriptionPlan>[])
        p.id: p,
    };
    return AdminPage(
      title: 'Verification',
      subtitle: 'Check each agent’s identity documents before approving. Nothing is approved automatically.',
      filters: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SegmentedButton<VerificationStatus?>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(
              value: VerificationStatus.submitted,
              label: label('New', VerificationStatus.submitted, alert: true),
            ),
            ButtonSegment(
              value: VerificationStatus.underReview,
              label: label(
                'Under review',
                VerificationStatus.underReview,
                alert: true,
              ),
            ),
            ButtonSegment(
              value: VerificationStatus.approved,
              label: label('Approved', VerificationStatus.approved),
            ),
            ButtonSegment(
              value: VerificationStatus.rejected,
              label: label('Changes requested', VerificationStatus.rejected),
            ),
            ButtonSegment(value: null, label: label('All', null)),
          ],
          selected: {_status},
          onSelectionChanged: (s) => setState(() => _status = s.first),
        ),
      ),
      child: AdminAsync<List<VerificationApplication>>(
        value: apps,
        onRetry: () => ref.invalidate(adminApplicationsProvider),
        isEmpty: (l) => l.isEmpty,
        emptyTitle: 'No applications',
        emptyMessage: 'Nothing in this queue right now.',
        emptyIcon: Icons.verified_user_outlined,
        builder: (list) => Column(
          children: [
            for (final a in list)
              AdminRow(
                key: Key('application-${a.agentId}'),
                leading: _ApplicantPhoto(
                  document: a.documentOf(
                    VerificationDocumentType.passportPhoto,
                  ),
                  onOpen: _open,
                ),
                title: a.legalName.isEmpty ? 'Unnamed applicant' : a.legalName,
                subtitle: [
                  ?a.businessName,
                  if (a.cacNumber != null) 'CAC ${a.cacNumber}',
                  if (a.idKind != null) '${a.idKind!.label}: ${a.idNumber}',
                  a.phone,
                  a.officeAddress,
                  [a.city, a.state].whereType<String>().join(', '),
                ].where((s) => s.trim().isNotEmpty).join(' · '),
                meta: [
                  StatusPill(
                    a.status.label,
                    color: switch (a.status) {
                      VerificationStatus.approved => context.colors.primary,
                      VerificationStatus.rejected => context.colors.error,
                      _ => context.colors.tertiary,
                    },
                  ),
                  if (a.planId != null)
                    Text(
                      'Plan: ${plans[a.planId] == null ? a.planId : '${plans[a.planId]!.name} · ${Formatters.naira(plans[a.planId]!.monthlyPrice)}/${plans[a.planId]!.periodLabel}'}',
                      style: context.text.labelSmall,
                    ),
                  if (a.submittedAt != null)
                    Text(
                      'Submitted ${Formatters.dateTime(a.submittedAt!.toLocal())}',
                      style: context.text.labelSmall,
                    ),
                  for (final d in a.documents.where((d) => !d.type.isPhoto))
                    ActionChip(
                      avatar: const Icon(Icons.description_outlined, size: 16),
                      label: Text(d.type.label),
                      tooltip: d.fileName,
                      onPressed: () => _open(d),
                    ),
                  if (a.reviewNote != null &&
                      a.status == VerificationStatus.rejected)
                    Text(
                      'Note: ${a.reviewNote}',
                      style: context.text.labelSmall?.copyWith(
                        color: context.colors.error,
                      ),
                    ),
                ],
                actions: [
                  if (a.status == VerificationStatus.submitted)
                    OutlinedButton(
                      key: Key('review-${a.agentId}'),
                      onPressed: () => _move(a, VerificationStatus.underReview),
                      child: const Text('Start review'),
                    ),
                  if (a.status.isAwaitingAdmin) ...[
                    FilledButton(
                      key: Key('approve-${a.agentId}'),
                      onPressed: () => _move(a, VerificationStatus.approved),
                      child: const Text('Approve'),
                    ),
                    OutlinedButton(
                      key: Key('reject-${a.agentId}'),
                      onPressed: () => _move(a, VerificationStatus.rejected),
                      child: const Text('Request changes'),
                    ),
                  ],
                ],
              ),
          ],
        ),
      ),
    );
  }
}

final _applicantPhotoProvider = FutureProvider.autoDispose
    .family<Uri, VerificationDocument>(
      (ref, doc) => ref.watch(adminRepositoryProvider).documentUrl(doc),
    );

/// The applicant's passport photograph, to compare with their ID. Tap to
/// open it full size.
class _ApplicantPhoto extends ConsumerWidget {
  const _ApplicantPhoto({required this.document, required this.onOpen});

  final VerificationDocument? document;
  final ValueChanged<VerificationDocument> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final doc = document;
    final url = doc == null
        ? null
        : ref.watch(_applicantPhotoProvider(doc)).value;
    final placeholder = ColoredBox(
      color: context.tokens.subtleSurface,
      child: Icon(
        doc == null ? Icons.no_photography_outlined : Icons.person_rounded,
        color: context.tokens.textSecondary,
      ),
    );
    return Tooltip(
      message: doc == null ? 'No passport photograph' : 'Passport photograph',
      child: InkWell(
        key: const Key('applicant-photo'),
        customBorder: const CircleBorder(),
        onTap: doc == null ? null : () => onOpen(doc),
        child: ClipOval(
          child: SizedBox.square(
            dimension: 56,
            child: url == null ? placeholder : AppNetworkImage(url.toString()),
          ),
        ),
      ),
    );
  }
}

class AdminSubscriptionsScreen extends ConsumerWidget {
  const AdminSubscriptionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subs = ref.watch(adminSubscriptionsProvider);
    final plans = {
      for (final p
          in ref.watch(adminPlansProvider).value ?? const <SubscriptionPlan>[])
        p.id: p,
    };
    final agents = {
      for (final a
          in ref.watch(adminAgentsProvider('')).value ?? const <AgentProfile>[])
        a.id: a.fullName,
    };

    Future<void> set(AgentSubscription s, SubscriptionStatus to) async {
      final ok = await confirmAdmin(
        context,
        title: 'Mark as ${to.label.toLowerCase()}?',
        message: to.isOpen
            ? 'The agent will be notified. If their verification was '
                  'approved, their verified badge comes back.'
            : 'The agent will be notified, and their verified badge is '
                  'hidden until the subscription is reopened.',
        confirm: 'Update',
        destructive: !to.isOpen,
      );
      if (!ok || !context.mounted) return;
      await runAdminAction(
        context,
        ref,
        () => ref.read(adminRepositoryProvider).setSubscriptionStatus(s.id, to),
        success: 'Subscription updated.',
        refresh: [
          adminSubscriptionsProvider,
          adminStatsProvider,
          adminAgentsProvider,
        ],
      );
    }

    return AdminPage(
      title: 'Subscriptions',
      subtitle:
          'Online payments aren’t enabled yet, so no subscription can be activated. '
          'A subscription becomes active only when the backend records a verified payment.',
      child: AdminAsync<List<AgentSubscription>>(
        value: subs,
        onRetry: () => ref.invalidate(adminSubscriptionsProvider),
        isEmpty: (l) => l.isEmpty,
        emptyTitle: 'No subscriptions',
        emptyMessage: 'Subscriptions are opened when an agent’s verification is approved.',
        emptyIcon: Icons.workspace_premium_outlined,
        builder: (list) => Column(
          children: [
            for (final s in list)
              AdminRow(
                key: Key('subscription-${s.id}'),
                title: agents[s.agentId] ?? s.agentId,
                subtitle: plans[s.planId] == null
                    ? s.planId
                    : '${plans[s.planId]!.name} · ${Formatters.naira(plans[s.planId]!.monthlyPrice)}/${plans[s.planId]!.periodLabel}',
                meta: [
                  StatusPill(
                    s.status.label,
                    color: switch (s.status) {
                      SubscriptionStatus.active => context.colors.primary,
                      SubscriptionStatus.pendingPayment =>
                        context.colors.tertiary,
                      _ => null,
                    },
                  ),
                  if (s.currentPeriodEnd != null)
                    Text(
                      'Paid until ${Formatters.date(s.currentPeriodEnd!)}',
                      style: context.text.labelSmall,
                    ),
                  if (s.createdAt != null)
                    Text(
                      'Opened ${Formatters.date(s.createdAt!)}',
                      style: context.text.labelSmall,
                    ),
                ],
                actions: [
                  const Tooltip(
                    message: 'Activation follows a verified payment. Payments aren’t enabled yet.',
                    child: OutlinedButton(
                      onPressed: null,
                      child: Text('Activate'),
                    ),
                  ),
                  PopupMenuButton<SubscriptionStatus>(
                    key: Key('subscription-menu-${s.id}'),
                    tooltip: 'Change status',
                    onSelected: (to) => set(s, to),
                    itemBuilder: (_) => [
                      for (final to in adminSettableSubscriptionStatuses)
                        if (to != s.status)
                          PopupMenuItem(
                            value: to,
                            child: Text('Mark ${to.label.toLowerCase()}'),
                          ),
                    ],
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
