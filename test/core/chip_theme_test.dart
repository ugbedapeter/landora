import 'package:flutter_test/flutter_test.dart';
import 'package:landora/core/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final theme in {
    'light': AppTheme.light,
    'dark': AppTheme.dark,
  }.entries) {
    testWidgets('selected chips use readable text (${theme.key})', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme.value,
          home: Scaffold(
            body: Row(
              children: [
                FilterChip(
                  label: const Text('On'),
                  selected: true,
                  onSelected: (_) {},
                ),
                FilterChip(
                  label: const Text('Off'),
                  selected: false,
                  onSelected: (_) {},
                ),
              ],
            ),
          ),
        ),
      );
      Color? colorOf(String text) => tester
          .widget<DefaultTextStyle>(
            find
                .ancestor(
                  of: find.text(text),
                  matching: find.byType(DefaultTextStyle),
                )
                .first,
          )
          .style
          .color;
      final scheme = theme.value.colorScheme;
      expect(colorOf('On'), scheme.onPrimary);
      expect(colorOf('Off'), isNot(scheme.onPrimary));
    });
  }
}
