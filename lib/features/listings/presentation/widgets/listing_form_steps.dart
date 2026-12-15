import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/input_formatters.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../shared/enums/currency.dart';
import '../../../../shared/enums/property_category.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../locations/presentation/widgets/location_selector.dart';
import '../../../properties/domain/entities/amenity.dart';
import '../../domain/entities/listing_input.dart';
import '../../domain/listing_validator.dart';

/// Common contract for each step of the listing form.
abstract class ListingStepWidget extends StatefulWidget {
  const ListingStepWidget({
    super.key,
    required this.input,
    required this.errors,
    required this.onChanged,
  });

  final ListingInput input;
  final Map<String, String> errors;

  /// Receives a change to apply to the editor's latest input, so several
  /// edits in one frame (fast typing, autofill) compose instead of
  /// overwriting each other.
  final ValueChanged<ListingChange> onChanged;
}

/// A change to the listing being edited.
typedef ListingChange = ListingInput Function(ListingInput current);

/// Selectable option tile (category, transaction type).
class OptionCard extends StatelessWidget {
  const OptionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
    this.enabled = true,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primary = context.colors.primary;
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      child: Opacity(
        opacity: enabled ? 1 : 0.45,
        child: Material(
          color: selected
              ? context.tokens.subtleSurface
              : context.colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.brMd,
            side: BorderSide(
              color: selected ? primary : context.tokens.border,
              width: selected ? 2 : 1,
            ),
          ),
          child: InkWell(
            borderRadius: AppRadius.brMd,
            onTap: enabled ? onTap : null,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Icon(
                    icon,
                    color: selected ? primary : context.tokens.textSecondary,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: context.text.titleSmall),
                        if (subtitle != null)
                          Text(subtitle!, style: context.text.bodySmall),
                      ],
                    ),
                  ),
                  if (selected)
                    Icon(Icons.check_circle_rounded, color: primary, size: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FieldError extends StatelessWidget {
  const _FieldError(this.message);
  final String? message;

  @override
  Widget build(BuildContext context) {
    if (message == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Text(
        message!,
        style: context.text.bodySmall?.copyWith(color: context.colors.error),
      ),
    );
  }
}

Widget _grid(
  BuildContext context,
  List<Widget> children, {
  double minTileWidth = 240,
}) => LayoutBuilder(
  builder: (context, constraints) {
    final columns = gridColumnsForWidth(
      constraints.maxWidth,
      minTileWidth: minTileWidth,
    ).clamp(1, 3);
    final width =
        (constraints.maxWidth - (columns - 1) * AppSpacing.md) / columns;
    return Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.md,
      children: [for (final c in children) SizedBox(width: width, child: c)],
    );
  },
);

// 1. Basic information ------------------------------------------------------

class BasicsStep extends ListingStepWidget {
  const BasicsStep({
    super.key,
    required super.input,
    required super.errors,
    required super.onChanged,
  });

  @override
  State<BasicsStep> createState() => _BasicsStepState();
}

class _BasicsStepState extends State<BasicsStep> {
  late final _title = TextEditingController(text: widget.input.title);
  late final _description = TextEditingController(
    text: widget.input.description,
  );

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  /// Emits a change that always carries both text fields, so edits made in
  /// the same frame can't overwrite each other.
  void _emit([ListingChange? change]) => widget.onChanged((current) {
    final base = current.copyWith(
      title: _title.text,
      description: _description.text,
    );
    return change == null ? base : change(base);
  });

