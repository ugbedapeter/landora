import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/theme_controller.dart';

/// System / light / dark choices, in display order.
const themeModeOptions = [
  (ThemeMode.system, 'System', Icons.brightness_auto_outlined),
  (ThemeMode.light, 'Light', Icons.light_mode_outlined),
  (ThemeMode.dark, 'Dark', Icons.dark_mode_outlined),
];

IconData themeModeIcon(ThemeMode mode) =>
    themeModeOptions.firstWhere((o) => o.$1 == mode).$3;

/// Full-width segmented control for picking the app's theme mode.
class ThemeSelector extends ConsumerWidget {
  const ThemeSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);
    return SegmentedButton<ThemeMode>(
      showSelectedIcon: false,
      segments: [
        for (final (value, label, icon) in themeModeOptions)
          ButtonSegment(value: value, icon: Icon(icon), label: Text(label)),
      ],
      selected: {mode},
      onSelectionChanged: (s) =>
          ref.read(themeModeProvider.notifier).setMode(s.first),
    );
  }
}

/// Compact icon button that opens a System / Light / Dark menu.
/// Fits in toolbars, navigation rails and sidebar footers.
class ThemeModeMenuButton extends ConsumerWidget {
  const ThemeModeMenuButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);
    return PopupMenuButton<ThemeMode>(
      key: const Key('theme-mode-menu'),
      tooltip: 'Theme',
      icon: Icon(themeModeIcon(mode)),
      initialValue: mode,
      onSelected: (m) => ref.read(themeModeProvider.notifier).setMode(m),
      itemBuilder: (_) => [
        for (final (value, label, icon) in themeModeOptions)
          CheckedPopupMenuItem(
            key: Key('theme-mode-${value.name}'),
            value: value,
            checked: value == mode,
            child: Row(
              children: [
                Icon(icon, size: 20),
                const SizedBox(width: 12),
                Text(label),
              ],
            ),
          ),
      ],
    );
  }
}
