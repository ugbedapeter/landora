import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/enums/property_category.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../properties/domain/entities/property_search_query.dart';
import '../../../properties/domain/price_presets.dart';

/// Buy / Rent / Lease / Short Stay tabs.
class TransactionTypeSelector extends StatelessWidget {
  const TransactionTypeSelector({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final TransactionType value;
  final ValueChanged<TransactionType> onChanged;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: context.colors.surfaceContainerLow,
          borderRadius: AppRadius.brPill,
          border: Border.all(color: context.tokens.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final type in TransactionType.values)
              Semantics(
                selected: type == value,
                button: true,
                child: GestureDetector(
                  onTap: () => onChanged(type),
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: AnimatedContainer(
                      duration: AppDurations.medium,
                      curve: Curves.easeOut,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: type == value
                            ? context.colors.primary
                            : Colors.transparent,
                        borderRadius: AppRadius.brPill,
                      ),
                      child: Text(
                        type.shortLabel,
                        style: context.text.labelMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: type == value
                              ? context.colors.onPrimary
                              : context.tokens.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The hero search form. Lays out inline on wide screens and stacks on
/// narrow ones. Submitting navigates to Explore with the filters in the URL.
class SearchPanel extends StatefulWidget {
  const SearchPanel({super.key, this.elevated = true});

  final bool elevated;

  @override
  State<SearchPanel> createState() => _SearchPanelState();
}

class _SearchPanelState extends State<SearchPanel> {
  final _location = TextEditingController();
  TransactionType _transaction = TransactionType.sale;
  PropertyCategory? _type;
  double? _budget;

  @override
  void dispose() {
    _location.dispose();
    super.dispose();
  }

  void _search() {
    final query = PropertySearchQuery(
      keyword: _location.text.trim(),
      transactionType: _transaction,
      category: _type,
      maxPrice: _budget,
    );
    context.goNamed(
      RouteNames.properties,
      queryParameters: query.toQueryParameters(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final inline = constraints.maxWidth >= 760;

        final location = _Field(
          label: 'Location',
          child: TextField(
            controller: _location,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _search(),
            decoration: const InputDecoration(
              hintText: 'City, area or estate',
              prefixIcon: Icon(Icons.location_on_outlined, size: 20),
            ),
          ),
        );

        final type = _Field(
          label: 'Property type',
          child: DropdownButtonFormField<PropertyCategory?>(
            initialValue: _type,
            isExpanded: true,
            borderRadius: AppRadius.brMd,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.home_work_outlined, size: 20),
            ),
            items: [
              const DropdownMenuItem(value: null, child: Text('Any type')),
              for (final t in PropertyCategory.values)
                DropdownMenuItem(value: t, child: Text(t.label)),
            ],
            onChanged: (v) => setState(() => _type = v),
          ),
        );

        final budget = _Field(
          label: 'Max budget',
          child: DropdownButtonFormField<double?>(
            key: ValueKey(_transaction),
            initialValue: _budget,
            isExpanded: true,
            borderRadius: AppRadius.brMd,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.account_balance_wallet_outlined, size: 20),
            ),
            items: [
              const DropdownMenuItem(value: null, child: Text('No limit')),
              for (final b in pricePresets(_transaction))
                DropdownMenuItem(
                  value: b,
                  child: Text(
                    _transaction.pricePeriod == null
                        ? Formatters.nairaCompact(b)
                        : '${Formatters.nairaCompact(b)} / ${_transaction.pricePeriod}',
                  ),
                ),
            ],
            onChanged: (v) => setState(() => _budget = v),
          ),
        );

        final button = SizedBox(
          height: AppDimensions.inputHeight + 2,
          child: FilledButton.icon(
            onPressed: _search,
            icon: const Icon(Icons.search_rounded, size: 20),
            label: const Text('Search'),
          ),
        );

        return Container(
          padding: EdgeInsets.all(inline ? AppSpacing.xl : AppSpacing.lg),
          decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: AppRadius.brXl,
            border: Border.all(color: context.tokens.border),
            boxShadow: widget.elevated ? AppShadows.lg : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TransactionTypeSelector(
                value: _transaction,
                onChanged: (t) => setState(() {
                  _transaction = t;
                  _budget = null;
                }),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (inline)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(flex: 4, child: location),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(flex: 3, child: type),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(flex: 3, child: budget),
                    const SizedBox(width: AppSpacing.md),
                    button,
                  ],
                )
              else ...[
                location,
                const SizedBox(height: AppSpacing.md),
                type,
                const SizedBox(height: AppSpacing.md),
                budget,
                const SizedBox(height: AppSpacing.lg),
                SizedBox(width: double.infinity, child: button),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: context.text.labelMedium?.copyWith(
            color: context.tokens.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}
