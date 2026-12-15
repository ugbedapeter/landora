import 'package:material_ui/material_ui.dart';

enum FaqTopic {
  searching('Finding a home', Icons.travel_explore_rounded),
  inspections('Inspections', Icons.event_available_outlined),
  messaging('Messages & agents', Icons.chat_bubble_outline_rounded),
  agents('For agents', Icons.badge_outlined),
  payments('Payments & promotions', Icons.payments_outlined),
  account('Account & safety', Icons.manage_accounts_outlined);

  const FaqTopic(this.label, this.icon);
  final String label;
  final IconData icon;
}

class Faq {
  const Faq(this.topic, this.question, this.answer);
  final FaqTopic topic;
  final String question;
  final String answer;

  /// Whether every word of [query] appears in the question or answer.
  bool matches(String query) {
    final words = query.toLowerCase().split(RegExp(r'\s+'))
      ..removeWhere((w) => w.isEmpty);
    if (words.isEmpty) return true;
    final haystack = '$question $answer ${topic.label}'.toLowerCase();
    return words.every(haystack.contains);
  }
}

const faqs = <Faq>[
  // Finding a home.
  Faq(
    FaqTopic.searching,
    'How do I search for a property?',
    'Use the search on the home page or open Explore. Choose whether you want '
        'to buy, rent, lease or short-let, then filter by location, property '
        'type, price and bedrooms. Your filters are kept in the link, so you can '
        'share a search with someone.',
  ),
  Faq(
    FaqTopic.searching,
    'Why does Explore open on a particular city?',
    'Explore starts with homes in the location saved on your profile. You can '
        'change it any time in the filters, or update your location under '
        'Account → Profile.',
  ),
  Faq(
    FaqTopic.searching,
    'How do I save a property for later?',
    'Tap the heart on any listing. Saved properties appear in the Saved tab and '
        'stay in sync across your devices when you’re signed in.',
  ),
  Faq(
    FaqTopic.searching,
    'Are the listings checked?',
    'Yes. Every new listing is reviewed by the Landora team before it is '
        'published. Even so, always inspect a property in person and confirm '
        'its documents before paying anything.',
  ),
  // Inspections.
  Faq(
    FaqTopic.inspections,
    'How do I book an inspection?',
    'Open the listing and tap the calendar button (or “Schedule inspection” on '
        'larger screens). Pick a date and time slot, add a note if you like, and '
        'send the request. The agent will confirm it or suggest another time.',
  ),
  Faq(
    FaqTopic.inspections,
    'The agent suggested a different time. What now?',
    'You’ll get a notification. Open Account → Inspections to accept the new '
        'time or cancel the request.',
  ),
  Faq(
    FaqTopic.inspections,
    'Do I have to pay for an inspection?',
    'Booking through Landora is free. Be cautious of anyone who asks for an '
        '“inspection fee” before you’ve met them — it’s a common scam. Report '
        'it if it happens.',
  ),
  // Messaging.
  Faq(
    FaqTopic.messaging,
    'How do I contact an agent?',
    'Tap Chat on any listing to send a message. Conversations stay in your '
        'Messages tab. Signed-in users can also see the agent’s phone number and '
        'WhatsApp, where the agent has added them.',
  ),
  Faq(
    FaqTopic.messaging,
    'What does the verified badge mean?',
    'A verified agent has had their government ID, passport photograph and '
        'office address checked by our team and holds an active Landora '
        'membership. It shows who you’re dealing with, but it isn’t a guarantee '
        'about any property.',
  ),
  Faq(
    FaqTopic.messaging,
    'How do I report a listing or an agent?',
    'Use Report on the listing page or the flag on the agent’s profile, choose '
        'what’s wrong and send. Reports are private, and our team reviews every '
        'one. You’ll get a notification when we’ve looked into it. If five '
        'different people report the same listing or account, it’s taken down '
        'straight away while we review it.',
  ),
  // Agents.
  Faq(
    FaqTopic.agents,
    'Why was my listing or account taken down?',
    'When five different people report the same listing or account, Landora '
        'takes it down automatically and marks it high risk until our team '
        'reviews the reports. You can still archive a listing that was taken '
        'down. If the reports were unfounded we restore it and let you know. '
        'You can also report a customer from your chat or an inspection.',
  ),
  Faq(
    FaqTopic.agents,
    'How do I list a property?',
    'Create an agent account, then open your workspace and choose Add listing. '
        'Add clear photos, the price, location and details, and submit it for '
        'review. Most listings are reviewed quickly; we’ll tell you if anything '
        'needs changing.',
  ),
  Faq(
    FaqTopic.agents,
    'How do I become a verified agent?',
    'Go to Verification in your agent workspace, choose a membership plan, and '
        'submit your details, ID and passport photograph. Once approved and paid, '
        'the verified badge appears on your profile and listings.',
  ),
  Faq(
    FaqTopic.agents,
    'Why was my listing rejected?',
    'The reason is shown on the listing in your workspace. Common causes are '
        'unclear photos, a missing price or address, or a duplicate. Edit the '
        'listing and submit it again.',
  ),
  // Payments.
  Faq(
    FaqTopic.payments,
    'How do featured and promoted listings work?',
    'From Promotions in your workspace, choose a listing and how long to '
        'feature it. We review the request first, and you only pay once it’s '
        'approved. Featured listings appear in the home page’s featured section.',
  ),
  Faq(
    FaqTopic.payments,
    'How are payments made?',
    'Payments are processed securely by Paystack, using the options shown at '
        'checkout. Landora never sees your full card details.',
  ),
  Faq(
    FaqTopic.payments,
    'Can I advertise my business on Landora?',
    'Yes. Go to Account → Advertise to apply for a banner. Like promotions, ads '
        'are reviewed before you’re asked to pay.',
  ),
  // Account.
  Faq(
    FaqTopic.account,
    'I forgot my password.',
    'On the sign-in screen, tap “Forgot password?” and enter your email. We’ll '
        'send you a link to choose a new one.',
  ),
  Faq(
    FaqTopic.account,
    'How do I change my name, phone or location?',
    'Open Account → Profile, make your changes and tap Save. To change the '
        'email on your account, contact us.',
  ),
  Faq(
    FaqTopic.account,
    'How do I delete my account?',
    'Contact us from the email address on your account and ask for it to be '
        'closed. We’ll confirm once your data has been removed, as described in '
        'our Privacy policy.',
  ),
  Faq(
    FaqTopic.account,
    'Can I switch between light and dark mode?',
    'Yes — Account → Settings → Appearance lets you choose light, dark or match '
        'your device.',
  ),
];
