import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../data/repositories/location_repository.dart';
import '../../domain/detected_location.dart';
import 'use_my_location.dart';

/// A chosen location. Changing the state clears the city and LGA.
typedef LocationSelection = ({String? state, String? city, String? lga});

class _Labelled extends StatelessWidget {
  const _Labelled({
    required this.label,
    required this.child,
    this.overline = false,
  });
  final String label;
  final Widget child;
  final bool overline;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (overline)
          FieldCaption(label)
        else
          Text(label, style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: AppSpacing.sm),
        child,
      ],
    );
  }
}

/// All 36 states and the FCT.
class StateDropdown extends ConsumerWidget {
  const StateDropdown({
    super.key,
    required this.value,
    required this.onChanged,
    this.label = 'State',
    this.anyLabel,
    this.errorText,
    this.validator,
    this.overlineLabel = false,
  });

  final String? value;
  final ValueChanged<String?> onChanged;
  final String label;

  /// Show [label] as an uppercase caption (see [FieldCaption]).
  final bool overlineLabel;

  /// When set, adds a first "any" option (for filters).
  final String? anyLabel;
  final String? errorText;
  final FormFieldValidator<String>? validator;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final states = ref.watch(locationRepositoryProvider).states;
    return _Labelled(
      label: label,
      overline: overlineLabel,
      child: DropdownButtonFormField<String>(
        key: ValueKey('state-$value'),
        initialValue: value,
        isExpanded: true,
        menuMaxHeight: 420,
        hint: Text(anyLabel ?? 'Select state'),
        validator: validator,
        decoration: InputDecoration(errorText: errorText),
        items: [
          if (anyLabel != null)
            DropdownMenuItem<String>(child: Text(anyLabel!)),
          for (final s in states)
            DropdownMenuItem(value: s.name, child: Text(s.displayName)),
        ],
        onChanged: onChanged,
      ),
    );
  }
}

/// Local government areas of [state].
class LgaDropdown extends ConsumerWidget {
  const LgaDropdown({
    super.key,
    required this.state,
    required this.value,
    required this.onChanged,
    this.errorText,
  });

  final String? state;
  final String? value;
  final ValueChanged<String?> onChanged;
  final String? errorText;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lgas = ref.watch(locationRepositoryProvider).lgasOf(state);
    final current = lgas.contains(value) ? value : null;
    return _Labelled(
      label: 'Local government area',
      child: DropdownButtonFormField<String>(
        key: ValueKey('lga-$state-$current'),
        initialValue: current,
        isExpanded: true,
        menuMaxHeight: 420,
        hint: Text(state == null ? 'Select a state first' : 'Select LGA'),
        decoration: InputDecoration(errorText: errorText),
        items: [
          for (final l in lgas) DropdownMenuItem(value: l, child: Text(l)),
        ],
        onChanged: state == null ? null : onChanged,
      ),
    );
  }
}

/// City or area with suggestions for the chosen state (or nationwide).
/// Free text is accepted, since neighbourhood names vary widely.
class CityField extends ConsumerStatefulWidget {
  const CityField({
    super.key,
    required this.state,
    required this.value,
    required this.onChanged,
    this.label = 'City or area',
    this.overlineLabel = false,
    this.hint = 'e.g. Lekki, Wuse 2, Old GRA',
    this.errorText,
    this.onPickedWithState,
  });

  final String? state;
  final String? value;
  final ValueChanged<String?> onChanged;

  /// Show [label] as an uppercase caption (see [FieldCaption]).
  final bool overlineLabel;
  final String label;
  final String hint;
  final String? errorText;

  /// Called instead of [onChanged] when a nationwide suggestion is picked
  /// while no state is set, so the caller can fill in both.
  final void Function(String city, String state)? onPickedWithState;

  @override
  ConsumerState<CityField> createState() => _CityFieldState();
}

class _CityFieldState extends ConsumerState<CityField> {
  late var _controller = TextEditingController(text: widget.value ?? '');
  final _focus = FocusNode();