  @override
  Widget build(BuildContext context) {
    final input = widget.input;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          label: 'Listing title',
          controller: _title,
          hint: 'e.g. 3 Bedroom Apartment with Pool in Lekki',
          maxLength: ListingValidator.maxTitle,
          showCounter: true,
          textCapitalization: TextCapitalization.words,
          errorText: widget.errors['title'],
          fieldKey: const Key('listing-title'),
          onChanged: (_) => _emit(),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppTextField(
          label: 'Description',
          controller: _description,
          hint: 'Describe the layout, condition, finishing, access and what makes it special.',
          maxLines: 8,
          minLines: 5,
          maxLength: ListingValidator.maxDescription,
          showCounter: true,
          textCapitalization: TextCapitalization.sentences,
          errorText: widget.errors['description'],
          fieldKey: const Key('listing-description'),
          onChanged: (_) => _emit(),
        ),
        const SizedBox(height: AppSpacing.xl),
        Text('Category', style: context.text.titleSmall),
        const SizedBox(height: AppSpacing.md),
        _grid(context, minTileWidth: 200, [
          for (final c in PropertyCategory.values)
            OptionCard(
              key: Key('category-${c.name}'),
              icon: c.icon,
              title: c.label,
              selected: input.category == c,
              onTap: () => _emit((i) {
                final next = i.copyWith(category: c);
                // A short-let property can only be offered as a short let.
                if (c == PropertyCategory.shortlet) {
                  return next.copyWith(
                    transactionType: TransactionType.shortlet,
                  );
                }
                if (ListingValidator.transactionFor(c, next.transactionType) !=
                    null) {
                  return next.copyWith(transactionType: null);
                }
                return next;
              }),
            ),
        ]),
        _FieldError(widget.errors['category']),
      ],
    );
  }
}

// 2. Transaction type -------------------------------------------------------

class TransactionStep extends ListingStepWidget {
  const TransactionStep({
    super.key,
    required super.input,
    required super.errors,
    required super.onChanged,
  });

  static String describe(TransactionType t) => switch (t) {
    TransactionType.sale => 'Outright sale to a buyer',
    TransactionType.rent => 'Residential or commercial rent, priced per year',
    TransactionType.shortlet => 'Furnished stays, priced per night',
    TransactionType.lease => 'Long-term lease, priced per year',
  };

  static IconData iconOf(TransactionType t) => switch (t) {
    TransactionType.sale => Icons.sell_outlined,
    TransactionType.rent => Icons.key_outlined,
    TransactionType.shortlet => Icons.nights_stay_outlined,
    TransactionType.lease => Icons.description_outlined,
  };

  @override
  State<TransactionStep> createState() => _TransactionStepState();
}

class _TransactionStepState extends State<TransactionStep> {
  @override
  Widget build(BuildContext context) {
    final input = widget.input;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _grid(context, minTileWidth: 280, [
          for (final t in TransactionType.values)
            Builder(
              builder: (context) {
                final blocked = input.category == null
                    ? null
                    : ListingValidator.transactionFor(input.category, t);
                return OptionCard(
                  key: Key('transaction-${t.name}'),
                  icon: TransactionStep.iconOf(t),
                  title: t.label,
                  subtitle: blocked ?? TransactionStep.describe(t),
                  selected: input.transactionType == t,
                  enabled: blocked == null,
                  onTap: () =>
                      widget.onChanged((i) => i.copyWith(transactionType: t)),
                );
              },
            ),
        ]),
        _FieldError(widget.errors['transactionType']),
      ],
    );
  }
}

// 3. Pricing ------------------------------------------------------------------

class PricingStep extends ListingStepWidget {
  const PricingStep({
    super.key,
    required super.input,
    required super.errors,
    required super.onChanged,
  });

  @override
  State<PricingStep> createState() => _PricingStepState();
}

class _PricingStepState extends State<PricingStep> {
  late final _price = TextEditingController(
    text: widget.input.price == null
        ? ''
        : ThousandsSeparatorInputFormatter.format(
            widget.input.price!.round().toString(),
          ),
  );

  @override
  void dispose() {
    _price.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final input = widget.input;
    final period = input.transactionType?.pricePeriod;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Currency', style: context.text.labelMedium),
        const SizedBox(height: AppSpacing.sm),
        SegmentedButton<Currency>(
          showSelectedIcon: false,
          segments: [
            for (final c in Currency.values)
              ButtonSegment(value: c, label: Text('${c.symbol} ${c.code}')),
          ],
          selected: {input.currency},
          onSelectionChanged: (s) =>
              widget.onChanged((i) => i.copyWith(currency: s.first)),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppTextField(
          label: period == null ? 'Price' : 'Price per $period',
          controller: _price,
          keyboardType: TextInputType.number,
          inputFormatters: const [ThousandsSeparatorInputFormatter()],
          prefixText: '${input.currency.symbol} ',
          suffixText: period == null ? null : '/ $period',
          errorText: widget.errors['price'],
          fieldKey: const Key('listing-price'),
          helperText: input.currency == Currency.usd
              ? 'Prices are usually shown in naira; use dollars only where the property is priced in dollars.'
              : null,
          onChanged: (v) => widget.onChanged(
            (i) => i.copyWith(price: ListingValidator.parseAmount(v)),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('Price is negotiable'),
          subtitle: const Text(
            'Shown on the listing and included in “negotiable” searches.',
          ),
          value: input.negotiable,
          onChanged: (v) => widget.onChanged((i) => i.copyWith(negotiable: v)),
        ),
      ],
    );
  }
}

