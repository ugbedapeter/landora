import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/motion.dart';
import '../../domain/info_pages.dart';
import '../../domain/legal_content.dart';
import '../widgets/info_widgets.dart';

class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const InfoPageScaffold(
      page: InfoPage.terms,
      hero: InfoHero(
        icon: Icons.gavel_rounded,
        eyebrow: 'Legal',
        title: 'Terms & conditions',
        subtitle:
            'The ground rules that keep Landora fair and safe for home seekers, '
            'agents and property owners.',
        meta: 'Last updated $legalLastUpdated',
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LegalDocument(intro: termsIntro, sections: termsSections),
          SizedBox(height: AppSpacing.xxxl),
          Reveal(child: _LegalFooterNote(other: InfoPage.privacy)),
        ],
      ),
    );
  }
}

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const InfoPageScaffold(
      page: InfoPage.privacy,
      hero: InfoHero(
        icon: Icons.lock_outline_rounded,
        eyebrow: 'Legal',
        title: 'Privacy policy',
        subtitle:
            'What we collect, why we collect it, and the control you have over '
            'your information.',
        meta: 'Last updated $legalLastUpdated',
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LegalDocument(intro: privacyIntro, sections: privacySections),
          SizedBox(height: AppSpacing.xxxl),
          Reveal(child: _LegalFooterNote(other: InfoPage.terms)),
        ],
      ),
    );
  }
}

/// "Questions?" note closing a legal page, linking to contact and [other].
class _LegalFooterNote extends StatelessWidget {
  const _LegalFooterNote({required this.other});
  final InfoPage other;

  @override
  Widget build(BuildContext context) {
    return InfoCard(
      child: Wrap(
        spacing: AppSpacing.xl,
        runSpacing: AppSpacing.lg,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const InfoIconTile(icon: Icons.forum_outlined),
                const SizedBox(width: AppSpacing.lg),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Questions about this page?',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Our team is happy to explain anything here.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              FilledButton(
                onPressed: () => openInfoPage(context, InfoPage.contact),
                child: const Text('Contact us'),
              ),
              OutlinedButton(
                onPressed: () => openInfoPage(context, other),
                child: Text('Read our ${other.label.toLowerCase()}'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
