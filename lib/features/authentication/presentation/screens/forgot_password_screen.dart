import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/feedback_widgets.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../data/repositories/mock_auth_repository.dart';
import '../../providers/auth_providers.dart';
import '../widgets/async_submit.dart';
import '../widgets/auth_layout.dart';
import '../widgets/demo_credentials_note.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen>
    with AsyncSubmitMixin {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _sent = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final ok = await submit(
      formKey: _formKey,
      () =>
          ref.read(authRepositoryProvider).sendPasswordResetEmail(_email.text),
    );
    if (ok && mounted) setState(() => _sent = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_sent) return _buildSent(context);

    return AuthLayout(
      title: 'Reset your password',
      subtitle: 'Enter the email you signed up with and we’ll send you a link to choose a new password.',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (errorMessage != null) ...[
              ErrorBanner(message: errorMessage!),
              const SizedBox(height: AppSpacing.lg),
            ],
            AppTextField(
              label: 'Email address',
              hint: 'you@example.com',
              controller: _email,
              validator: Validators.email,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              prefixIcon: Icons.mail_outline_rounded,
              autofillHints: const [AutofillHints.email],
              onFieldSubmitted: (_) => _send(),
            ),
            const SizedBox(height: AppSpacing.xl),
            AppButton(
              label: 'Send reset link',
              expand: true,
              isLoading: isSubmitting,
              onPressed: _send,
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton.text(
              label: 'Back to sign in',
              expand: true,
              onPressed: () => context.goNamed(RouteNames.login),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSent(BuildContext context) {
    final repo = ref.watch(authRepositoryProvider);
    return AuthLayout(
      title: 'Check your inbox',
      subtitle:
          'If an account exists for ${_email.text.trim()}, you’ll receive a reset link shortly. '
          'The link expires in one hour.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(
            Icons.mark_email_read_outlined,
            size: 56,
            color: context.colors.primary,
          ),
          const SizedBox(height: AppSpacing.xl),
          if (repo is MockAuthRepository) ...[
            const DemoNote(
              message: 'Demo mode — no email is sent. Use the button below to simulate opening the link.',
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton.secondary(
              label: 'Open reset link (demo)',
              expand: true,
              onPressed: repo.simulateRecoveryLink,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          AppButton(
            label: 'Back to sign in',
            expand: true,
            onPressed: () => context.goNamed(RouteNames.login),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton.text(
            label: 'Use a different email',
            expand: true,
            onPressed: () => setState(() => _sent = false),
          ),
        ],
      ),
    );
  }
}
