import 'package:flutter_test/flutter_test.dart';
import 'package:landora/core/widgets/floating_nav_bar.dart';
import 'package:landora/features/agent/presentation/agent_shell.dart';
import 'package:landora/features/agent/presentation/screens/agent_dashboard_screen.dart';
import 'package:landora/features/home/presentation/screens/home_screen.dart';
import 'package:landora/features/listings/presentation/screens/agent_listings_screen.dart';
import 'package:landora/features/customer/presentation/screens/account_screen.dart';
import 'package:landora/features/listings/presentation/screens/listing_editor_screen.dart';
import 'package:landora/features/verification/presentation/screens/agent_verification_screen.dart';
import 'package:landora/shared/data/demo/demo_store.dart';
import 'package:landora/shared/enums/listing_status.dart';
import 'package:landora/shared/enums/verification_enums.dart';
import 'package:landora/shared/models/verification.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/test_app.dart';

void main() {
  group('access', () {
    testWidgets('guests are sent to sign in', (tester) async {
      await openAt(tester, '/agent');
      expect(find.byType(AgentDashboardScreen), findsNothing);
      expect(find.text('Welcome back'), findsOneWidget);
    });

    testWidgets('customers cannot open the agent area', (tester) async {
      await openAt(tester, '/agent/listings', signedInAs: customerEmail);
      expect(find.byType(AgentDashboardScreen), findsNothing);
      expect(find.byType(AccountScreen), findsOneWidget);
    });
  });

  group('dashboard', () {
    for (final (name, size) in [
      ('phone', phone),
      ('tablet', tablet),
      ('desktop', desktop),
    ]) {
      testWidgets('renders stats without overflow on $name', (tester) async {
        await openAt(tester, '/agent', size: size, signedInAs: agentEmail);
        expect(find.byType(AgentDashboardScreen), findsOneWidget);
        for (final label in [
          'Total listings',
          'Published',
          'Pending review',
          'Drafts',
          'Conversations',
          'Upcoming inspections',
        ]) {
          expect(find.text(label), findsWidgets, reason: label);
        }
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('listing editor', () {
    testWidgets('validates the current step before moving on', (tester) async {
      await openAt(
        tester,
        '/agent/listings/new',
        size: desktop,
        signedInAs: agentEmail,
      );
      expect(find.byType(ListingEditorScreen), findsOneWidget);

      await tester.tap(find.byKey(const Key('next-step')));
      await tester.pump();
      expect(find.text('Enter a title for the listing'), findsOneWidget);
      expect(find.text('Describe the property'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('listing-title')),
        '4 Bedroom Duplex in Lekki',
      );
      await tester.enterText(
        find.byKey(const Key('listing-description')),
        'Spacious duplex with a fitted kitchen, a family lounge and a boys’ quarter in a gated estate.',
      );
      await tester.ensureVisible(find.byKey(const Key('category-house')));
      await tester.tap(find.byKey(const Key('category-house')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('next-step')));
      await settle(tester);

      // Now on the transaction step.
      expect(find.byKey(const Key('transaction-sale')), findsOneWidget);
    });

    testWidgets('a draft can be saved once basics and transaction are set', (
      tester,
    ) async {
      final store = DemoStore(latency: Duration.zero);
      await openAt(
        tester,
        '/agent/listings/new',
        size: desktop,
        signedInAs: agentEmail,
        store: store,
      );
      final before = store.properties.length;

      await tester.enterText(
        find.byKey(const Key('listing-title')),
        'Plot of land in Epe',
      );
      await tester.enterText(
        find.byKey(const Key('listing-description')),
        'Dry, fenced 600 sqm plot with Certificate of Occupancy, close to the Lekki–Epe expressway.',
      );
      await tester.ensureVisible(find.byKey(const Key('category-land')));
      await tester.tap(find.byKey(const Key('category-land')));
      await tester.pump();

      // Without a transaction type the draft can't be saved yet.
      await tester.tap(find.byKey(const Key('save-draft')));
      await settle(tester);
      expect(store.properties.length, before);

      await tester.tap(find.byKey(const Key('next-step')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('transaction-sale')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('save-draft')));
      await settle(tester);

      expect(store.properties.length, before + 1);
      final saved = store.properties.values.firstWhere(
        (p) => p.title == 'Plot of land in Epe',
      );
      expect(saved.status, ListingStatus.draft);
      expect(saved.agentId, 'agt-2');
    });
  });

  group('verification', () {
    testWidgets('shows configured plans without invented benefits', (
      tester,
    ) async {
      await openAt(
        tester,
        '/agent/verification',
        size: desktop,
        signedInAs: agentEmail,
      );
      expect(find.byType(AgentVerificationScreen), findsOneWidget);
      expect(find.text('₦15,000 / month'), findsOneWidget);
      expect(find.text('₦20,000 / 3 months'), findsOneWidget);
      expect(
        find.textContaining('Plan details will be confirmed by Landora'),
        findsNWidgets(2),
      );
      expect(find.textContaining('won’t be charged now'), findsOneWidget);

      // Continue is disabled until a plan is chosen.
      final continueButton = find.widgetWithText(FilledButton, 'Continue');
      expect(tester.widget<FilledButton>(continueButton).onPressed, isNull);
      await tester.tap(find.text('₦15,000 / month'));
      await tester.pump();
      expect(tester.widget<FilledButton>(continueButton).onPressed, isNotNull);

      await tester.tap(continueButton);
      await settle(tester);
      expect(find.byKey(const Key('verification-legal-name')), findsOneWidget);
    });

    testWidgets('a submitted application waits for admin review', (
      tester,
    ) async {
      final store = DemoStore(latency: Duration.zero);
      store.applications['agt-2'] = VerificationApplication(
        id: 'ver-1',
        agentId: 'agt-2',
        status: VerificationStatus.submitted,
        planId: store.plans.first.id,
        legalName: 'Tunde Bakare',
        submittedAt: DateTime(2026, 12, 1, 10),
      );
      await openAt(
        tester,
        '/agent/verification',
        size: desktop,
        signedInAs: agentEmail,
        store: store,
      );
      expect(
        find.textContaining('Your application is submitted'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Verification is never automatic'),
        findsOneWidget,
      );
      expect(store.agents['agt-2']!.isVerified, isFalse);
    });
  });

  testWidgets('agent listings show every status the agent owns', (
    tester,
  ) async {
    await openAt(
      tester,
      '/agent/listings',
      size: desktop,
      signedInAs: agentEmail,
    );
    for (final status in [
      ListingStatus.draft,
      ListingStatus.pendingReview,
      ListingStatus.rejected,
    ]) {
      expect(find.text(status.label), findsWidgets, reason: status.name);
    }
    expect(tester.takeException(), isNull);
  });

  group('phone chrome', () {
    testWidgets('shared header, marketplace tabs and workspace drawer', (
      tester,
    ) async {
      await openAt(tester, '/agent', size: phone, signedInAs: agentEmail);
      expect(find.byType(AgentHeader), findsOneWidget);
      expect(find.text('AGENT'), findsOneWidget);

      // Bottom bar matches the marketplace tabs.
      expect(find.byType(FloatingNavBar), findsOneWidget);
      for (final label in ['Home', 'Explore', 'Saved', 'Messages', 'Account']) {
        expect(
          find.descendant(
            of: find.byType(FloatingNavBar),
            // Tabs with something waiting read e.g. "Messages, 1 new".
            matching: find.bySemanticsLabel(RegExp('^$label(,|\$)')),
          ),
          findsOneWidget,
          reason: label,
        );
      }

      // Workspace pages live in the drawer.
      await tester.tap(find.byTooltip('Open workspace menu'));
      await tester.pumpAndSettle();
      expect(find.text('WORKSPACE'), findsOneWidget);
      await tester.tap(find.text('Listings').last);
      await tester.pumpAndSettle();
      expect(find.byType(AgentListingsScreen), findsOneWidget);
      expect(find.text('WORKSPACE'), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.tap(find.bySemanticsLabel(RegExp(r'^Home(,|$)')));
      // The home hero drifts forever, so pump frames rather than settle.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('listing cards fit a phone', (tester) async {
      await openAt(
        tester,
        '/agent/listings',
        size: phone,
        signedInAs: agentEmail,
      );
      expect(find.byType(AgentListingTile), findsWidgets);
      expect(find.text('Edit'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });
}
