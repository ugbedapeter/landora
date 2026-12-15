import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/adaptive_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/date_leaf.dart';
import '../../../../core/widgets/feedback_widgets.dart';
import '../../../../shared/enums/inspection_status.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/models/inspection.dart';
import '../../../authentication/providers/auth_providers.dart';
import '../../../reports/presentation/widgets/report_sheet.dart';
import '../../domain/inspection_rules.dart';
import '../../providers/inspection_providers.dart';
import 'slot_picker.dart';

Color inspectionStatusColor(
  BuildContext context,
  InspectionStatus s,
) => switch (s) {
  InspectionStatus.pending || InspectionStatus.rescheduled => AppColors.warning,
  InspectionStatus.accepted || InspectionStatus.completed => AppColors.success,
  InspectionStatus.declined ||
  InspectionStatus.cancelled => context.tokens.textSecondary,
};

class InspectionStatusChip extends StatelessWidget {
  const InspectionStatusChip({super.key, required this.status});
  final InspectionStatus status;

  @override
  Widget build(BuildContext context) {
    final color = inspectionStatusColor(context, status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: AppRadius.brPill,
      ),
      child: Text(
        status.label,
        style: context.text.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// One inspection request with the actions [actor] may take now.
class InspectionCard extends ConsumerStatefulWidget {
  const InspectionCard({
    super.key,
    required this.request,
    required this.actor,
    this.now,
  });

  final InspectionRequest request;
  final InspectionActor actor;
  final DateTime? now;

  @override
  ConsumerState<InspectionCard> createState() => _InspectionCardState();
}

class _InspectionCardState extends ConsumerState<InspectionCard> {
  bool _busy = false;

  DateTime get _now => widget.now ?? DateTime.now();

  String _actionLabel(InspectionStatus to) => switch ((widget.actor, to)) {
    (InspectionActor.agent, InspectionStatus.accepted) => 'Accept',
    (InspectionActor.agent, InspectionStatus.rescheduled) => 'Suggest new time',
    (InspectionActor.agent, InspectionStatus.declined) => 'Decline',
    (InspectionActor.agent, InspectionStatus.completed) => 'Mark completed',
    (InspectionActor.customer, InspectionStatus.accepted) => 'Accept new time',
    (_, InspectionStatus.cancelled) =>
      widget.actor == InspectionActor.customer ? 'Cancel request' : 'Cancel',
    _ => to.label,
  };

  Future<void> _act(InspectionStatus to) async {
    DateTime? proposedFor;
    String? note;
    if (to == InspectionStatus.rescheduled) {
      final result = await showAdaptiveSheet<(DateTime, String)>(
        context,
        builder: (_) => ProposeTimeSheet(request: widget.request, now: _now),
      );
      if (result == null) return;
      (proposedFor, note) = result;
    } else if (to == InspectionStatus.declined ||
        to == InspectionStatus.cancelled) {
      final result = await _confirmWithNote(to);
      if (result == null) return;
      note = result;
    }
    final user = ref.read(currentUserProvider);
    if (user == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(inspectionRepositoryProvider)
          .update(
            user.id,
            widget.request.id,
            to,
            proposedFor: proposedFor,
            note: note,
          );
      ref
        ..invalidate(agentInspectionsProvider)
        ..invalidate(myInspectionsProvider);
      if (mounted) {
        context.showSnack('Inspection updated: ${to.label.toLowerCase()}.');
      }
    } catch (e) {
      if (mounted) context.showSnack(describeError(e), isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Returns the optional note, or null if the user backed out.
  Future<String?> _confirmWithNote(InspectionStatus to) {
    final controller = TextEditingController();
    final agent = widget.actor == InspectionActor.agent;
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          to == InspectionStatus.declined
              ? 'Decline this request?'
              : 'Cancel this inspection?',
        ),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                agent
                    ? 'The customer is notified. You can add a short reason.'
                    : 'The agent is notified.',
                style: context.text.bodyMedium,
              ),
              if (agent) ...[
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'Reason (optional)',
                  controller: controller,
                  maxLines: 3,
                  minLines: 2,
                  maxLength: 500,
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Keep it'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: Text(
              to == InspectionStatus.declined ? 'Decline' : 'Cancel inspection',
            ),
          ),
        ],
      ),
    ).whenComplete(controller.dispose);
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.request;
    final agentView = widget.actor == InspectionActor.agent;
    final actions = InspectionRules.actionsFor(r, widget.actor, now: _now);
    final proposal =
        r.status == InspectionStatus.rescheduled && r.proposedFor != null;

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: AppRadius.brLg,
        border: Border.all(color: context.tokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DateLeaf(date: r.displayTime, muted: r.status.isClosed),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          Formatters.dateTime(r.displayTime),
                          style: context.text.titleSmall,
                        ),
                        InspectionStatusChip(status: r.status),
                      ],
                    ),
                    if (proposal) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        agentView
                            ? 'You proposed this time. Originally requested: ${Formatters.dateTime(r.scheduledFor)}.'
                            : 'The agent proposed this time instead of ${Formatters.dateTime(r.scheduledFor)}.',
                        style: context.text.bodySmall,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xs),
                    if (r.propertyTitle != null)
                      InkWell(
                        onTap: () => context.pushNamed(
                          RouteNames.propertyDetails,
                          pathParameters: {'id': r.propertyId},
                        ),
                        child: Text(
                          r.propertyTitle!,
                          style: context.text.bodyMedium?.copyWith(
                            color: context.colors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    if (agentView)
                      Text(r.customerName, style: context.text.bodyMedium),
                  ],
                ),
              ),
            ],
          ),
          if (r.note != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              '${agentView ? 'Customer' : 'Your'} note: “${r.note}”',
              style: context.text.bodySmall,
            ),
          ],
          if (r.responseNote != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              '${agentView ? 'Your' : 'Agent’s'} note: “${r.responseNote}”',
              style: context.text.bodySmall,
            ),
          ],
          if (actions.isNotEmpty || agentView) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (agentView && r.customerPhone != null)
                  TextButton.icon(
                    onPressed: () =>
                        launchUrl(Uri(scheme: 'tel', path: r.customerPhone)),
                    icon: const Icon(Icons.call_outlined, size: 18),
                    label: Text(r.customerPhone!),
                  ),
                for (final to in actions)
                  to == InspectionStatus.declined ||
                          to == InspectionStatus.cancelled
                      ? OutlinedButton(
                          key: Key('inspection-${r.id}-${to.name}'),
                          onPressed: _busy ? null : () => _act(to),
                          child: Text(_actionLabel(to)),
                        )
                      : FilledButton(
                          key: Key('inspection-${r.id}-${to.name}'),
                          onPressed: _busy ? null : () => _act(to),
                          child: Text(_actionLabel(to)),
                        ),
                if (agentView)
                  TextButton.icon(
                    key: Key('inspection-${r.id}-report'),
                    style: TextButton.styleFrom(
                      foregroundColor: context.tokens.textSecondary,
                    ),
                    onPressed: () => reportCustomer(
                      context,
                      ref,
                      customerId: r.customerId,
                      customerName: r.customerName,
                    ),
                    icon: const Icon(Icons.flag_outlined, size: 18),
                    label: const Text('Report customer'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Agent picks an alternative time. Pops `(time, note)`.
class ProposeTimeSheet extends ConsumerStatefulWidget {
  const ProposeTimeSheet({super.key, required this.request, required this.now});
  final InspectionRequest request;
  final DateTime now;

  @override
  ConsumerState<ProposeTimeSheet> createState() => _ProposeTimeSheetState();
}

class _ProposeTimeSheetState extends ConsumerState<ProposeTimeSheet> {
  final _note = TextEditingController();
  DateTime? _day;
  int? _hour;
  bool _showErrors = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _submit() {
    setState(() => _showErrors = true);
    if (_day == null || _hour == null) return;
    final when = DateTime(_day!.year, _day!.month, _day!.day, _hour!);
    final problem =
        InspectionRules.validateSlot(when, now: widget.now) ??
        InspectionRules.validateNote(_note.text);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    Navigator.of(context).pop((when, _note.text));
  }

  @override
  Widget build(BuildContext context) {
    final booked =
        ref.watch(bookedSlotsProvider(widget.request.propertyId)).value ??
        const <DateTime>{};
    return SheetScaffold(
      title: 'Suggest a new time',
      subtitle:
          'Requested: ${Formatters.dateTime(widget.request.scheduledFor)}',
      footer: AppButton(
        label: 'Send proposal',
        expand: true,
        onPressed: _submit,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null) ...[
            ErrorBanner(message: _error!),
            const SizedBox(height: AppSpacing.md),
          ],
          SlotPicker(
            day: _day,
            hour: _hour,
            now: widget.now,
            booked: booked,
            showErrors: _showErrors,
            onDayChanged: (d) => setState(() => _day = d),
            onHourChanged: (h) => setState(() => _hour = h),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            label: 'Message to the customer (optional)',
            controller: _note,
            maxLines: 3,
            minLines: 2,
            maxLength: 500,
          ),
        ],
      ),
    );
  }
}
