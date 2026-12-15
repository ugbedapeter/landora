import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_names.dart';

/// Landora's information pages, in the order they're offered as "more
/// from Landora" at the foot of each one.
enum InfoPage {
  about(
    'About Landora',
    'Who we are and how Landora works.',
    Icons.apartment_rounded,
    RouteNames.about,
  ),
  help(
    'Help centre',
    'Answers to the questions we hear most.',
    Icons.support_agent_rounded,
    RouteNames.helpCentre,
  ),
  safety(
    'Safety tips',
    'Search, inspect and pay with confidence.',
    Icons.shield_outlined,
    RouteNames.safetyTips,
  ),
  contact(
    'Contact us',
    'Talk to the Landora team.',
    Icons.mail_outline_rounded,
    RouteNames.contact,
  ),
  terms(
    'Terms & conditions',
    'The rules for using Landora.',
    Icons.gavel_rounded,
    RouteNames.terms,
  ),
  privacy(
    'Privacy policy',
    'What we collect and how we protect it.',
    Icons.lock_outline_rounded,
    RouteNames.privacy,
  );

  const InfoPage(this.label, this.blurb, this.icon, this.routeName);

  final String label;
  final String blurb;
  final IconData icon;
  final String routeName;
}

/// One block of body copy in a long-form page.
sealed class InfoBlock {
  const InfoBlock();
}

class InfoParagraph extends InfoBlock {
  const InfoParagraph(this.text);
  final String text;
}

class InfoBullets extends InfoBlock {
  const InfoBullets(this.items);
  final List<String> items;
}

/// A highlighted note inside a section.
class InfoCallout extends InfoBlock {
  const InfoCallout(this.text, {this.icon = Icons.info_outline_rounded});
  final String text;
  final IconData icon;
}

/// A titled section of a long-form page; [id] anchors the contents list.
class InfoSection {
  const InfoSection({
    required this.id,
    required this.title,
    required this.blocks,
  });

  final String id;
  final String title;
  final List<InfoBlock> blocks;
}
