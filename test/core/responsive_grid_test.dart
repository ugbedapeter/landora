import 'package:flutter_test/flutter_test.dart';
import 'package:landora/core/widgets/responsive_layout.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('a grid with few items starts at the left edge', (tester) async {
    tester.view
      ..physicalSize = const Size(1400, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ContentContainer(
            child: ResponsiveGrid(
              children: [SizedBox(key: Key('only-tile'), height: 100)],
            ),
          ),
        ),
      ),
    );

    final grid = tester.getTopLeft(find.byType(ResponsiveGrid));
    final tile = tester.getTopLeft(find.byKey(const Key('only-tile')));
    expect(tile.dx, grid.dx);
  });
}