// 4. Location ----------------------------------------------------------------

class LocationStep extends ListingStepWidget {
  const LocationStep({
    super.key,
    required super.input,
    required super.errors,
    required super.onChanged,
  });

  @override
  State<LocationStep> createState() => _LocationStepState();
}

class _LocationStepState extends State<LocationStep> {
  late final _address = TextEditingController(text: widget.input.address);

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final input = widget.input;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LocationSelector(
          value: (state: input.state, city: input.city, lga: input.lga),
          showLga: true,
          stacked: false,
          errors: widget.errors,
          onChanged: (l) => widget.onChanged(
            (i) => i.copyWith(state: l.state, city: l.city, lga: l.lga),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppTextField(
          label: 'Street address or landmark',
          controller: _address,
          hint: 'e.g. 12 Admiralty Way, Lekki Phase 1',
          textCapitalization: TextCapitalization.words,
          errorText: widget.errors['address'],
          fieldKey: const Key('listing-address'),
          helperText: 'Shown on the listing. Leave out flat numbers if you prefer to share them after enquiry.',
          onChanged: (v) => widget.onChanged((i) => i.copyWith(address: v)),
        ),
      ],
    );
  }
}

// 5. Specifications -----------------------------------------------------------

class SpecificationsStep extends ListingStepWidget {
  const SpecificationsStep({
    super.key,
    required super.input,
    required super.errors,
    required super.onChanged,
  });

  @override
  State<SpecificationsStep> createState() => _SpecificationsStepState();
}

class _SpecificationsStepState extends State<SpecificationsStep> {
  String _text(num? v) => v == null
      ? ''
      : (v == v.roundToDouble() ? v.round().toString() : v.toString());

  late final _bedrooms = TextEditingController(
    text: _text(widget.input.bedrooms),
  );
  late final _bathrooms = TextEditingController(
    text: _text(widget.input.bathrooms),
  );
  late final _toilets = TextEditingController(
    text: _text(widget.input.toilets),
  );
  late final _parking = TextEditingController(
    text: _text(widget.input.parkingSpaces),
  );
  late final _size = TextEditingController(text: _text(widget.input.sizeSqm));
  late final _land = TextEditingController(
    text: _text(widget.input.landSizeSqm),
  );

