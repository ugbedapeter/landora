import 'package:flutter_test/flutter_test.dart';
import 'package:landora/features/platform/presentation/widgets/ad_slot.dart';
import 'package:landora/shared/enums/ad_placement.dart';
import 'package:landora/shared/models/advertisement.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final now = DateTime.now();
  Advertisement ad(String id) => Advertisement(
    id: id,
    title: 'Ad $id',
    placement: AdPlacement.homeBanner,
    startsAt: now,
    endsAt: now.add(const Duration(days: 1)),
    isActive: true,
  );

  Future<void> pump(WidgetTester tester, List<Advertisement> ads) =>
      tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: AdCarousel(ads: ads)),
        ),
      );

  testWidgets('rotates every 5 seconds with a dot per ad', (tester) async {
    await pump(tester, [ad('a'), ad('b')]);
    expect(find.text('Ad a'), findsOneWidget);
    expect(find.byKey(const Key('ad-dot-0')), findsOneWidget);
    expect(find.byKey(const Key('ad-dot-1')), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    expect(find.text('Ad b'), findsNothing);

    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Ad b'), findsOneWidget);
    expect(find.text('Ad a'), findsNothing);

    // Wraps back to the first.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Ad a'), findsOneWidget);
  });

  testWidgets('tapping a dot jumps to that ad and restarts the clock', (
    tester,
  ) async {
    await pump(tester, [ad('a'), ad('b'), ad('c')]);
    await tester.pump(const Duration(seconds: 3));
    await tester.tap(find.byKey(const Key('ad-dot-2')));
    await tester.pumpAndSettle();
    expect(find.text('Ad c'), findsOneWidget);

    // A full interval after the tap, not 2 seconds.
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Ad a'), findsNothing);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Ad a'), findsOneWidget);
  });

  testWidgets('swiping changes the ad', (tester) async {
    await pump(tester, [ad('a'), ad('b')]);
    await tester.fling(find.text('Ad a'), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Ad b'), findsOneWidget);
  });
}
