import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/adaptive_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/feedback_widgets.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/models/content_report.dart';
import '../../../../shared/models/property.dart';
import '../../../authentication/presentation/widgets/sign_in_prompt.dart';
import '../../providers/report_providers.dart';

/// Asks a signed-in visitor why they're reporting [property], then files it.
Future<void> reportListing(
  BuildContext context,
  WidgetRef ref,
  Property property,
) => _report(
  context,
  ref,
  target: ReportTarget.listing,
  subjectId: property.id,
  ownerId: property.agentId,
  subject: property.title,
);

/// Asks a signed-in visitor why they're reporting the agent, then files it.
Future<void> reportAgent(
  BuildContext context,
  WidgetRef ref, {
  required String agentId,
  required String agentName,
}) => _report(
  context,
  ref,
  target: ReportTarget.agent,
  subjectId: agentId,
  ownerId: agentId,
  subject: agentName,
);

/// Asks an agent why they're reporting a customer they've dealt with (in
/// a conversation or an inspection), then files it.
Future<void> reportCustomer(
  BuildContext context,
  WidgetRef ref, {
  required String customerId,
  required String customerName,
}) => _report(
  context,
  ref,
  target: ReportTarget.customer,
  subjectId: customerId,
  ownerId: customerId,
  subject: customerName,
);

Future<void> _report(
  BuildContext context,
  WidgetRef ref, {
  required ReportTarget target,
  required String subjectId,
  required String ownerId,
  required String subject,
}) async {
  final user = requireSignIn(
    context,
    ref,
    'Sign in to report this ${target.label.toLowerCase()}.',
  );
  if (user == null) return;
  if (user.id == ownerId) {
    context.showSnack(
      target == ReportTarget.listing
          ? 'This is your listing.'
          : 'This is your profile.',
    );
    return;
  }
  final sent = await showAdaptiveSheet<bool>(
    context,
    builder: (_) =>
        ReportSheet(target: target, subjectId: subjectId, subject: subject),
  );
  if ((sent ?? false) && context.mounted) {
    context.showSnack('Thanks. The Landora team will review your report.');
  }
}

/// Reason picker and optional details for a report. Pops `true` once filed.
class ReportSheet extends ConsumerStatefulWidget {
  const ReportSheet({
    super.key,
    required this.target,
    required this.subjectId,
    required this.subject,
  });

  final ReportTarget target;

  /// The listing's, agent's or customer's id.
  final String subjectId;
  final String subject;

  @override
  ConsumerState<ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends ConsumerState<ReportSheet> {
  final _formKey = GlobalKey<FormState>();
  final _details = TextEditingController();
  ReportReason? _reason;
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_reason == null) {
      setState(() => _error = 'Choose what’s wrong.');
      return;
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref
          .read(reportRepositoryProvider)
          .submit(
            target: widget.target,
            subjectId: widget.subjectId,
            reason: _reason!,
            details: _details.text,
          );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) setState(() => _error = describeError(e));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final target = widget.target;
    final reason = _reason;
    return SheetScaffold(
      title: 'Report this ${target.label.toLowerCase()}',
      subtitle: widget.subject,
      footer: AppButton(
        key: const Key('send-report'),
        label: 'Send report',
        icon: Icons.flag_outlined,
        expand: true,
        isLoading: _sending,
        onPressed: _sending ? null : _send,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('What’s wrong?', style: context.text.titleSmall),
            const SizedBox(height: AppSpacing.sm),
            for (final r in ReportReason.forTarget(widget.target))
              _ReasonTile(
                reason: r,
                selected: r == reason,
                onTap: () => setState(() {
                  _reason = r;
                  _error = null;
                }),
              ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: reason?.needsDetails ?? false
                  ? 'What happened?'
                  : 'Anything else we should know? (optional)',
              controller: _details,
              maxLines: 4,
              minLines: 2,
              maxLength: ReportRules.maxDetails,
              textCapitalization: TextCapitalization.sentences,
              validator: (v) => ReportRules.validateDetails(reason, v ?? ''),
              fieldKey: const Key('report-details'),
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.md),
              ErrorBanner(message: _error!),
            ],
            const SizedBox(height: AppSpacing.md),
            Text(switch (target) {
              ReportTarget.listing =>
                'Reports are private. The agent isn’t told who sent them.',
              ReportTarget.agent => 'Reports are private. The agent isn’t told who sent them. If you’re in danger, contact the police first.',
              ReportTarget.customer => 'Reports are private. The customer isn’t told who sent them. If you’re in danger, contact the police first.',
            }, style: context.text.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _ReasonTile extends StatelessWidget {
  const _ReasonTile({
    required this.reason,
    required this.selected,
    required this.onTap,
  });

  final ReportReason reason;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primary = context.colors.primary;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Semantics(
        selected: selected,
        inMutuallyExclusiveGroup: true,
        child: Material(
          color: selected
              ? primary.withValues(alpha: 0.08)
              : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.brMd,
            side: BorderSide(color: selected ? primary : context.tokens.border),
          ),
          child: InkWell(
            key: Key('report-reason-${reason.dbValue}'),
            borderRadius: AppRadius.brMd,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm + 2,
              ),
              child: Row(
                children: [
                  Icon(
                    selected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 20,
                    color: selected ? primary : context.tokens.textSecondary,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(reason.label, style: context.text.titleSmall),
                        Text(reason.hint, style: context.text.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