  @override
  void dispose() {
    for (final c in [_bedrooms, _bathrooms, _toilets, _parking, _size, _land]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.input.category;
    if (c == null) {
      return Text(
        'Choose a category in step 1 to see the relevant specifications.',
        style: context.text.bodyMedium,
      );
    }
    final digits = [FilteringTextInputFormatter.digitsOnly];
    final decimals = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))];
    String label(String base, bool required) =>
        required ? base : '$base (optional)';

    final fields = <Widget>[
      if (c.hasBedrooms)
        AppTextField(
          label: label('Bedrooms', c.bedroomsRequired),
          controller: _bedrooms,
          keyboardType: TextInputType.number,
          inputFormatters: digits,
          prefixIcon: Icons.bed_outlined,
          errorText: widget.errors['bedrooms'],
          fieldKey: const Key('listing-bedrooms'),
          onChanged: (v) => widget.onChanged(
            (i) => i.copyWith(bedrooms: ListingValidator.parseCount(v)),
          ),
        ),
      if (c.hasBathrooms)
        AppTextField(
          label: label('Bathrooms', c.bedroomsRequired),
          controller: _bathrooms,
          keyboardType: TextInputType.number,
          inputFormatters: digits,
          prefixIcon: Icons.bathtub_outlined,
          errorText: widget.errors['bathrooms'],
          fieldKey: const Key('listing-bathrooms'),
          onChanged: (v) => widget.onChanged(
            (i) => i.copyWith(bathrooms: ListingValidator.parseCount(v)),
          ),
        ),
      if (c.hasToilets)
        AppTextField(
          label: label('Toilets', false),
          controller: _toilets,
          keyboardType: TextInputType.number,
          inputFormatters: digits,
          prefixIcon: Icons.wc_outlined,
          errorText: widget.errors['toilets'],
          onChanged: (v) => widget.onChanged(
            (i) => i.copyWith(toilets: ListingValidator.parseCount(v)),
          ),
        ),
      if (c.hasParking)
        AppTextField(
          label: label('Parking spaces', false),
          controller: _parking,
          keyboardType: TextInputType.number,
          inputFormatters: digits,
          prefixIcon: Icons.local_parking_rounded,
          errorText: widget.errors['parkingSpaces'],
          onChanged: (v) => widget.onChanged(
            (i) => i.copyWith(parkingSpaces: ListingValidator.parseCount(v)),
          ),
        ),
      if (c.hasFloorArea)
        AppTextField(
          label: label('Property size', false),
          controller: _size,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: decimals,
          prefixIcon: Icons.square_foot_rounded,
          suffixText: 'm²',
          errorText: widget.errors['sizeSqm'],
          onChanged: (v) => widget.onChanged(
            (i) => i.copyWith(sizeSqm: ListingValidator.parseAmount(v)),
          ),
        ),
      if (c.hasLandSize)
        AppTextField(
          label: label('Land size', c.landSizeRequired),
          controller: _land,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: decimals,
          prefixIcon: Icons.crop_free_rounded,
          suffixText: 'm²',
          helperText: c == PropertyCategory.land
              ? 'A standard plot in Lagos is about 600 m².'
              : null,
          errorText: widget.errors['landSizeSqm'],
          fieldKey: const Key('listing-land-size'),
          onChanged: (v) => widget.onChanged(
            (i) => i.copyWith(landSizeSqm: ListingValidator.parseAmount(v)),
          ),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Fields shown depend on the category: ${c.label}.',
          style: context.text.bodySmall,
        ),
        const SizedBox(height: AppSpacing.lg),
        _grid(context, fields, minTileWidth: 260),
      ],
    );
  }
}

// 6. Amenities -------------------------------------------------------------

class AmenitiesStep extends ListingStepWidget {
  const AmenitiesStep({
    super.key,
    required super.input,
    required super.errors,
    required super.onChanged,
  });

  @override
  State<AmenitiesStep> createState() => _AmenitiesStepState();
}

class _AmenitiesStepState extends State<AmenitiesStep> {
  @override
  Widget build(BuildContext context) {
    final input = widget.input;
    final c = input.category;
    final available = c == null ? Amenities.all : Amenities.forCategory(c);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${input.amenities.length} selected · optional',
          style: context.text.bodySmall,
        ),
        const SizedBox(height: AppSpacing.lg),
        for (final group in AmenityGroup.values)
          if (available.any((a) => a.group == group)) ...[
            Text(group.label, style: context.text.titleSmall),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final a in available.where((a) => a.group == group))
                  FilterChip(
                    avatar: Icon(
                      a.icon,
                      size: 16,
                      color: input.amenities.contains(a.id)
                          ? context.colors.onPrimary
                          : null,
                    ),
                    label: Text(a.label),
                    selected: input.amenities.contains(a.id),
                    onSelected: (on) => widget.onChanged(
                      (i) => i.copyWith(
                        amenities: on
                            ? {...i.amenities, a.id}
                            : ({...i.amenities}..remove(a.id)),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
          ],
      ],
    );
  }
}

/// Price line for the preview step.
String previewPrice(ListingInput input) {
  final price = input.price;
  if (price == null) return 'Price not set';
  final amount = input.currency == Currency.ngn
      ? Formatters.naira(price)
      : '${input.currency.symbol}${Formatters.number(price)}';
  final period = input.transactionType?.pricePeriod;
  return period == null ? amount : '$amount / $period';
}

/// Maximum width for form content.
const double listingFormMaxWidth = AppDimensions.maxFormWidth * 2;
