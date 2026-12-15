import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/adaptive_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/feedback_widgets.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../core/widgets/success_panel.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/models/paid_placement.dart';
import '../../../../shared/models/property.dart';
import '../../../authentication/providers/auth_providers.dart';
import '../../providers/promotions_providers.dart';
import 'paid_request_widgets.dart';

Future<void> showPromoteListingSheet(
  BuildContext context,
  Property property, {
  PromotionKind initialKind = PromotionKind.promoted,
}) => showAdaptiveSheet<void>(
  context,
  builder: (_) =>
      PromoteListingSheet(property: property, initialKind: initialKind),
);

/// Asks to feature or promote a live listing. Nothing is charged here: an
/// admin reviews the request first, then the agent pays to go live.
class PromoteListingSheet extends ConsumerStatefulWidget {
  const PromoteListingSheet({
    super.key,
    required this.property,
    this.initialKind = PromotionKind.promoted,
  });

  final Property property;
  final PromotionKind initialKind;

  @override
  ConsumerState<PromoteListingSheet> createState() =>
      _PromoteListingSheetState();
}

class _PromoteListingSheetState extends ConsumerState<PromoteListingSheet> {
  late PromotionKind _kind = widget.initialKind;
  int _weeks = 1;
  bool _sending = false;
  bool _sent = false;
  String? _error;

  Future<void> _submit() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref
          .read(paidPlacementRepositoryProvider)
          .requestPromotion(
            agentId: user.id,
            propertyId: widget.property.id,
            kind: _kind,
            weeks: _weeks,
          );
      refreshPaidPlacements(ref.invalidate);
      if (mounted) setState(() => _sent = true);
    } catch (e) {
      if (mounted) setState(() => _error = describeError(e));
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
            title: 'We’re reviewing your request',
            message:
                'You’ll get a notification once it’s approved. Then you can '
                'pay from Promotions and your listing goes ${_kind.label.toLowerCase()} '
                'straight away.',
          ),
        ),
      );
    }

    final pricing = ref.watch(placementPricingProvider);
    final price = pricing.value?.promotion(_kind, _weeks);
    return SheetScaffold(
      title: 'Boost this listing',
      subtitle: widget.property.title,
      footer: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Total after approval', style: context.text.bodySmall),
                price == null
                    ? Text('…', style: context.text.titleLarge)
                    : AnimatedNaira(
                        price,
                        key: const Key('promotion-price'),
                        style: context.text.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ],
            ),
          ),
          AppButton(
            key: const Key('submit-promotion'),
            label: 'Send for review',
            isLoading: _sending,
            onPressed: _sending || price == null ? null : _submit,
          ),
        ],
      ),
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
          if (pricing.hasError)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: ErrorBanner(message: describeError(pricing.error!)),
            ),
          for (final (i, kind) in PromotionKind.values.indexed) ...[
            Reveal(
              delay: Duration(milliseconds: 70 * i),
              offset: const Offset(0, 14),
              child: _KindCard(
                kind: kind,
                selected: kind == _kind,
                perWeek: pricing.value?.promotion(kind, 1),
                onTap: () => setState(() => _kind = kind),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          const SizedBox(height: AppSpacing.sm),
          Text('How long?', style: context.text.titleSmall),
          const SizedBox(height: AppSpacing.sm),
          Reveal(
            delay: const Duration(milliseconds: 160),
            offset: const Offset(0, 14),
            child: WeekPicker(
              weeks: _weeks,
              onChanged: (w) => setState(() => _weeks = w),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const ReviewFirstNote(
            message:
                'Every request is reviewed by the Landora team first. You '
                'only pay after it’s approved, and the boost starts as soon '
                'as payment is confirmed.',
          ),
        ],
      ),
    );
  }
}

class _KindCard extends StatelessWidget {
  const _KindCard({
    required this.kind,
    required this.selected,
    required this.perWeek,
    required this.onTap,
  });

  final PromotionKind kind;
  final bool selected;
  final double? perWeek;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primary = context.colors.primary;
    return PressScale(
      child: AnimatedContainer(
        duration: AppDurations.medium,
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: selected
              ? context.tokens.subtleSurface
              : context.colors.surface,
          borderRadius: AppRadius.brLg,
          border: Border.all(
            color: selected ? primary : context.tokens.border,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: Key('promotion-kind-${kind.name}'),
            borderRadius: AppRadius.brLg,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: AppDurations.medium,
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: selected ? primary : context.tokens.subtleSurface,
                      borderRadius: AppRadius.brMd,
                    ),
                    child: Icon(
                      kind.icon,
                      color: selected ? context.colors.onPrimary : primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(kind.label, style: context.text.titleSmall),
                        const SizedBox(height: 2),
                        Text(kind.description, style: context.text.bodySmall),
                        if (perWeek != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            '${Formatters.naira(perWeek!)} / week',
                            style: context.text.labelMedium?.copyWith(
                              color: primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  AnimatedScale(
                    scale: selected ? 1 : 0.6,
                    duration: AppDurations.medium,
                    curve: Curves.easeOutBack,
                    child: AnimatedOpacity(
                      opacity: selected ? 1 : 0,
                      duration: AppDurations.medium,
                      child: Icon(Icons.check_circle_rounded, color: primary),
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
