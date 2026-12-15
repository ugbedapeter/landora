import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/feedback_widgets.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../data/repositories/mock_auth_repository.dart';
import '../../providers/auth_providers.dart';
import '../widgets/async_submit.dart';
import '../widgets/auth_layout.dart';
import '../widgets/demo_credentials_note.dart';

/// Confirms a new account with the 6-digit code from the verification
/// email. (Tapping the link in the email also works and signs the user in.)
class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({super.key, required this.email});

  final String email;

  static const resendCooldown = 60;

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen>
    with AsyncSubmitMixin {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  Timer? _timer;
  int _cooldown = 0;
  bool _resending = false;

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final ok = await submit(
      formKey: _formKey,
      () => ref
          .read(authRepositoryProvider)
          .verifyEmailCode(email: widget.email, code: _code.text),
    );
    if (ok && mounted) {
      context.showSnack('Email verified — welcome to Landora!');
      context.goNamed(RouteNames.home);
    }
  }

  Future<void> _resend() async {
    if (_cooldown > 0 || _resending) return;
    setState(() => _resending = true);
    try {
      await ref
          .read(authRepositoryProvider)
          .resendVerificationEmail(widget.email);
      if (!mounted) return;
      context.showSnack('A new code is on its way.');
      _startCooldown();
    } catch (e) {
      if (mounted) context.showSnack(describeError(e), isError: true);
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  void _startCooldown() {
    setState(() => _cooldown = VerifyEmailScreen.resendCooldown);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || _cooldown <= 1) {
        t.cancel();
        if (mounted) setState(() => _cooldown = 0);
        return;
      }
      setState(() => _cooldown--);
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDemo = ref.watch(authRepositoryProvider) is MockAuthRepository;
    final email = widget.email.isEmpty ? 'your email' : widget.email;

    return AuthLayout(
      title: 'Verify your email',
      subtitle:
          'We sent a 6-digit code to $email. Enter it below, or tap the link in the email.',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
              decoration: BoxDecoration(
                color: context.tokens.subtleSurface,
                borderRadius: AppRadius.brLg,
              ),
              child: Icon(
                Icons.mark_email_unread_outlined,
                size: 44,
                color: context.colors.primary,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            if (isDemo) ...[
              const DemoNote(
                message:
                    'Demo mode — use code ${MockAuthRepository.demoVerificationCode}.',
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            if (errorMessage != null) ...[
              ErrorBanner(message: errorMessage!),
              const SizedBox(height: AppSpacing.lg),
            ],
            AppTextField(
              label: 'Verification code',
              hint: '6-digit code',
              controller: _code,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              prefixIcon: Icons.pin_outlined,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              maxLength: 6,
              validator: (v) =>
                  (v ?? '').length == 6 ? null : 'Enter the 6-digit code',
              onFieldSubmitted: (_) => _verify(),
            ),
            const SizedBox(height: AppSpacing.xl),
            AppButton(
              label: 'Verify email',
              expand: true,
              isLoading: isSubmitting,
              onPressed: _verify,
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton.text(
              label: _cooldown > 0
                  ? 'Resend code in ${_cooldown}s'
                  : 'Resend code',
              expand: true,
              isLoading: _resending,
              onPressed: _cooldown > 0 || widget.email.isEmpty ? null : _resend,
            ),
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
}
