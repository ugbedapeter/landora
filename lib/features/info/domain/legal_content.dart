import 'package:material_ui/material_ui.dart';

import 'info_pages.dart';

/// When the Terms and Privacy Policy last changed.
const legalLastUpdated = '9 December 2026';

const termsIntro =
    'These terms explain the rules for using Landora — our website and apps — '
    'whether you are looking for a home, listing property as an agent, or '
    'simply browsing. Please read them carefully. By creating an account or '
    'using Landora, you agree to them.';

const termsSections = <InfoSection>[
  InfoSection(
    id: 'about',
    title: 'Who we are',
    blocks: [
      InfoParagraph(
        'Landora is an online marketplace that connects people looking to buy, '
        'rent, lease or short-let property in Nigeria with estate agents and '
        'property owners. In these terms, “Landora”, “we” and “us” mean the '
        'company that operates the Landora service, and “you” means anyone '
        'who uses it.',
      ),
      InfoCallout(
        'Landora is a platform, not an estate agent. We are not a party to any '
        'sale, tenancy or lease agreed between users, and we do not hold '
        'deposits, rent or purchase money on anyone’s behalf.',
        icon: Icons.storefront_outlined,
      ),
    ],
  ),
  InfoSection(
    id: 'eligibility',
    title: 'Your account',
    blocks: [
      InfoBullets([
        'You must be at least 18 years old and able to enter into a binding '
            'agreement to create an account.',
        'The details you give us — your name, email address, phone number and '
            'location — must be accurate and kept up to date.',
        'You are responsible for keeping your password secret and for '
            'everything done through your account. Tell us straight away if you '
            'think someone else has accessed it.',
        'One person, one account. Accounts may not be sold, shared or '
            'transferred.',
      ]),
    ],
  ),
  InfoSection(
    id: 'agents',
    title: 'Agents and listings',
    blocks: [
      InfoParagraph(
        'Agents and property owners who list on Landora promise that they have '
        'the right to advertise each property, and that every listing is '
        'honest: real photos of the actual property, a true price, correct '
        'location and an accurate description.',
      ),
      InfoBullets([
        'New listings are reviewed by the Landora team before they are '
            'published. We may ask for changes, decline a listing, or take down a '
            'published one that breaks these terms.',
        'Listings must be removed or marked unavailable as soon as the '
            'property is let, sold or withdrawn.',
        'Duplicate listings, bait pricing and photos of a different property '
            'are not allowed.',
        'Agents must respond to enquiries and attend inspections they have '
            'confirmed, or cancel them in good time.',
      ]),
    ],
  ),
  InfoSection(
    id: 'verification',
    title: 'Agent verification',
    blocks: [
      InfoParagraph(
        'Agents can apply for a verified badge by submitting a government ID, '
        'a passport photograph, their office address and an active Landora '
        'membership. Our team reviews every application before a badge is '
        'granted, and a badge is removed if the membership lapses or we find '
        'the information was untrue.',
      ),
      InfoCallout(
        'A verified badge means we have checked an agent’s identity and '
        'business details. It is not a guarantee about any property or '
        'transaction. Always inspect a property and confirm its documents '
        'before paying.',
        icon: Icons.verified_user_outlined,
      ),
    ],
  ),
  InfoSection(
    id: 'dealings',
    title: 'Inspections and dealings between users',
    blocks: [
      InfoParagraph(
        'Landora helps you contact agents, message them and schedule '
        'inspections. Any agreement you then make — and any money you pay — is '
        'between you and the other party. You are responsible for your own '
        'checks, including confirming title documents with a qualified lawyer '
        'before buying land or property.',
      ),
      InfoParagraph(
        'Never send money before you have inspected a property in person (or '
        'through someone you trust) and verified who you are dealing with. Our '
        'Safety tips page explains how to protect yourself.',
      ),
    ],
  ),
  InfoSection(
    id: 'payments',
    title: 'Paid services',
    blocks: [
      InfoParagraph(
        'Some services cost money, such as agent memberships, featured or '
        'promoted listings, and advertisements. Prices are shown before you '
        'pay. Payments are processed securely by our payment provider, '
        'Paystack; Landora never sees or stores your full card details.',
      ),
      InfoBullets([
        'Featured placements and advertisements are reviewed first. You are '
            'only asked to pay once a request has been approved.',
        'Memberships cover the period shown on the plan. You renew by paying '
            'again, and we remind you before your membership ends.',
        'If something goes wrong with a payment, contact us and we will look '
            'into it. Nothing in these terms affects your rights under Nigerian '
            'consumer protection law.',
      ]),
    ],
  ),
  InfoSection(
    id: 'conduct',
    title: 'What you must not do',
    blocks: [
      InfoBullets([
        'Post false, misleading, offensive or unlawful content, or property you '
            'have no right to advertise.',
        'Ask for payment, “inspection fees” or deposits before a genuine '
            'inspection, or otherwise try to defraud anyone.',
        'Pretend to be another person, agent or agency.',
        'Harass, threaten or abuse other users, or use their details for '
            'anything other than the enquiry they made.',
        'Copy, scrape or resell Landora’s listings or data, or interfere with '
            'how the service works.',
      ]),
    ],
  ),
  InfoSection(
    id: 'reports',
    title: 'Reports and moderation',
    blocks: [
      InfoParagraph(
        'Anyone signed in can report a listing or an agent, and agents can '
        'report customers they have dealt with. Our team reviews every report. '
        'Depending on what we find we may remove content, ask for corrections, '
        'remove a verified badge, or suspend or close an account. Reports are '
        'confidential: we do not tell the other party who made them.',
      ),
      InfoCallout(
        'When five different people report the same listing or account, it is '
        'taken down automatically and marked high risk while we review it. A '
        'listing is hidden from Landora; an account is suspended, and an '
        'agent’s listings are hidden with it. If the reports turn out to be '
        'unfounded, we restore everything that was hidden.',
      ),
    ],
  ),
  InfoSection(
    id: 'content',
    title: 'Your content',
    blocks: [
      InfoParagraph(
        'You keep ownership of the photos, descriptions and messages you post. '
        'By posting them you give Landora a non-exclusive, royalty-free licence '
        'to host, display and promote that content on Landora for as long as it '
        'is on the service. The Landora name, logo and design belong to us and '
        'may not be used without our permission.',
      ),
    ],
  ),
  InfoSection(
    id: 'liability',
    title: 'Our responsibility to you',
    blocks: [
      InfoParagraph(
        'We work hard to keep Landora accurate, safe and available, but listings '
        'are written by agents and owners, and we cannot guarantee that every '
        'detail is correct or that the service will always be uninterrupted.',
      ),
      InfoParagraph(
        'To the extent the law allows, Landora is not liable for losses arising '
        'from dealings between users, from content posted by others, or for '
        'indirect or unforeseeable losses. Nothing in these terms limits '
        'liability that cannot be limited by law, including for fraud or '
        'negligence causing death or personal injury.',
      ),
    ],
  ),
  InfoSection(
    id: 'ending',
    title: 'Suspension and closing your account',
    blocks: [
      InfoParagraph(
        'You can stop using Landora at any time and ask us to close your '
        'account. We may suspend or close an account that breaks these terms, '
        'puts other users at risk, or is required to be closed by law. Where '
        'appropriate we will tell you why.',
      ),
    ],
  ),
  InfoSection(
    id: 'changes',
    title: 'Changes, law and contact',
    blocks: [
      InfoParagraph(
        'We may update these terms as Landora grows. If a change is significant '
        'we will tell you in the app or by email before it takes effect. These '
        'terms are governed by the laws of the Federal Republic of Nigeria, and '
        'the Nigerian courts will have jurisdiction over any dispute.',
      ),
      InfoParagraph(
        'Questions about these terms? Reach us through the Contact us page.',
      ),
    ],
  ),
];

