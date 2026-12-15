import 'package:flutter_test/flutter_test.dart';
import 'package:landora/core/widgets/compact_scale.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('scale: phones shrink, tablets do not, virtual width stays phone', () {
    expect(CompactScale.scaleForWidth(390), CompactScale.phoneScale);
    expect(CompactScale.scaleForWidth(800), 1);
    for (final w in [320.0, 412.0, 520.0, 560.0, 599.0]) {
      expect(w / CompactScale.scaleForWidth(w), lessThan(600));
    }
  });

  testWidgets('lays out on a larger canvas and taps still land', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    Size? seen;
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => CompactScale(child: child!),
        home: Builder(
          builder: (context) {
            seen = MediaQuery.sizeOf(context);
            return Align(
              alignment: Alignment.bottomRight,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => taps++,
                child: const SizedBox.square(dimension: 40),
              ),
            );
          },
        ),
      ),
    );

    expect(seen!.width, closeTo(390 / CompactScale.phoneScale, 0.01));
    // The box sits in the real bottom-right corner, drawn smaller.
    final rect = tester.getRect(find.byType(SizedBox).last);
    expect(rect.right, closeTo(390, 0.01));
    expect(rect.width, closeTo(40 * CompactScale.phoneScale, 0.01));
    await tester.tapAt(const Offset(388, 842));
    expect(taps, 1);
  });
}
