import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/feedback_widgets.dart';
import '../../../../core/widgets/responsive_layout.dart';
import '../../../../core/widgets/success_panel.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../domain/email_preferences.dart';
import '../../providers/notification_providers.dart';

/// Opened from "Stop … emails" in an email footer (`/unsubscribe?u=…`).
/// Works signed out: the link itself is the proof. Asks first, so link
/// scanners that open every URL don't unsubscribe anyone.
class UnsubscribeScreen extends ConsumerStatefulWidget {
  const UnsubscribeScreen({super.key, this.token});

  final String? token;

  @override
  ConsumerState<UnsubscribeScreen> createState() => _UnsubscribeScreenState();
}

class _UnsubscribeScreenState extends ConsumerState<UnsubscribeScreen> {
  late final _link = UnsubscribeLink.parse(widget.token);
  bool _busy = false;
  bool _done = false;
  String? _error;

  Future<void> _confirm() async {
    final link = _link;
    if (link == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(emailPreferencesRepositoryProvider).unsubscribe(link);
      ref.invalidate(emailPreferencesProvider);
      if (mounted) setState(() => _done = true);
    } catch (e) {
      if (mounted) setState(() => _error = describeError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final link = _link;
    final Widget body;
    if (link == null) {
      body = EmptyState(
        icon: Icons.link_off_rounded,
        title: 'This link doesn’t work',
        message:
            'It may have been copied incompletely. You can change which '
            'emails you get in Settings.',
        actionLabel: 'Email settings',
        onAction: () => context.goNamed(RouteNames.accountSettings),
      );
    } else if (_done) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SuccessPanel(
            title: 'You’re unsubscribed',
            message:
                'You won’t get ${link.description} any more. You can turn '
                'them back on in Settings at any time.',
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton.secondary(
            label: 'Email settings',
            expand: true,
            onPressed: () => context.goNamed(RouteNames.accountSettings),
          ),
        ],
      );
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(
            Icons.unsubscribe_outlined,
            size: 48,
            color: context.colors.primary,
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Stop ${link.description}?',
            style: context.text.headlineSmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'We’ll still email you about your account and security.',
            style: context.text.bodyMedium,
            textAlign: TextAlign.center,
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.lg),
            ErrorBanner(message: _error!),
          ],
          const SizedBox(height: AppSpacing.xl),
          AppButton(
            key: const Key('unsubscribe-confirm'),
            label: 'Unsubscribe',
            expand: true,
            isLoading: _busy,
            onPressed: _busy ? null : _confirm,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton.text(
            label: 'Go to Landora',
            expand: true,
            onPressed: () => context.goNamed(RouteNames.home),
          ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Email notifications')),
      body: SingleChildScrollView(
        child: ContentContainer(
          maxWidth: 480,
          verticalPadding: AppSpacing.xxl,
          child: body,
        ),
      ),
    );
  }
}
