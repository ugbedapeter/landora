import 'package:flutter_test/flutter_test.dart';
import 'package:landora/features/authentication/presentation/widgets/account_type_selector.dart';
import 'package:landora/features/home/presentation/widgets/hero_section.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/test_app.dart';

void main() {
  Future<void> openWelcome(WidgetTester tester, {Size size = phone}) async {
    await pumpLandoraApp(tester, size: size);
    await passSplash(tester);
    expect(find.text('Create account'), findsOneWidget);
  }

  testWidgets('welcome offers create account, sign in and guest', (
    tester,
  ) async {
    await openWelcome(tester);
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Continue as guest'), findsOneWidget);
  });

  testWidgets('login validates empty fields', (tester) async {
    await openWelcome(tester);
    await tester.tap(find.text('Sign in'));
    await settle(tester);

    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pump();
    expect(find.text('Email is required'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);
  });

  testWidgets('login shows an error for wrong credentials', (tester) async {
    await openWelcome(tester);
    await tester.tap(find.text('Sign in'));
    await settle(tester);

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'customer@landora.ng',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'wrong-password');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await settle(tester);
    expect(find.text('Incorrect email or password.'), findsOneWidget);
  });

  testWidgets('successful login lands on home', (tester) async {
    await openWelcome(tester, size: desktop);
    await tester.tap(find.text('Sign in'));
    await settle(tester);

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'customer@landora.ng',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'Password123');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await settle(tester, const Duration(seconds: 2));

    expect(find.byType(HeroSection), findsOneWidget);
  });

  testWidgets('registration offers only Customer and Agent', (tester) async {
    await openWelcome(tester);
    await tester.tap(find.text('Create account'));
    await settle(tester);

    expect(find.byType(AccountTypeSelector), findsOneWidget);
    expect(find.text('Customer'), findsOneWidget);
    expect(find.text('Agent'), findsOneWidget);
    expect(find.text('Administrator'), findsNothing);

    await tester.tap(find.text('Agent'));
    await tester.pump();
    expect(find.text('Create agent account'), findsOneWidget);
  });

  testWidgets('register → verify email → home', (tester) async {
    await openWelcome(tester, size: desktop);
    await tester.tap(find.text('Create account'));
    await settle(tester);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Ngozi Eze');
    await tester.enterText(fields.at(1), 'ngozi@example.com');
    await tester.enterText(fields.at(2), '08031234567');
    // fields.at(3) is the optional city.
    await tester.enterText(fields.at(4), 'Password123');
    await tester.enterText(fields.at(5), 'Password123');

    // Terms and a state are required.
    final submit = find.widgetWithText(FilledButton, 'Create account');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pump();
    expect(find.text('Please accept the terms to continue'), findsOneWidget);
    expect(
      find.text('Choose the state you live in or are searching'),
      findsOneWidget,
    );

    final stateField = find.byType(DropdownButtonFormField<String>);
    await tester.ensureVisible(stateField);
    await tester.tap(stateField);
    await settle(tester);
    await tester.tap(find.text('Abia').last);
    await settle(tester);

    await tester.tap(find.byType(Checkbox));
    await tester.tap(submit);
    await settle(tester, const Duration(seconds: 2));

    expect(find.text('Verify your email'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), '123456');
    await tester.tap(find.widgetWithText(FilledButton, 'Verify email'));
    await settle(tester, const Duration(seconds: 2));

    expect(find.byType(HeroSection), findsOneWidget);
  });
}
