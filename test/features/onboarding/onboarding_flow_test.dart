import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/test_app.dart';

void main() {
  testWidgets('first launch: splash → onboarding → welcome', (tester) async {
    await pumpLandoraApp(tester, onboardingSeen: false);
    await passSplash(tester);

    expect(find.text('Homes across Nigeria, in one place'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await settle(tester);
    await tester.tap(find.text('Next'));
    await settle(tester);
    await tester.tap(find.text('Get started'));
    await settle(tester);

    expect(find.text('Continue as guest'), findsOneWidget);
  });

  testWidgets('skip jumps straight to welcome (desktop split layout)', (
    tester,
  ) async {
    await pumpLandoraApp(tester, onboardingSeen: false, size: desktop);
    await passSplash(tester);
    await tester.tap(find.text('Skip'));
    await settle(tester);
    expect(find.text('Welcome to Landora'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dark theme renders the welcome screen', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await pumpLandoraApp(tester);
    await passSplash(tester);
    final context = tester.element(find.text('Continue as guest'));
    expect(Theme.of(context).brightness, Brightness.dark);
  });
}
