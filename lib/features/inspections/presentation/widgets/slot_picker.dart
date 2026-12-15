import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../domain/inspection_rules.dart';
import '../../../../core/widgets/adaptive.dart';

String slotHourLabel(int h) => Formatters.time(DateTime(2000, 1, 1, h));

/// Preferred date (field + quick-pick strip) and hourly time slots. Slots
/// that are taken or too soon are disabled, so only valid times can be
/// chosen.
class SlotPicker extends StatelessWidget {
  const SlotPicker({
    super.key,
    required this.day,
    required this.hour,
    required this.onDayChanged,
    required this.onHourChanged,
    required this.now,
    this.booked = const {},
    this.showErrors = false,
    this.dateLabel = 'Preferred date',
    this.timeLabel = 'Preferred time',
  });

  final DateTime? day;
  final int? hour;
  final ValueChanged<DateTime> onDayChanged;
  final ValueChanged<int?> onHourChanged;
  final DateTime now;
  final Set<DateTime> booked;
  final bool showErrors;
  final String dateLabel;
  final String timeLabel;

  DateTime get _today => DateTime(now.year, now.month, now.day);

  /// Today plus the next 14 days.
  List<DateTime> get _quickDays => [
    for (var i = 0; i <= 14; i++)
      DateTime(_today.year, _today.month, _today.day + i),
  ];

  /// Null when [h] on [d] can be booked, otherwise why not.
  String? _slotProblem(DateTime d, int h) {
    final when = DateTime(d.year, d.month, d.day, h);
    if (booked.contains(when)) return 'Taken';
    return InspectionRules.validateSlot(when, now: now) == null
        ? null
        : 'Unavailable';
  }

  bool _dayHasSlots(DateTime d) =>
      InspectionRules.slotHours.any((h) => _slotProblem(d, h) == null);

  Future<void> _pickOtherDate(BuildContext context) async {
    final picked = await pickDate(
      context,
      first: _today,
      last: _today.add(const Duration(days: InspectionRules.bookableDays)),
      initial:
          day ??
          _quickDays.firstWhere(
            _dayHasSlots,
            orElse: () => _today.add(const Duration(days: 1)),
          ),
      selectable: _dayHasSlots,
      helpText: 'Inspection date',
      unavailableMessage: 'No free slots that day',
    );
    if (picked != null) _select(picked);
  }

  void _select(DateTime d) {
    onDayChanged(d);
    if (hour != null && _slotProblem(d, hour!) != null) onHourChanged(null);
  }

