import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../authentication/providers/auth_providers.dart';
import '../../../platform/providers/platform_providers.dart';
import '../../domain/info_pages.dart';
import '../widgets/info_widgets.dart';

enum ContactTopic {
  general('General question'),
  listing('A listing or agent'),
  account('My account'),
  verification('Agent verification'),
  payments('Payments & promotions'),
  partnership('Partnerships & press');

  const ContactTopic(this.label);
  final String label;
}

/// The email address support messages go to: the one administrators set,
/// or the built-in default.
String supportEmailOf(WidgetRef ref) {
  final set = ref.watch(platformSettingsProvider).value?.supportEmail.trim();
  return (set == null || set.isEmpty) ? AppConstants.supportEmail : set;
}

class ContactScreen extends ConsumerWidget {
  const ContactScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final email = supportEmailOf(ref);
    final phone =
        ref.watch(platformSettingsProvider).value?.supportPhone.trim() ?? '';
    final isWide = context.isDesktop;

    final methods = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Reveal(
          child: _MethodCard(
            icon: Icons.mail_outline_rounded,
            title: 'Email us',
            value: email,
            note: 'Best for detailed questions and screenshots.',
            action: 'Copy',
            onAction: () async {
              await Clipboard.setData(ClipboardData(text: email));
              if (context.mounted) context.showSnack('Email address copied.');
            },
            onTap: () => launchUrl(Uri(scheme: 'mailto', path: email)),
          ),
        ),
        if (phone.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Reveal(
            delay: const Duration(milliseconds: 80),
            child: _MethodCard(
              icon: Icons.call_outlined,
              title: 'Call us',
              value: phone,
              note: 'Best for anything urgent.',
              action: 'Call',
              onAction: () => launchUrl(Uri(scheme: 'tel', path: phone)),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        Reveal(
          delay: const Duration(milliseconds: 160),
          child: _MethodCard(
            icon: Icons.support_agent_rounded,
            title: 'Help centre',
            value: 'Answers in seconds',
            note: 'Most questions are already answered there.',
            action: 'Open',
            onAction: () => openInfoPage(context, InfoPage.help),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        const Reveal(
          delay: Duration(milliseconds: 240),
          child: InfoNote(
            icon: Icons.flag_outlined,
            text:
                'Reporting a listing or an agent? Use Report on the listing, or '
                'the flag on the agent’s profile — it reaches our review team '
                'fastest.',
          ),
        ),
      ],
    );

    final form = Reveal(
      delay: const Duration(milliseconds: 120),
      child: _ContactForm(supportEmail: email),
    );

    return InfoPageScaffold(
      page: InfoPage.contact,
      hero: const InfoHero(
        icon: Icons.mail_outline_rounded,
        eyebrow: 'Contact us',
        title: 'We’re here to help.',
        subtitle:
            'Questions, feedback or a problem with a listing — real people at '
            'Landora read every message.',
      ),
      body: isWide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 4, child: methods),
                const SizedBox(width: AppSpacing.xxl),
                Expanded(flex: 6, child: form),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                methods,
                const SizedBox(height: AppSpacing.xxl),
                form,
              ],
            ),
    );
  }
}

class _MethodCard extends StatelessWidget {
  const _MethodCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.note,
    required this.action,
    required this.onAction,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String value;
  final String note;
  final String action;
  final VoidCallback onAction;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InfoCard(
      onTap: onTap ?? onAction,
      padding: const EdgeInsets.all(AppSpacing.lg + 4),
      child: Row(
        children: [
          InfoIconTile(icon: icon),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.text.bodySmall),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: context.text.titleMedium,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(note, style: context.text.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          TextButton(onPressed: onAction, child: Text(action)),
        ],
      ),
    );
  }
}

class _ContactForm extends ConsumerStatefulWidget {
  const _ContactForm({required this.supportEmail});
  final String supportEmail;

  @override
  ConsumerState<_ContactForm> createState() => _ContactFormState();
}

