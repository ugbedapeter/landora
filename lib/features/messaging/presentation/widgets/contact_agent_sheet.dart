import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/adaptive_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/feedback_widgets.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/models/agent_profile.dart';
import '../../../../shared/models/app_user.dart';
import '../../../../shared/models/property.dart';
import '../../domain/messaging_repository.dart';
import '../../providers/messaging_providers.dart';

Future<void> showContactAgentSheet(
  BuildContext context, {
  required Property property,
  required AgentProfile? agent,
  required AppUser user,
}) => showAdaptiveSheet<void>(
  context,
  builder: (_) =>
      ContactAgentSheet(property: property, agent: agent, user: user),
);

/// Direct contact options plus a message that opens (or continues) an
/// in-app conversation with the agent about this listing.
class ContactAgentSheet extends ConsumerStatefulWidget {
  const ContactAgentSheet({
    super.key,
    required this.property,
    required this.agent,
    required this.user,
  });

  final Property property;
  final AgentProfile? agent;
  final AppUser user;

  @override
  ConsumerState<ContactAgentSheet> createState() => _ContactAgentSheetState();
}

class _ContactAgentSheetState extends ConsumerState<ContactAgentSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _message = TextEditingController(
    text:
        'Hello, I’m interested in “${widget.property.title}”. Is it still available?',
  );
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final conversation = await ref
          .read(messagingRepositoryProvider)
          .startConversation(
            property: widget.property,
            customer: widget.user,
            message: _message.text,
          );
      if (!mounted) return;
      // Only navigate once the backend has stored the message.
      final router = GoRouter.of(context);
      Navigator.of(context).pop();
      unawaited(router.push(RoutePaths.chat(conversation.id)));
    } catch (e) {
      if (mounted) setState(() => _error = describeError(e));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _launch(Uri uri) async {
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      context.showSnack('Couldn’t open that app on this device.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final agent = widget.agent;
    final digits = (agent?.whatsapp ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    final quickActions = <Widget>[
      if (agent?.phone?.isNotEmpty ?? false)
        AppButton.secondary(
          label: 'Call',
          icon: Icons.call_outlined,
          compact: true,
          onPressed: () => _launch(Uri(scheme: 'tel', path: agent!.phone)),
        ),
      if (digits.isNotEmpty)
        AppButton.secondary(
          label: 'WhatsApp',
          icon: Icons.chat_outlined,
          compact: true,
          onPressed: () => _launch(
            Uri.https('wa.me', '/$digits', {'text': _message.text.trim()}),
          ),
        ),
      if (agent?.email?.isNotEmpty ?? false)
        AppButton.secondary(
          label: 'Email',
          icon: Icons.mail_outline_rounded,
          compact: true,
          onPressed: () => _launch(
            Uri(
              scheme: 'mailto',
              path: agent!.email,
              queryParameters: {'subject': 'Enquiry: ${widget.property.title}'},
            ),
          ),
        ),
    ];

    return SheetScaffold(
      title: 'Contact agent',
      subtitle: agent == null
          ? null
          : '${agent.fullName}${agent.agencyName == null ? '' : ' · ${agent.agencyName}'}',
      footer: AppButton(
        key: const Key('send-first-message'),
        label: 'Send message',
        icon: Icons.send_rounded,
        expand: true,
        isLoading: _sending,
        onPressed: _sending ? null : _send,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (quickActions.isNotEmpty) ...[
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: quickActions,
              ),
              const SizedBox(height: AppSpacing.xl),
              Text('Or message in Landora', style: context.text.titleSmall),
              const SizedBox(height: AppSpacing.md),
            ],
            if (_error != null) ...[
              ErrorBanner(message: _error!),
              const SizedBox(height: AppSpacing.md),
            ],
            AppTextField(
              label: 'Message',
              controller: _message,
              maxLines: 5,
              minLines: 3,
              maxLength: MessageValidator.maxLength,
              textCapitalization: TextCapitalization.sentences,
              validator: MessageValidator.body,
              fieldKey: const Key('enquiry-message'),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Your name is shared with the agent. Replies appear in Messages.',
              style: context.text.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