const privacyIntro =
    'Your privacy matters to us. This policy explains what personal '
    'information Landora collects, why we collect it, who we share it with '
    'and the choices you have. We process personal data in line with the '
    'Nigeria Data Protection Act 2023.';

const privacySections = <InfoSection>[
  InfoSection(
    id: 'collect',
    title: 'What we collect',
    blocks: [
      InfoParagraph('Information you give us:'),
      InfoBullets([
        'Account details: your name, email address, phone number, password '
            '(stored securely, never in plain text) and the state and city you '
            'choose.',
        'Agent profiles: agency name, bio, photo, contact details and the areas '
            'you cover.',
        'Verification documents: government ID details, a passport photograph '
            'and office address, submitted only if you apply to become a verified '
            'agent.',
        'Listings, photos, messages, inspection requests, saved properties and '
            'any reports you make.',
      ]),
      InfoParagraph('Information collected automatically:'),
      InfoBullets([
        'Basic technical data such as device type, browser, app version and '
            'error logs, used to keep the service secure and working.',
        'Payment references and status from Paystack. Card details are handled '
            'by Paystack and never reach Landora.',
      ]),
    ],
  ),
  InfoSection(
    id: 'use',
    title: 'How we use it',
    blocks: [
      InfoBullets([
        'To run your account and show you properties near the location you '
            'chose.',
        'To deliver messages and inspection requests between you and agents.',
        'To review listings, verify agents and investigate reports, keeping '
            'the marketplace safe.',
        'To process payments for memberships, promotions and adverts.',
        'To send you service notifications — for example a new message or a '
            'confirmed inspection.',
        'To meet our legal obligations and prevent fraud.',
      ]),
      InfoCallout(
        'We do not sell your personal information, and we do not use it for '
        'third-party advertising.',
        icon: Icons.block_rounded,
      ),
    ],
  ),
  InfoSection(
    id: 'basis',
    title: 'Our lawful basis',
    blocks: [
      InfoParagraph(
        'We process your data to perform our agreement with you (running your '
        'account and the features you use), where we have a legitimate '
        'interest (keeping Landora safe and improving it), to comply with the '
        'law, and — for anything optional — with your consent, which you can '
        'withdraw at any time.',
      ),
    ],
  ),
  InfoSection(
    id: 'share',
    title: 'Who can see your information',
    blocks: [
      InfoBullets([
        'Agents you contact see your name and the messages you send them. '
            'They see your phone number only when you give it to them — for '
            'example when you book an inspection.',
        'Visitors see an agent’s public profile and published listings. Agent '
            'phone numbers are shown to signed-in users only.',
        'Verification documents are seen only by the Landora review team.',
        'Service providers who host our systems and process payments on our '
            'behalf, under contracts that protect your data.',
        'Authorities, where the law requires it or to protect someone’s '
            'safety.',
      ]),
    ],
  ),
  InfoSection(
    id: 'security',
    title: 'How we protect it',
    blocks: [
      InfoParagraph(
        'Data is encrypted in transit, access is restricted by strict '
        'permission rules so users can only see what they are allowed to, and '
        'verification documents are kept in private storage. No system is '
        'perfectly secure, so please use a strong, unique password.',
      ),
    ],
  ),
  InfoSection(
    id: 'transfers',
    title: 'International transfers',
    blocks: [
      InfoParagraph(
        'Some of our service providers store or process data outside Nigeria. '
        'Where that happens we make sure the transfer is permitted by the '
        'Nigeria Data Protection Act and that your data receives an adequate '
        'level of protection.',
      ),
    ],
  ),
  InfoSection(
    id: 'retention',
    title: 'How long we keep it',
    blocks: [
      InfoParagraph(
        'We keep your information for as long as your account is open. When '
        'you close it we delete or anonymise your data within a reasonable '
        'period, except where we must keep records longer — for example '
        'payment records for tax purposes, or information needed to resolve a '
        'dispute or investigate fraud.',
      ),
    ],
  ),
  InfoSection(
    id: 'rights',
    title: 'Your rights',
    blocks: [
      InfoParagraph('Under the Nigeria Data Protection Act you can ask us to:'),
      InfoBullets([
        'Give you a copy of the personal data we hold about you.',
        'Correct information that is wrong — most of it you can edit yourself '
            'in your profile.',
        'Delete your data or close your account.',
        'Restrict or object to certain processing, or withdraw consent.',
        'Transfer your data to you or another service in a common format.',
      ]),
      InfoParagraph(
        'Contact us to make a request; we will respond within the time the law '
        'requires. You also have the right to complain to the Nigeria Data '
        'Protection Commission.',
      ),
    ],
  ),
  InfoSection(
    id: 'children',
    title: 'Children',
    blocks: [
      InfoParagraph(
        'Landora is for adults. We do not knowingly collect information from '
        'anyone under 18, and we will delete it if we learn that we have.',
      ),
    ],
  ),
  InfoSection(
    id: 'changes',
    title: 'Changes and contact',
    blocks: [
      InfoParagraph(
        'We will update this policy when our practices change, and tell you '
        'about significant changes in the app or by email. For any privacy '
        'question or request, reach us through the Contact us page.',
      ),
    ],
  ),
];