  @override
  Widget build(BuildContext context) {
    final days = _quickDays.where(_dayHasSlots).toList();
    final customDay = day != null && !days.contains(day) ? day : null;
    final errorStyle = context.text.bodySmall?.copyWith(
      color: context.colors.error,
    );
    final dayError = showErrors && day == null;
    final timeError = showErrors && day != null && hour == null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FieldCaption(dateLabel),
        const SizedBox(height: AppSpacing.sm),
        _PickerField(
          icon: Icons.calendar_month_outlined,
          text: day == null ? 'Choose a date' : Formatters.date(day!),
          placeholder: day == null,
          error: dayError,
          onTap: () => _pickOtherDate(context),
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          height: 78,
          child: ListView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            children: [
              for (final d in [?customDay, ...days])
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: _DayChip(
                    day: d,
                    selected: d == day,
                    onTap: () => _select(d),
                  ),
                ),
            ],
          ),
        ),
        if (dayError) ...[
          const SizedBox(height: AppSpacing.xs),
          Text('Choose a date', style: errorStyle),
        ],
        const SizedBox(height: AppSpacing.xl),
        FieldCaption(timeLabel),
        const SizedBox(height: AppSpacing.sm),
        AnimatedSize(
          duration: AppDurations.slow,
          curve: Curves.easeInOutCubic,
          alignment: Alignment.topCenter,
          child: day == null
              ? const _PickerField(
                  icon: Icons.schedule_rounded,
                  text: 'Pick a date to see available times',
                  placeholder: true,
                )
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 440 ? 4 : 3;
                    const gap = AppSpacing.sm;
                    final width =
                        (constraints.maxWidth - gap * (columns - 1)) / columns;
                    const hours = InspectionRules.slotHours;
                    return Wrap(
                      spacing: gap,
                      runSpacing: gap,
                      children: [
                        for (var i = 0; i < hours.length; i++)
                          SizedBox(
                            width: width,
                            child: Reveal(
                              key: ValueKey('${day!.toIso8601String()}-$i'),
                              delay: Duration(milliseconds: 25 * i),
                              offset: const Offset(0, 8),
                              duration: const Duration(milliseconds: 380),
                              child: _SlotPill(
                                key: Key('slot-${hours[i]}'),
                                hour: hours[i],
                                problem: _slotProblem(day!, hours[i]),
                                selected: hour == hours[i],
                                onTap: () => onHourChanged(hours[i]),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
        ),
        if (timeError) ...[
          const SizedBox(height: AppSpacing.xs),
          Text('Choose a time', style: errorStyle),
        ],
      ],
    );
  }
}

/// Read-only field look-alike that opens a picker.
class _PickerField extends StatelessWidget {
  const _PickerField({
    required this.icon,
    required this.text,
    this.placeholder = false,
    this.error = false,
    this.onTap,
  });

  final IconData icon;
  final String text;
  final bool placeholder;
  final bool error;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.brMd,
        side: BorderSide(
          color: error ? context.colors.error : context.tokens.border,
        ),
      ),
      child: InkWell(
        borderRadius: AppRadius.brMd,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              Icon(icon, size: 20, color: context.tokens.textSecondary),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: AnimatedSwitcher(
                  duration: AppDurations.medium,
                  layoutBuilder: (current, previous) => Stack(
                    alignment: Alignment.centerLeft,
                    children: [...previous, ?current],
                  ),
                  child: Text(
                    text,
                    key: ValueKey(text),
                    style: placeholder
                        ? context.text.bodyMedium
                        : context.text.bodyLarge,
                  ),
                ),
              ),
              if (onTap != null)
                Icon(
                  Icons.expand_more_rounded,
                  color: context.tokens.textSecondary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlotPill extends StatelessWidget {
  const _SlotPill({
    super.key,
    required this.hour,
    required this.problem,
    required this.selected,
    required this.onTap,
  });

  final int hour;
  final String? problem;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = problem == null;
    final fg = selected
        ? context.colors.onPrimary
        : enabled
        ? context.tokens.textPrimary
        : context.tokens.textSecondary.withValues(alpha: 0.6);
    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected,
      label:
          '${slotHourLabel(hour)}${problem == 'Taken'
              ? ', taken'
              : enabled
              ? ''
              : ', unavailable'}',
      excludeSemantics: true,
      child: PressScale(
        child: GestureDetector(
          onTap: enabled ? onTap : null,
          child: MouseRegion(
            cursor: enabled
                ? SystemMouseCursors.click
                : SystemMouseCursors.forbidden,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected
                    ? context.colors.primary
                    : enabled
                    ? context.colors.surface
                    : context.tokens.imagePlaceholder,
                borderRadius: AppRadius.brMd,
                border: Border.all(
                  color: selected
                      ? context.colors.primary
                      : context.tokens.border,
                ),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: context.colors.primary.withValues(alpha: 0.25),
                          blurRadius: 12,
                          offset: const Offset(0, 5),
                        ),
                      ]
                    : null,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    slotHourLabel(hour),
                    style: context.text.labelMedium?.copyWith(
                      color: fg,
                      fontWeight: FontWeight.w600,
                      decoration: problem == 'Taken'
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  if (problem == 'Taken')
                    Text(
                      'taken',
                      style: context.text.labelSmall?.copyWith(
                        color: fg,
                        fontSize: 10,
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

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.day,
    required this.selected,
    required this.onTap,
  });

  final DateTime day;
  final bool selected;
  final VoidCallback onTap;

  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context) {
    final fg = selected ? context.colors.onPrimary : context.tokens.textPrimary;
    final muted = selected
        ? context.colors.onPrimary.withValues(alpha: 0.8)
        : context.tokens.textSecondary;
    return Semantics(
      button: true,
      selected: selected,
      label: Formatters.date(day),
      excludeSemantics: true,
      child: PressScale(
        child: GestureDetector(
          onTap: onTap,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              width: 60,
              decoration: BoxDecoration(
                color: selected
                    ? context.colors.primary
                    : context.colors.surface,
                borderRadius: AppRadius.brMd,
                border: Border.all(
                  color: selected
                      ? context.colors.primary
                      : context.tokens.border,
                ),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: context.colors.primary.withValues(alpha: 0.28),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ]
                    : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _weekdays[day.weekday - 1].toUpperCase(),
                    style: context.text.labelSmall?.copyWith(
                      color: muted,
                      fontSize: 10,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${day.day}',
                    style: context.text.titleMedium?.copyWith(
                      color: fg,
                      fontSize: 18,
                    ),
                  ),
                  Text(
                    Formatters.shortDate(day).split(' ').last,
                    style: context.text.labelSmall?.copyWith(color: muted),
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
