import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:landora/app/landora_app.dart';
import 'package:landora/app/router/app_router.dart';
import 'package:landora/features/locations/data/device_location_service.dart';
import 'package:landora/features/locations/domain/detected_location.dart';
import 'package:landora/features/locations/presentation/widgets/location_selector.dart';
import 'package:landora/features/properties/presentation/widgets/property_card.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_device_location.dart';
import '../../helpers/test_app.dart';

const _lekki = DetectedLocation(
  state: 'Lagos',
  lga: 'Eti-Osa',
  city: 'Lekki',
  cityIsKnown: true,
);

Uri _currentUri(WidgetTester tester) {
  final container = ProviderScope.containerOf(
    tester.element(find.byType(LandoraApp)),
  );
  return container
      .read(appRouterProvider)
      .routerDelegate
      .currentConfiguration
      .uri;
}

/// A [LocationSelector] holding its own value, outside the app shell.
class _SelectorHost extends StatefulWidget {
  const _SelectorHost({this.initial = (state: null, city: null, lga: null)});

  final LocationSelection initial;

  @override
  State<_SelectorHost> createState() => _SelectorHostState();
}

class _SelectorHostState extends State<_SelectorHost> {
  late LocationSelection value = widget.initial;

  void select(LocationSelection v) => setState(() => value = v);

  @override
  Widget build(BuildContext context) => LocationSelector(
    value: value,
    showLga: true,
    onChanged: (v) => setState(() => value = v),
  );
}

Future<_SelectorHostState> _pumpSelector(
  WidgetTester tester, {
  required DeviceLocationService location,
  LocationSelection initial = (state: null, city: null, lga: null),
}) async {
  setScreenSize(tester, phone);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [deviceLocationServiceProvider.overrideWithValue(location)],
      child: MaterialApp(
        home: Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [_SelectorHost(initial: initial)],
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return tester.state<_SelectorHostState>(find.byType(_SelectorHost));
}

void main() {
  group('Near me in Explore', () {
    testWidgets('is hidden where the device can\'t be located', (tester) async {
      await openAt(tester, '/properties');
      expect(find.byKey(const Key('near-me-chip')), findsNothing);
      expect(find.text('All'), findsOneWidget, reason: 'category chips stay');
    });

    testWidgets('filters Explore to the user\'s LGA', (tester) async {
      final location = FakeDeviceLocationService(result: _lekki);
      await openAt(tester, '/properties', deviceLocation: location);

      await tester.tap(find.byKey(const Key('near-me-chip')));
      await settle(tester);

      expect(location.calls, 1);
      final uri = _currentUri(tester);
      expect(uri.queryParameters['state'], 'Lagos');
      expect(uri.queryParameters['lga'], 'Eti-Osa');
      expect(uri.queryParameters.containsKey('city'), isFalse);

      final rows = tester.widgetList<PropertyListTile>(
        find.byType(PropertyListTile),
      );
      expect(rows, isNotEmpty);
      expect(rows.every((r) => r.property.lga == 'Eti-Osa'), isTrue);
      expect(find.text('Eti-Osa LGA'), findsOneWidget, reason: 'filter chip');
      expect(find.text('Properties in Eti-Osa'), findsWidgets);
    });

    testWidgets('a blocked permission explains itself and opens Settings', (
      tester,
    ) async {
      final location = FakeDeviceLocationService(
        issue: LocationIssue.permissionDeniedForever,
      );
      await openAt(tester, '/properties', deviceLocation: location);

      await tester.tap(find.byKey(const Key('near-me-chip')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(
        find.text(LocationIssue.permissionDeniedForever.message),
        findsOneWidget,
      );
      expect(_currentUri(tester).queryParameters, isEmpty);

      await tester.tap(find.text('Settings'));
      await tester.pump();
      expect(location.openedSettings, [LocationIssue.permissionDeniedForever]);
    });

    testWidgets('a failure without a settings fix offers no Settings button', (
      tester,
    ) async {
      final location = FakeDeviceLocationService(
        issue: LocationIssue.notInNigeria,
      );
      await openAt(tester, '/properties', deviceLocation: location);

      await tester.tap(find.byKey(const Key('near-me-chip')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text(LocationIssue.notInNigeria.message), findsOneWidget);
      expect(find.text('Settings'), findsNothing);
    });
  });

  group('LocationSelector', () {
    testWidgets('"Use my current location" fills state, LGA and city', (
      tester,
    ) async {
      final host = await _pumpSelector(
        tester,
        location: FakeDeviceLocationService(result: _lekki),
      );

      await tester.tap(find.byKey(const Key('use-my-location')));
      await tester.pump();
      await tester.pump();

      expect(host.value, (state: 'Lagos', city: 'Lekki', lga: 'Eti-Osa'));
      expect(find.text('Eti-Osa'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'Lekki'), findsOneWidget);
    });

    testWidgets('an unlisted area is still filled in as text', (tester) async {
      final host = await _pumpSelector(
        tester,
        location: FakeDeviceLocationService(
          result: const DetectedLocation(
            state: 'Lagos',
            lga: 'Alimosho',
            city: 'Some New Estate',
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('use-my-location')));
      await tester.pump();
      await tester.pump();

      expect(host.value.city, 'Some New Estate');
      expect(host.value.lga, 'Alimosho');
    });

    testWidgets('is hidden where the device can\'t be located', (tester) async {
      await _pumpSelector(
        tester,
        location: FakeDeviceLocationService.unsupported(),
      );
      expect(find.byKey(const Key('use-my-location')), findsNothing);
      expect(find.text('Use my current location'), findsNothing);
    });

    testWidgets('a chosen state lists all its LGAs and its cities', (
      tester,
    ) async {
      await _pumpSelector(
        tester,
        location: FakeDeviceLocationService.unsupported(),
        initial: (state: 'Lagos', city: null, lga: null),
      );

      // Every LGA of the state is offered.
      final lgaDropdown = tester.widget<DropdownButton<String>>(
        find.byWidgetPredicate(
          (w) =>
              w is DropdownButton<String> &&
              (w.hint as Text?)?.data == 'Select LGA',
        ),
      );
      expect(lgaDropdown.items, hasLength(20));
      expect(
        lgaDropdown.items!.map((i) => i.value),
        containsAll(['Agege', 'Eti-Osa', 'Ikeja', 'Surulere']),
      );
      await tester.tap(find.text('Select LGA'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Agege').last);
      await tester.pumpAndSettle();

      // Focusing the city field lists the state's cities without typing.
      await tester.tap(find.byType(TextFormField));
      await tester.pumpAndSettle();
      expect(find.text('Ikeja'), findsWidgets);
      expect(find.text('Abule Egba'), findsOneWidget);
    });

    testWidgets('changing the state refreshes the city list', (tester) async {
      final host = await _pumpSelector(
        tester,
        location: FakeDeviceLocationService.unsupported(),
        initial: (state: 'Lagos', city: null, lga: null),
      );
      await tester.tap(find.byType(TextFormField));
      await tester.pumpAndSettle();
      expect(find.text('Abule Egba'), findsOneWidget);

      // Leave the field, then pick another state.
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      host.select((state: 'Oyo', city: null, lga: null));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(TextFormField));
      await tester.pumpAndSettle();
      expect(find.text('Abule Egba'), findsNothing);
      expect(find.text('Ibadan'), findsOneWidget);
    });
  });
}
