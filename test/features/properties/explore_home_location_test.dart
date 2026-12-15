import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:landora/app/landora_app.dart';
import 'package:landora/app/router/app_router.dart';
import 'package:landora/features/properties/domain/entities/property_search_query.dart';
import 'package:landora/features/properties/domain/explore_home_location.dart';
import 'package:landora/shared/models/app_user.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/test_app.dart';

void main() {
  const lagosUser = AppUser(
    id: 'u1',
    email: 'u@x.ng',
    fullName: 'U',
    state: 'Lagos',
    city: 'Lekki',
  );

  group('ExploreHomeLocation', () {
    test('a bare Explore visit opens on the user’s location', () {
      final target = ExploreHomeLocation.redirect(
        uri: Uri.parse('/properties'),
        user: lagosUser,
        alreadyApplied: false,
      );
      expect(target?.queryParameters, {'state': 'Lagos', 'city': 'Lekki'});
    });

    test('searches with filters, repeat visits and guests are left alone', () {
      expect(
        ExploreHomeLocation.redirect(
          uri: Uri.parse('/properties?q=duplex'),
          user: lagosUser,
          alreadyApplied: false,
        ),
        isNull,
      );
      expect(
        ExploreHomeLocation.redirect(
          uri: Uri.parse('/properties'),
          user: lagosUser,
          alreadyApplied: true,
        ),
        isNull,
      );
      expect(
        ExploreHomeLocation.redirect(
          uri: Uri.parse('/properties'),
          user: null,
          alreadyApplied: false,
        ),
        isNull,
      );
      expect(
        ExploreHomeLocation.redirect(
          uri: Uri.parse('/properties'),
          user: const AppUser(id: 'u2', email: 'e', fullName: 'N'),
          alreadyApplied: false,
        ),
        isNull,
      );
    });

    test('recognises the home location regardless of case', () {
      expect(
        ExploreHomeLocation.isHome(
          const PropertySearchQuery(state: 'lagos', city: 'LEKKI'),
          lagosUser,
        ),
        isTrue,
      );
      expect(
        ExploreHomeLocation.isHome(
          const PropertySearchQuery(state: 'Lagos'),
          lagosUser,
        ),
        isFalse,
      );
    });
  });

  testWidgets('Explore opens on the signed-in user’s state, once', (
    tester,
  ) async {
    // The demo customer signed up in Lagos.
    await openAt(tester, '/properties', signedInAs: customerEmail);
    final router = ProviderScope.containerOf(
      tester.element(find.byType(LandoraApp)),
    ).read(appRouterProvider);
    String location() =>
        router.routerDelegate.currentConfiguration.uri.toString();

    expect(location(), '/properties?state=Lagos');
    expect(find.byKey(const Key('near-you-banner')), findsOneWidget);

    await tester.tap(find.byKey(const Key('near-you-show-all')));
    await settle(tester);
    expect(location(), '/properties');
    expect(find.byKey(const Key('near-you-banner')), findsNothing);

    // Coming back doesn't force the location again.
    router.go('/');
    await settle(tester);
    router.go('/properties');
    await settle(tester);
    expect(location(), '/properties');
    expect(tester.takeException(), isNull);
  });
}
