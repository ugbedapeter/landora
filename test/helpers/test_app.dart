import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:landora/app/landora_app.dart';
import 'package:landora/app/router/app_router.dart';
import 'package:landora/core/services/local_storage_service.dart';
import 'package:landora/features/authentication/data/repositories/mock_auth_repository.dart';
import 'package:landora/features/authentication/providers/auth_providers.dart';
import 'package:landora/features/locations/data/device_location_service.dart';
import 'package:landora/shared/data/backend_providers.dart';
import 'package:landora/shared/data/demo/demo_store.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_device_location.dart';

const phone = Size(390, 844);
const tablet = Size(820, 1180);
const desktop = Size(1440, 900);

/// Sets the logical screen size for the current test.
void setScreenSize(WidgetTester tester, Size size) {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Overrides that make every backend instant and in-memory.
///
/// Pass [store] to inspect or prepare demo data from the test. The
/// device can't be located unless [location] says otherwise, so location
/// controls stay hidden and no platform plugin is called.
Future<List<Override>> testOverrides({
  Map<String, Object> prefs = const {},
  MockAuthRepository? auth,
  DemoStore? store,
  DeviceLocationService? location,
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final instance = await SharedPreferences.getInstance();
  return [
    sharedPreferencesProvider.overrideWithValue(instance),
    authRepositoryProvider.overrideWithValue(
      auth ?? MockAuthRepository(latency: Duration.zero),
    ),
    useDemoBackendProvider.overrideWithValue(true),
    demoStoreProvider.overrideWithValue(
      store ?? DemoStore(latency: Duration.zero),
    ),
    deviceLocationServiceProvider.overrideWithValue(
      location ?? FakeDeviceLocationService.unsupported(),
    ),
  ];
}

/// Pumps the full customer app (router, theme, shell).
Future<void> pumpLandoraApp(
  WidgetTester tester, {
  Size size = phone,
  bool onboardingSeen = true,
  MockAuthRepository? auth,
  DemoStore? store,
  DeviceLocationService? deviceLocation,
  List<Override> extra = const [],
}) async {
  setScreenSize(tester, size);
  final overrides = await testOverrides(
    prefs: {'onboarding_seen': onboardingSeen},
    auth: auth,
    store: store,
    location: deviceLocation,
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [...overrides, ...extra],
      child: const LandoraApp(),
    ),
  );
}

/// Advances past the splash screen's minimum display time.
Future<void> passSplash(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 1500));
  await tester.pump(const Duration(milliseconds: 600));
}

/// Pumps frames for [duration] without waiting for infinite animations.
Future<void> settle(
  WidgetTester tester, [
  Duration duration = const Duration(milliseconds: 800),
]) async {
  const step = Duration(milliseconds: 100);
  for (var t = Duration.zero; t < duration; t += step) {
    await tester.pump(step);
  }
}

/// Demo account emails (see [MockAuthRepository]).
const customerEmail = 'customer@landora.ng';
const agentEmail = 'agent@landora.ng';
const adminEmail = 'admin@landora.ng';

/// Pumps the separate admin console, optionally signed in, at [location].
Future<void> openAdminAt(
  WidgetTester tester,
  String location, {
  Size size = desktop,
  String? signedInAs = adminEmail,
  DemoStore? store,
  List<Override> extra = const [],
}) async {
  setScreenSize(tester, size);
  final auth = MockAuthRepository(latency: Duration.zero);
  if (signedInAs != null) {
    await tester.runAsync(
      () => auth.signIn(
        email: signedInAs,
        password: MockAuthRepository.demoPassword,
      ),
    );
  }
  final overrides = await testOverrides(auth: auth, store: store);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [...overrides, ...extra],
      child: const LandoraAdminApp(),
    ),
  );
  await settle(tester);
  final container = ProviderScope.containerOf(
    tester.element(find.byType(LandoraAdminApp)),
  );
  container.read(adminRouterProvider).go(location);
  await settle(tester);
}

/// Pumps the app, optionally signed in as [signedInAs], and navigates to
/// [location] through the real router (so guards apply).
Future<void> openAt(
  WidgetTester tester,
  String location, {
  Size size = phone,
  String? signedInAs,
  DemoStore? store,
  DeviceLocationService? deviceLocation,
  List<Override> extra = const [],
}) async {
  final auth = MockAuthRepository(latency: Duration.zero);
  if (signedInAs != null) {
    await tester.runAsync(
      () => auth.signIn(
        email: signedInAs,
        password: MockAuthRepository.demoPassword,
      ),
    );
  }
  await pumpLandoraApp(
    tester,
    size: size,
    auth: auth,
    store: store,
    deviceLocation: deviceLocation,
    extra: extra,
  );
  await passSplash(tester);
  final container = ProviderScope.containerOf(
    tester.element(find.byType(LandoraApp)),
  );
  container.read(appRouterProvider).go(location);
  await settle(tester);
}