  @override
  void didUpdateWidget(CityField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state != widget.state) {
      // The autocomplete is rebuilt for the new state (see its key). It
      // works out its options on the controller's first change, which a
      // fresh controller gets as soon as the field is tapped, so the new
      // state's cities show without typing.
      final old = _controller;
      _controller = TextEditingController(text: widget.value ?? '');
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
      return;
    }
    final v = widget.value ?? '';
    if (v != _controller.text && !_focus.hasFocus) _controller.text = v;
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _emit(String text) {
    final t = text.trim();
    widget.onChanged(t.isEmpty ? null : t);
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(locationRepositoryProvider);
    return _Labelled(
      label: widget.label,
      overline: widget.overlineLabel,
      child: RawAutocomplete<({String city, String state})>(
        // Options are only rebuilt when the text changes, so a new state
        // needs a fresh autocomplete to list its own cities.
        key: ValueKey(widget.state),
        textEditingController: _controller,
        focusNode: _focus,
        displayStringForOption: (o) => o.city,
        optionsBuilder: (value) {
          final q = value.text.trim().toLowerCase();
          if (widget.state != null) {
            return [
              for (final c in repo.citiesOf(widget.state))
                if (q.isEmpty || c.toLowerCase().contains(q))
                  (city: c, state: widget.state!),
            ];
          }
          return repo.searchCities(q);
        },
        onSelected: (o) {
          final both = widget.onPickedWithState;
          if (widget.state == null && both != null) {
            both(o.city, o.state);
          } else {
            widget.onChanged(o.city);
          }
        },
        fieldViewBuilder: (context, controller, focusNode, onSubmit) =>
            TextFormField(
              controller: controller,
              focusNode: focusNode,
              textCapitalization: TextCapitalization.words,
              onChanged: _emit,
              onFieldSubmitted: (_) => onSubmit(),
              decoration: InputDecoration(
                hintText: widget.hint,
                errorText: widget.errorText,
                prefixIcon: const Icon(Icons.location_city_outlined, size: 20),
              ),
            ),
        optionsViewBuilder: (context, onSelected, options) {
          final list = options.toList();
          return Align(
            alignment: Alignment.topLeft,
            child: Material(
              elevation: 6,
              borderRadius: BorderRadius.circular(12),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: 280,
                  maxWidth: context.isMobile
                      ? MediaQuery.sizeOf(context).width - 48
                      : 360,
                ),
                child: ListView.builder(
                  padding: EdgeInsets.zero,
                  shrinkWrap: true,
                  itemCount: list.length,
                  itemBuilder: (_, i) => ListTile(
                    dense: true,
                    leading: const Icon(Icons.place_outlined, size: 18),
                    title: Text(list[i].city),
                    subtitle: widget.state == null ? Text(list[i].state) : null,
                    onTap: () => onSelected(list[i]),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// State → city (→ LGA) picker built on [LocationRepository], so no widget
/// embeds its own location lists.
///
/// On phones it also offers "Use my current location", which fills the
/// fields from the device's location (see [onLocated]).
class LocationSelector extends StatelessWidget {
  const LocationSelector({
    super.key,
    required this.value,
    required this.onChanged,
    this.showLga = false,
    this.anyStateLabel,
    this.errors = const {},
    this.stacked = true,
    this.showUseMyLocation = true,
    this.onLocated,
  });

  final LocationSelection value;
  final ValueChanged<LocationSelection> onChanged;
  final bool showLga;

  /// Adds an "any state" option (filters).
  final String? anyStateLabel;

  /// Field errors keyed by `state`, `city`, `lga`.
  final Map<String, String> errors;

  /// Stack fields vertically; otherwise lay out two per row when wide.
  final bool stacked;

  /// Offer "Use my current location" (where the device can be located).
  final bool showUseMyLocation;

  /// Applies a device location. By default it fills the state, LGA and
  /// city, keeping an unlisted area as typed text.
  final ValueChanged<DetectedLocation>? onLocated;

  @override
  Widget build(BuildContext context) {
    final locate = showUseMyLocation
        ? UseMyLocationButton(
            onLocated:
                onLocated ??
                (d) => onChanged((state: d.state, city: d.city, lga: d.lga)),
          )
        : null;
    final state = StateDropdown(
      value: value.state,
      anyLabel: anyStateLabel,
      errorText: errors['state'],
      onChanged: (s) => onChanged((state: s, city: null, lga: null)),
    );
    final city = CityField(
      state: value.state,
      value: value.city,
      errorText: errors['city'],
      onChanged: (c) =>
          onChanged((state: value.state, city: c, lga: value.lga)),
      onPickedWithState: (c, s) => onChanged((state: s, city: c, lga: null)),
    );
    final lga = LgaDropdown(
      state: value.state,
      value: value.lga,
      errorText: errors['lga'],
      onChanged: (l) =>
          onChanged((state: value.state, city: value.city, lga: l)),
    );

    if (stacked || context.isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ?locate,
          state,
          const SizedBox(height: AppSpacing.lg),
          if (showLga) ...[lga, const SizedBox(height: AppSpacing.lg)],
          city,
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ?locate,
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: state),
            const SizedBox(width: AppSpacing.lg),
            Expanded(child: showLga ? lga : city),
          ],
        ),
        if (showLga) ...[const SizedBox(height: AppSpacing.lg), city],
      ],
    );
  }
}
