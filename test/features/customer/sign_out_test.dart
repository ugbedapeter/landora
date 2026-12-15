import 'package:flutter_test/flutter_test.dart';
import 'package:landora/features/authentication/providers/auth_providers.dart';
import 'package:landora/features/home/presentation/widgets/hero_section.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:landora/app/landora_app.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/test_app.dart';

void main() {
  Future<void> tapSignOut(WidgetTester tester) async {
    final tile = find.text('Sign out');
    await tester.scrollUntilVisible(tile, 200);
    await tester.tap(tile);
    await settle(tester);
  }

  bool signedIn(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(LandoraApp)))
          .read(currentUserProvider) !=
      null;

  testWidgets('cancelling keeps the user signed in', (tester) async {
    await openAt(tester, '/account', signedInAs: customerEmail);
    await tapSignOut(tester);
    expect(find.text('Sign out of Landora?'), findsOneWidget);

    await tester.tap(find.byKey(const Key('cancel-sign-out')));
    await settle(tester);
    expect(find.text('Sign out of Landora?'), findsNothing);
    expect(signedIn(tester), isTrue);
  });

  testWidgets('confirming signs out and returns home', (tester) async {
    await openAt(tester, '/account', signedInAs: customerEmail);
    await tapSignOut(tester);
    await tester.tap(find.byKey(const Key('confirm-sign-out')));
    await settle(tester);
    expect(signedIn(tester), isFalse);
    expect(find.byType(HeroSection), findsOneWidget);
  });
}