class _ContactFormState extends ConsumerState<_ContactForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: ref.read(currentUserProvider)?.fullName ?? '',
  );
  late final _email = TextEditingController(
    text: ref.read(currentUserProvider)?.email ?? '',
  );
  final _message = TextEditingController();
  ContactTopic _topic = ContactTopic.general;
  bool _opened = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final uri = Uri(
      scheme: 'mailto',
      path: widget.supportEmail,
      query: _encode({
        'subject': '${_topic.label} — ${_name.text.trim()}',
        'body':
            '${_message.text.trim()}\n\n'
            '—\n${_name.text.trim()}\n${_email.text.trim()}',
      }),
    );
    final ok = await launchUrl(uri);
    if (!mounted) return;
    if (ok) {
      setState(() => _opened = true);
    } else {
      await Clipboard.setData(ClipboardData(text: widget.supportEmail));
      if (mounted) {
        context.showSnack(
          'No email app found. We copied ${widget.supportEmail} so you can '
          'write to us.',
        );
      }
    }
  }

  /// mailto needs %20 for spaces, not the + that Uri's queryParameters uses.
  static String _encode(Map<String, String> params) => params.entries
      .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
      .join('&');

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(
        context.isMobile ? AppSpacing.xl : AppSpacing.xxl + 8,
      ),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: AppRadius.brXl,
        border: Border.all(color: context.tokens.border),
        boxShadow: AppShadows.md,
      ),
      child: AnimatedSwitcher(
        duration: AppDurations.slow,
        switchInCurve: Curves.easeOutCubic,
        transitionBuilder: (child, a) => FadeTransition(
          opacity: a,
          child: ScaleTransition(
            scale: Tween(begin: 0.97, end: 1.0).animate(a),
            child: child,
          ),
        ),
        child: _opened ? _sentPanel(context) : _formBody(context),
      ),
    );
  }

  Widget _sentPanel(BuildContext context) {
    return Column(
      key: const ValueKey('sent'),
      children: [
        const SizedBox(height: AppSpacing.lg),
        const InfoIconTile(icon: Icons.mark_email_read_outlined, size: 64),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Your email is ready to send',
          style: context.text.titleLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'We opened your email app with your message. Press send there and '
          'we’ll get back to you at ${_email.text.trim()}.',
          style: context.text.bodyMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.xl),
        OutlinedButton(
          onPressed: () => setState(() => _opened = false),
          child: const Text('Edit message'),
        ),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }

  Widget _formBody(BuildContext context) {
    final isMobile = context.isMobile;
    final nameField = AppTextField(
      label: 'Your name',
      controller: _name,
      textCapitalization: TextCapitalization.words,
      validator: Validators.fullName,
      autofillHints: const [AutofillHints.name],
      fieldKey: const Key('contact-name'),
    );
    final emailField = AppTextField(
      label: 'Email address',
      controller: _email,
      keyboardType: TextInputType.emailAddress,
      validator: Validators.email,
      autofillHints: const [AutofillHints.email],
      fieldKey: const Key('contact-email'),
    );
    return Form(
      key: _formKey,
      child: Column(
        key: const ValueKey('form'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Send us a message', style: context.text.headlineSmall),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Sending opens your email app with everything filled in.',
            style: context.text.bodySmall,
          ),
          const SizedBox(height: AppSpacing.xl),
          if (isMobile) ...[
            nameField,
            const SizedBox(height: AppSpacing.lg),
            emailField,
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: nameField),
                const SizedBox(width: AppSpacing.lg),
                Expanded(child: emailField),
              ],
            ),
          const SizedBox(height: AppSpacing.xl),
          Text('What’s it about?', style: context.text.titleSmall),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final t in ContactTopic.values)
                ChoiceChip(
                  key: Key('contact-topic-${t.name}'),
                  label: Text(t.label),
                  selected: _topic == t,
                  onSelected: (_) => setState(() => _topic = t),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          AppTextField(
            label: 'Message',
            controller: _message,
            minLines: 5,
            maxLines: 8,
            maxLength: 2000,
            textCapitalization: TextCapitalization.sentences,
            hint:
                'Tell us what’s happening. Include a listing link if it helps.',
            validator: (v) => (v?.trim().length ?? 0) < 10
                ? 'Write a little more (at least 10 characters)'
                : null,
            fieldKey: const Key('contact-message'),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            key: const Key('contact-send'),
            label: 'Send message',
            icon: Icons.send_rounded,
            expand: true,
            onPressed: _send,
          ),
        ],
      ),
    );
  }
}
