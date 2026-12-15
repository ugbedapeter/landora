import 'package:flutter_test/flutter_test.dart';
import 'package:landora/core/widgets/floating_nav_bar.dart';
import 'package:landora/features/properties/presentation/screens/property_listing_screen.dart';
import 'package:landora/core/constants/app_constants.dart';
import 'package:landora/features/home/presentation/screens/home_screen.dart';
import 'package:landora/features/home/presentation/widgets/search_panel.dart';
import 'package:landora/features/properties/presentation/widgets/property_card.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/test_app.dart';

final homeScrollable = find
    .descendant(
      of: find.byKey(HomeScreen.scrollKey),
      matching: find.byType(Scrollable),
    )
    .first;

void main() {
  Future<void> openHomeAsGuest(WidgetTester tester, Size size) async {
    await pumpLandoraApp(tester, size: size);
    await passSplash(tester);
    await tester.tap(find.text('Continue as guest'));
    await settle(tester, const Duration(seconds: 1));
  }

  for (final (name, size) in [
    ('phone', phone),
    ('tablet', tablet),
    ('desktop', desktop),
  ]) {
    testWidgets('homepage renders every section without overflow on $name', (
      tester,
    ) async {
      await openHomeAsGuest(tester, size);

      expect(find.text(AppConstants.tagline), findsOneWidget);
      expect(find.byType(SearchPanel), findsOneWidget);
      expect(find.byType(TransactionTypeSelector), findsOneWidget);

      // Scroll through the page so every lazily-built section lays out.
      for (final title in [
        'Featured properties',
        'Explore by category',
        'Popular locations',
        'Recently listed',
        'Verified agents',
        'Verify as an agent',
      ]) {
        await tester.scrollUntilVisible(
          find.text(title),
          400,
          scrollable: homeScrollable,
        );
        await settle(tester, const Duration(milliseconds: 300));
        expect(find.text(title), findsWidgets, reason: title);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('phone uses bottom navigation, desktop uses header', (
    tester,
  ) async {
    await openHomeAsGuest(tester, phone);
    expect(find.byType(FloatingNavBar), findsOneWidget);
  });

  testWidgets('desktop header shows sign-in actions for guests', (
    tester,
  ) async {
    await openHomeAsGuest(tester, desktop);
    expect(find.byType(FloatingNavBar), findsNothing);
    expect(find.text('List your property'), findsOneWidget);
  });

  testWidgets('tablet uses a navigation rail', (tester) async {
    await openHomeAsGuest(tester, tablet);
    expect(find.byType(NavigationRail), findsOneWidget);
  });

  testWidgets('hero search navigates to Explore with filters applied', (
    tester,
  ) async {
    await openHomeAsGuest(tester, desktop);
    await tester.tap(find.text('Rent').first);
    await tester.pump();
    final search = find.widgetWithText(FilledButton, 'Search');
    await tester.ensureVisible(search);
    await tester.pump();
    await tester.tap(search);
    await settle(tester);

    expect(find.byType(PropertyListingScreen), findsOneWidget);
    expect(find.text('Properties for rent'), findsWidgets);
    expect(find.byType(PropertyCard), findsWidgets);
    // Every result card is a rental.
    for (final card in tester.widgetList<PropertyCard>(
      find.byType(PropertyCard),
    )) {
      expect(card.property.transactionType.name, 'rent');
    }
  });

  testWidgets('guests opening Saved are sent to sign in', (tester) async {
    await openHomeAsGuest(tester, phone);
    await tester.tap(find.text('Saved'));
    await settle(tester);
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('tapping a property opens its details', (tester) async {
    await openHomeAsGuest(tester, desktop);
    await tester.scrollUntilVisible(
      find.text('Featured properties'),
      400,
      scrollable: homeScrollable,
    );
    await settle(tester, const Duration(milliseconds: 300));
    final card = find.byType(PropertyCard).first;
    await tester.ensureVisible(card);
    await tester.pump();
    await tester.tap(card);
    await settle(tester);
    expect(find.text('About this property'), findsOneWidget);
    expect(find.text('Chat with agent'), findsWidgets);
    expect(find.text('Schedule inspection'), findsWidgets);
  });
}
