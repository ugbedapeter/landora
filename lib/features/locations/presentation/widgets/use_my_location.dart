import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../data/device_location_service.dart';
import '../../domain/detected_location.dart';

/// Finds the device's location, explaining any problem in a snack bar
/// (with a Settings action when the fix is there). Null when it failed.
///
/// Permission is asked for here, when the user taps, never on start-up.
Future<DetectedLocation?> locateDevice(
  BuildContext context,
  WidgetRef ref,
) async {
  final service = ref.read(deviceLocationServiceProvider);
  try {
    return await service.locate();
  } on LocationLookupException catch (e) {
    if (!context.mounted) return null;
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(e.issue.message),
          action: e.issue.hasSettingsFix
              ? SnackBarAction(
                  label: 'Settings',
                  onPressed: () => service.openSettings(e.issue),
                )
              : null,
        ),
      );
    return null;
  }
}

/// Shared busy state for the location controls below.
mixin _Locating<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  bool busy = false;

  Future<void> locate(ValueChanged<DetectedLocation> onLocated) async {
    if (busy) return;
    setState(() => busy = true);
    final found = await locateDevice(context, ref);
    if (!mounted) return;
    setState(() => busy = false);
    if (found != null) onLocated(found);
  }

  bool get supported => ref.watch(deviceLocationServiceProvider).isSupported;
}

class _Spinner extends StatelessWidget {
  const _Spinner();

  @override
  Widget build(BuildContext context) => const SizedBox.square(
    dimension: 16,
    child: CircularProgressIndicator(strokeWidth: 2),
  );
}

/// "Use my current location" text button for location forms. Takes no
/// space where the device can't be located (web and desktop builds).
class UseMyLocationButton extends ConsumerStatefulWidget {
  const UseMyLocationButton({super.key, required this.onLocated});

  final ValueChanged<DetectedLocation> onLocated;

  @override
  ConsumerState<UseMyLocationButton> createState() =>
      _UseMyLocationButtonState();
}

class _UseMyLocationButtonState extends ConsumerState<UseMyLocationButton>
    with _Locating {
  @override
  Widget build(BuildContext context) {
    if (!supported) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          key: const Key('use-my-location'),
          onPressed: busy ? null : () => locate(widget.onLocated),
          icon: busy
              ? const _Spinner()
              : const Icon(Icons.my_location_rounded, size: 18),
          label: Text(
            busy ? 'Finding your location…' : 'Use my current location',
          ),
        ),
      ),
    );
  }
}

/// "Near me" chip for Explore. Takes no space where the device can't be
/// located.
class NearMeChip extends ConsumerStatefulWidget {
  const NearMeChip({
    super.key,
    required this.onLocated,
    this.padding = EdgeInsets.zero,
  });

  final ValueChanged<DetectedLocation> onLocated;

  /// Space around the chip, only when it is shown.
  final EdgeInsetsGeometry padding;

  @override
  ConsumerState<NearMeChip> createState() => _NearMeChipState();
}

class _NearMeChipState extends ConsumerState<NearMeChip> with _Locating {
  @override
  Widget build(BuildContext context) {
    if (!supported) return const SizedBox.shrink();
    final chip = ActionChip(
      key: const Key('near-me-chip'),
      avatar: busy
          ? const _Spinner()
          : Icon(
              Icons.near_me_rounded,
              size: 16,
              color: context.colors.primary,
            ),
      label: const Text('Near me'),
      tooltip: 'Show homes in your area',
      onPressed: busy ? null : () => locate(widget.onLocated),
    );
    return Padding(
      padding: widget.padding,
      child: Center(child: chip),
    );
  }
}
