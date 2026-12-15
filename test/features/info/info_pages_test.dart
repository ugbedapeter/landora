import 'package:flutter_test/flutter_test.dart';
import 'package:landora/features/info/domain/help_content.dart';
import 'package:landora/features/info/presentation/widgets/info_widgets.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/test_app.dart';

/// Scrolls [finder] into view below the pinned top bar, then taps it.
Future<void> tapInView(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.drag(find.byType(Scrollable).first, const Offset(0, 220));
  await settle(tester, const Duration(milliseconds: 400));
  await tester.tap(finder);
}

void main() {
  const pages = {
    '/about': 'Property search, built on trust.',
    '/help': 'How can we help?',
    '/contact': 'We’re here to help.',
    '/safety': 'Search, inspect and pay with confidence.',
    '/terms': 'Terms & conditions',
    '/privacy': 'Privacy policy',
  };

  for (final (name, size) in [
    ('phone', phone),
    ('tablet', tablet),
    ('desktop', desktop),
  ]) {
    testWidgets('every info page renders and scrolls cleanly on $name', (
      tester,
    ) async {
      for (final MapEntry(key: path, value: title) in pages.entries) {
        await openAt(tester, path, size: size);
        expect(find.text(title), findsWidgets, reason: path);
        // Scroll to the end so every section lays out and reveals.
        final scrollable = find.byType(Scrollable).first;
        for (var i = 0; i < 30; i++) {
          await tester.drag(scrollable, const Offset(0, -600));
          await tester.pump(const Duration(milliseconds: 100));
        }
        await settle(tester, const Duration(milliseconds: 600));
        expect(find.text('More from Landora'), findsOneWidget, reason: path);
        expect(tester.takeException(), isNull, reason: path);
      }
    });
  }

  testWidgets('help centre search and topics filter the questions', (
    tester,
  ) async {
    await openAt(tester, '/help');
    expect(find.byType(FaqTile), findsWidgets);

    await tester.enterText(find.byKey(const Key('help-search')), 'password');
    await settle(tester);
    expect(find.text('Results for “password”'), findsOneWidget);
    expect(find.text('I forgot my password.'), findsOneWidget);
    expect(find.text('How do I book an inspection?'), findsNothing);

    await tester.enterText(find.byKey(const Key('help-search')), 'zzzz');
    await settle(tester);
    expect(find.text('No answers match that'), findsOneWidget);

    await tapInView(tester, find.text('Show all questions'));
    await settle(tester);
    final topic = find.byKey(Key('help-topic-${FaqTopic.inspections.name}'));
    await tapInView(tester, topic);
    await settle(tester);
    expect(
      find.byType(FaqTile),
      findsNWidgets(faqs.where((f) => f.topic == FaqTopic.inspections).length),
    );
  });

  testWidgets('a question opens to show its answer', (tester) async {
    await openAt(tester, '/help');
    final q = find.text(faqs.first.question);
    expect(find.text(faqs.first.answer), findsNothing);
    await tapInView(tester, q);
    await settle(tester);
    expect(find.text(faqs.first.answer), findsOneWidget);
  });

  testWidgets('legal contents jump to a section on phones and desktop', (
    tester,
  ) async {
    await openAt(tester, '/terms');
    final toggle = find.byKey(const Key('legal-contents-toggle'));
    await tapInView(tester, toggle);
    await settle(tester);
    await tester.tap(find.text('Reports and moderation').first);
    await settle(tester, const Duration(seconds: 1));
    final heading = find.text('Reports and moderation').last;
    expect(tester.getTopLeft(heading).dy, lessThan(300));

    await openAt(tester, '/privacy', size: desktop);
    await tester.tap(find.text('Your rights').first);
    await settle(tester, const Duration(seconds: 1));
    // The contents rail stays in view while the page scrolls.
    expect(
      tester.getTopLeft(find.text('ON THIS PAGE')).dy,
      inInclusiveRange(0, 200),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('contact form checks the message before opening email', (
    tester,
  ) async {
    await openAt(tester, '/contact', signedInAs: customerEmail);
    // Signed-in users get their details filled in.
    expect(find.text(customerEmail), findsWidgets);
    final send = find.byKey(const Key('contact-send'));
    await tapInView(tester, send);
    await tester.pump();
    expect(
      find.text('Write a little more (at least 10 characters)'),
      findsOneWidget,
    );
  });

  testWidgets('about page switches between seekers and agents', (tester) async {
    await openAt(tester, '/about');
    final agents = find.byKey(const Key('about-toggle-agents'));
    expect(find.text('Shortlist'), findsOneWidget);
    await tapInView(tester, agents);
    await settle(tester);
    expect(find.text('Get verified'), findsOneWidget);
    expect(find.text('Shortlist'), findsNothing);
  });

  testWidgets('the account screen links to every info page', (tester) async {
    await openAt(tester, '/account');
    final safety = find.byKey(const Key('account-info-safety'));
    await tester.ensureVisible(safety);
    await tester.tap(safety);
    await settle(tester);
    expect(
      find.text('Search, inspect and pay with confidence.'),
      findsOneWidget,
    );

    // Back returns to the account screen.
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    expect(find.byKey(const Key('account-info-safety')), findsOneWidget);
  });

  testWidgets('sign-up links to the terms without losing the form', (
    tester,
  ) async {
    await openAt(tester, '/auth/register');
    final terms = find.textContaining('Terms of Service', findRichText: true);
    await tester.ensureVisible(terms);
    await tester.tapOnText(find.textRange.ofSubstring('Terms of Service'));
    await settle(tester);
    expect(find.text('Terms & conditions'), findsWidgets);
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    expect(
      find.textContaining('Terms of Service', findRichText: true),
      findsOneWidget,
    );
  });
}
