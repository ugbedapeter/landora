import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/adaptive_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/feedback_widgets.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../core/widgets/success_panel.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/models/app_user.dart';
import '../../../../shared/models/property.dart';
import '../../../platform/providers/platform_providers.dart';
import '../../domain/inspection_rules.dart';
import '../../providers/inspection_providers.dart';
import 'slot_picker.dart';

Future<void> showScheduleInspectionSheet(
  BuildContext context, {
  required Property property,
  required AppUser user,
}) => showAdaptiveSheet<void>(
  context,
  builder: (_) => ScheduleInspectionSheet(property: property, user: user),
);

/// Requests an in-person viewing. Taken and too-soon slots are disabled.
/// Nothing is booked until the agent accepts.
class ScheduleInspectionSheet extends ConsumerStatefulWidget {
  const ScheduleInspectionSheet({
    super.key,
    required this.property,
    required this.user,
    this.now,
  });

  final Property property;
  final AppUser user;

  /// Injectable clock for tests.
  final DateTime? now;

  @override
  ConsumerState<ScheduleInspectionSheet> createState() =>
      _ScheduleInspectionSheetState();
}

class _ScheduleInspectionSheetState
    extends ConsumerState<ScheduleInspectionSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _phone = TextEditingController(text: widget.user.phone ?? '');
  final _note = TextEditingController();
  DateTime? _day;
  int? _hour;
  bool _sending = false;
  bool _sent = false;
  bool _showSelectionErrors = false;
  String? _error;

  DateTime get _now => widget.now ?? DateTime.now();

  @override
  void dispose() {
    _phone.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _showSelectionErrors = true);
    final formOk = _formKey.currentState?.validate() ?? false;
    if (!formOk || _day == null || _hour == null) return;
    final when = DateTime(_day!.year, _day!.month, _day!.day, _hour!);
    final slotError = InspectionRules.validateSlot(when, now: _now);
    if (slotError != null) {
      setState(() => _error = slotError);
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref
          .read(inspectionRepositoryProvider)
          .request(
            property: widget.property,
            customer: widget.user,
            phone: _phone.text,
            scheduledFor: when,
            note: _note.text,
          );
      ref
        ..invalidate(myInspectionsProvider)
        ..invalidate(bookedSlotsProvider(widget.property.id));
      if (mounted) setState(() => _sent = true);
    } catch (e) {
      if (mounted) setState(() => _error = describeError(e));
      ref.invalidate(bookedSlotsProvider(widget.property.id));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_sent) {
      return SheetScaffold(
        title: 'Request sent',
        child: Reveal(
          offset: const Offset(0, 20),
          child: SuccessPanel(
            title: '${Formatters.date(_day!)} at ${slotHourLabel(_hour!)}',
            message:
                'The agent will accept this time, suggest another, or decline. '
                'You’ll get a notification, and you can track it under Account → Inspections.',
          ),
        ),
      );
    }

    final enabled =
        ref.watch(platformSettingsProvider).value?.inspectionsEnabled ?? true;
    if (!enabled) {
      return const SheetScaffold(
        title: 'Schedule an inspection',
        child: EmptyState(
          icon: Icons.event_busy_outlined,
          title: 'Booking is paused',
          message: 'Inspection booking is temporarily unavailable. You can still message the agent.',
        ),
      );
    }

    final booked =
        ref.watch(bookedSlotsProvider(widget.property.id)).value ??
        const <DateTime>{};
    return _CenteredSheet(
      title: 'Schedule an inspection',
      subtitle:
          '${widget.property.title} · the agent confirms your preferred slot.',
      footer: AppButton(
        key: const Key('request-inspection'),
        label: 'Send inspection request',
        expand: true,
        isLoading: _sending,
        onPressed: _sending ? null : _submit,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AnimatedSize(
              duration: AppDurations.medium,
              child: _error == null
                  ? const SizedBox(width: double.infinity)
                  : Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: ErrorBanner(message: _error!),
                    ),
            ),
            Reveal(
              offset: const Offset(0, 14),
              child: SlotPicker(
                day: _day,
                hour: _hour,
                now: _now,
                booked: booked,
                showErrors: _showSelectionErrors,
                onDayChanged: (d) => setState(() => _day = d),
                onHourChanged: (h) => setState(() => _hour = h),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Reveal(
              delay: const Duration(milliseconds: 80),
              offset: const Offset(0, 14),
              child: AppTextField(
                label: 'Phone number',
                overlineLabel: true,
                controller: _phone,
                hint: '0803 000 0000',
                keyboardType: TextInputType.phone,
                validator: Validators.nigerianPhone,
                fieldKey: const Key('inspection-phone'),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Reveal(
              delay: const Duration(milliseconds: 140),
              offset: const Offset(0, 14),
              child: AppTextField(
                label: 'Message to agent (optional)',
                overlineLabel: true,
                controller: _note,
                hint: 'I would like to see the property and discuss payment terms.',
                maxLines: 4,
                minLines: 3,
                maxLength: InspectionRules.maxNoteLength,
                textCapitalization: TextCapitalization.sentences,
                validator: InspectionRules.validateNote,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: context.isDark
                    ? context.tokens.imagePlaceholder
                    : const Color(0xFFF5F6F3),
                borderRadius: AppRadius.brMd,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.edit_calendar_outlined,
                    size: 20,
                    color: context.colors.primary,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      'Your name and phone number are shared with the agent '
                      'only. Nothing is booked until the agent confirms.',
                      style: context.text.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Sheet with a centred title, close button, scrolling body and a pinned
/// footer action.
class _CenteredSheet extends StatelessWidget {
  const _CenteredSheet({
    required this.title,
    required this.subtitle,
    required this.child,
    required this.footer,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final Widget footer;

  @override
  Widget build(BuildContext context) {
    final side = context.isMobile ? AppSpacing.xl : AppSpacing.xxl;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Stack(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                side + 24,
                context.isMobile ? 0 : AppSpacing.xxl,
                side + 24,
                AppSpacing.lg,
              ),
              child: Column(
                children: [
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: context.text.headlineSmall?.copyWith(
                      color: context.isDark
                          ? context.tokens.textPrimary
                          : context.colors.primary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: context.text.bodyMedium,
                  ),
                ],
              ),
            ),
            Positioned(
              right: AppSpacing.sm,
              top: context.isMobile ? -AppSpacing.md : AppSpacing.md,
              child: IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ),
          ],
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              side,
              AppSpacing.sm,
              side,
              AppSpacing.lg,
            ),
            child: child,
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(side, AppSpacing.sm, side, side),
            child: footer,
          ),
        ),
      ],
    );
  }
}
