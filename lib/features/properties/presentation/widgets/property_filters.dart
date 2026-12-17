import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../shared/enums/currency.dart';
import '../../../../shared/enums/property_category.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../locations/presentation/widgets/location_selector.dart';
import '../../domain/entities/property_search_query.dart';
import '../../domain/price_presets.dart';

/// Titled group inside a filter panel.
class FilterSection extends StatelessWidget {
  const FilterSection({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: context.text.titleSmall),
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    );
  }
}

/// Single-select chips with an optional "Any" choice that maps to null.
class ChoiceChipGroup<T> extends StatelessWidget {
  const ChoiceChipGroup({
    super.key,
    required this.options,
    required this.selected,
    required this.labelOf,
    required this.onChanged,
    this.anyLabel = 'Any',
    this.iconOf,
  });

  final List<T> options;
  final T? selected;
  final String Function(T) labelOf;
  final IconData Function(T)? iconOf;
  final ValueChanged<T?> onChanged;

  /// Null hides the "Any" chip (selection required).
  final String? anyLabel;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        if (anyLabel != null)
          PressScale(
            scale: 0.94,
            child: ChoiceChip(
              label: Text(anyLabel!),
              selected: selected == null,
              onSelected: (_) => onChanged(null),
            ),
          ),
        for (final o in options)
          PressScale(
            scale: 0.94,
            child: ChoiceChip(
              avatar: iconOf == null
                  ? null
                  : Icon(
                      iconOf!(o),
                      size: 16,
                      color: selected == o ? context.colors.onPrimary : null,
                    ),
              label: Text(labelOf(o)),
              selected: selected == o,
              onSelected: (_) =>
                  onChanged(selected == o && anyLabel != null ? null : o),
            ),
          ),
      ],
    );
  }
}

/// "Any, 1+, 2+ … 5+" minimum-count selector (bedrooms, bathrooms).
class CountSelector extends StatelessWidget {
  const CountSelector({
    super.key,
    required this.value,
    required this.onChanged,
    this.max = 5,
    this.semanticLabel,
  });

  final int? value;
  final ValueChanged<int?> onChanged;
  final int max;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      child: ChoiceChipGroup<int>(
        options: [for (var i = 1; i <= max; i++) i],
        selected: value,
        labelOf: (n) => '$n+',
        onChanged: onChanged,
      ),
    );
  }
}

/// Min/max price from presets suited to the transaction type. Values from
/// a shared link that aren't presets are kept as extra options.
class PriceRangeFilter extends StatelessWidget {
  const PriceRangeFilter({
    super.key,
    required this.transactionType,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final TransactionType? transactionType;
  final double? min;
  final double? max;
  final void Function(double? min, double? max) onChanged;

  @override
  Widget build(BuildContext context) {
    final presets = {...pricePresets(transactionType), ?min, ?max}.toList()
      ..sort();
    final period = transactionType?.pricePeriod;

    Widget dropdown({
      required String label,
      required double? value,
      required String anyLabel,
      required bool Function(double) allowed,
      required ValueChanged<double?> onSelect,
    }) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: context.text.labelMedium),
          const SizedBox(height: AppSpacing.xs),
          DropdownButtonFormField<double>(
            key: ValueKey('$label-$value-$transactionType'),
            initialValue: value,
            isExpanded: true,
            items: [
              DropdownMenuItem<double>(child: Text(anyLabel)),
              for (final p in presets.where(allowed))
                DropdownMenuItem(
                  value: p,
                  child: Text(Formatters.nairaCompact(p)),
                ),
            ],
            onChanged: onSelect,
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: dropdown(
                label: 'Min',
                value: min,
                anyLabel: 'No min',
                allowed: (p) => max == null || p <= max!,
                onSelect: (v) => onChanged(v, max),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: dropdown(
                label: 'Max',
                value: max,
                anyLabel: 'No max',
                allowed: (p) => min == null || p >= min!,
                onSelect: (v) => onChanged(min, v),
              ),
            ),
          ],
        ),
        if (period != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text('Prices per $period', style: context.text.bodySmall),
        ],
      ],
    );
  }
}

/// Labelled switch row.
class FilterSwitch extends StatelessWidget {
  const FilterSwitch({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile.adaptive(
      contentPadding: EdgeInsets.zero,
      title: Text(
        title,
        style: context.text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      subtitle: subtitle == null
          ? null
          : Text(subtitle!, style: context.text.bodySmall),
      value: value,
      onChanged: onChanged,
    );
  }
}

/// Sort order selector.
class SortDropdown extends StatelessWidget {
  const SortDropdown({super.key, required this.value, required this.onChanged});

  final PropertySort value;
  final ValueChanged<PropertySort> onChanged;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<PropertySort>(
      tooltip: 'Sort results',
      initialValue: value,
      onSelected: onChanged,
      itemBuilder: (_) => [
        for (final s in PropertySort.values)
          CheckedPopupMenuItem(
            value: s,
            checked: s == value,
            child: Text(s.label),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.swap_vert_rounded,
              size: 18,
              color: context.tokens.textSecondary,
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                value.label,
                style: context.text.labelMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Icon(Icons.arrow_drop_down_rounded),
          ],
        ),
      ),
    );
  }
}

/// The complete filter panel. Stateless over [value]: the desktop sidebar
/// applies each change immediately; the mobile sheet holds a draft.
class PropertyFilters extends StatelessWidget {
  const PropertyFilters({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final PropertySearchQuery value;
  final ValueChanged<PropertySearchQuery> onChanged;

  @override
  Widget build(BuildContext context) {
    final q = value;
    final category = q.category;
    final showRooms = category == null || category.hasBedrooms;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stagger(
          0,
          FilterSection(
            title: 'Looking to',
            child: ChoiceChipGroup<TransactionType>(
              options: TransactionType.values,
              selected: q.transactionType,
              labelOf: (t) => t.shortLabel,
              onChanged: (t) => onChanged(
                // Price presets differ per type, so reset the price range.
                q.copyWith(transactionType: t, minPrice: null, maxPrice: null),
              ),
            ),
          ),
        ),
        _stagger(
          1,
          FilterSection(
            title: 'Property type',
            child: ChoiceChipGroup<PropertyCategory>(
              options: PropertyCategory.values,
              selected: category,
              labelOf: (c) => c.pluralLabel,
              iconOf: (c) => c.icon,
              onChanged: (c) => onChanged(
                q.copyWith(
                  category: c,
                  minBedrooms: c == null || c.hasBedrooms
                      ? q.minBedrooms
                      : null,
                  minBathrooms: c == null || c.hasBathrooms
                      ? q.minBathrooms
                      : null,
                ),
              ),
            ),
          ),
        ),
        _stagger(
          2,
          FilterSection(
            title: 'Location',
            child: LocationSelector(
              value: (state: q.state, city: q.city, lga: q.lga),
              showLga: true,
              anyStateLabel: 'Any state',
              onChanged: (l) => onChanged(
                q.copyWith(state: l.state, city: l.city, lga: l.lga),
              ),
              onLocated: (place) => onChanged(q.near(place)),
            ),
          ),
        ),
        _stagger(
          3,
          FilterSection(
            title: 'Price range',
            child: PriceRangeFilter(
              transactionType: q.transactionType,
              min: q.minPrice,
              max: q.maxPrice,
              onChanged: (min, max) =>
                  onChanged(q.copyWith(minPrice: min, maxPrice: max)),
            ),
          ),
        ),
        _stagger(
          4,
          AnimatedSize(
            duration: reduceMotion(context)
                ? Duration.zero
                : const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              child: !showRooms
                  ? const SizedBox(
                      key: ValueKey('no-rooms'),
                      width: double.infinity,
                    )
                  : Column(
                      key: const ValueKey('rooms'),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        FilterSection(
                          title: 'Bedrooms',
                          child: CountSelector(
                            value: q.minBedrooms,
                            semanticLabel: 'Minimum bedrooms',
                            onChanged: (n) =>
                                onChanged(q.copyWith(minBedrooms: n)),
                          ),
                        ),
                        FilterSection(
                          title: 'Bathrooms',
                          child: CountSelector(
                            value: q.minBathrooms,
                            semanticLabel: 'Minimum bathrooms',
                            onChanged: (n) =>
                                onChanged(q.copyWith(minBathrooms: n)),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
        _stagger(
          5,
          FilterSection(
            title: 'More filters',
            child: Column(
              children: [
                FilterSwitch(
                  title: 'Verified agents only',
                  subtitle: 'Agents approved by the Landora review team',
                  value: q.verifiedOnly,
                  onChanged: (v) => onChanged(q.copyWith(verifiedOnly: v)),
                ),
                FilterSwitch(
                  title: 'Negotiable price',
                  value: q.negotiableOnly,
                  onChanged: (v) => onChanged(q.copyWith(negotiableOnly: v)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Filter groups settle in one after another when the panel opens.
  static Widget _stagger(int i, Widget child) => Reveal(
    delay: Duration(milliseconds: 120 + 55 * i),
    duration: const Duration(milliseconds: 480),
    offset: const Offset(-14, 0),
    child: child,
  );
}

/// Removable chips summarising the active filters.
class ActiveFilterChips extends StatelessWidget {
  const ActiveFilterChips({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final PropertySearchQuery value;
  final ValueChanged<PropertySearchQuery> onChanged;

  @override
  Widget build(BuildContext context) {
    final q = value;
    String price() {
      final min = q.minPrice, max = q.maxPrice;
      if (min != null && max != null) {
        return '${Formatters.nairaCompact(min)} – ${Formatters.nairaCompact(max)}';
      }
      if (min != null) return 'From ${Formatters.nairaCompact(min)}';
      return 'Up to ${Formatters.nairaCompact(max!)}';
    }

    final chips = <(String, PropertySearchQuery)>[
      if (q.transactionType != null)
        (q.transactionType!.label, q.copyWith(transactionType: null)),
      if (q.category != null)
        (q.category!.pluralLabel, q.copyWith(category: null)),
      if (q.state != null)
        (
          q.state == 'FCT' ? 'FCT (Abuja)' : q.state!,
          q.copyWith(state: null, city: null, lga: null),
        ),
      if (q.lga != null) ('${q.lga} LGA', q.copyWith(lga: null)),
      if (q.city != null) (q.city!, q.copyWith(city: null)),
      if (q.minPrice != null || q.maxPrice != null)
        (price(), q.copyWith(minPrice: null, maxPrice: null)),
      if (q.minBedrooms != null)
        ('${q.minBedrooms}+ beds', q.copyWith(minBedrooms: null)),
      if (q.minBathrooms != null)
        ('${q.minBathrooms}+ baths', q.copyWith(minBathrooms: null)),
      if (q.verifiedOnly) ('Verified agents', q.copyWith(verifiedOnly: false)),
      if (q.negotiableOnly) ('Negotiable', q.copyWith(negotiableOnly: false)),
    ];
    if (chips.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final (label, without) in chips)
          _PopIn(
            key: ValueKey(label),
            child: InputChip(
              label: Text(label),
              onDeleted: () => onChanged(without),
              deleteButtonTooltipMessage: 'Remove $label',
            ),
          ),
        TextButton(
          onPressed: () => onChanged(q.clearFilters()),
          child: const Text('Clear all'),
        ),
      ],
    );
  }
}

/// Scales a newly added chip in from slightly smaller, once.
class _PopIn extends StatelessWidget {
  const _PopIn({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: reduceMotion(context)
          ? Duration.zero
          : const Duration(milliseconds: 320),
      curve: Curves.easeOutBack,
      child: child,
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.scale(scale: 0.8 + 0.2 * t, child: child),
      ),
    );
  }
}
