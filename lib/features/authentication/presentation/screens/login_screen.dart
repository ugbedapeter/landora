import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/errors/failure.dart';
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

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with AsyncSubmitMixin {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    // On success the router guard moves the user on (to `from` or home).
    await submit(
      formKey: _formKey,
      () => ref
          .read(authRepositoryProvider)
          .signIn(email: _email.text, password: _password.text),
      onError: (e) {
        if (e is AuthFailure && e.code == 'email_not_confirmed' && mounted) {
          context.goNamed(
            RouteNames.verifyEmail,
            queryParameters: {'email': _email.text.trim()},
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDemo = ref.watch(isDemoAuthProvider);

    return AuthLayout(
      title: 'Welcome back',
      subtitle: 'Sign in to continue to your saved homes and conversations.',
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isDemo) ...[
                const DemoNote(
                  message:
                      'Demo mode — sign in with customer@landora.ng or agent@landora.ng, '
                      'password ${MockAuthRepository.demoPassword}.',
                ),
                const SizedBox(height: AppSpacing.xl),
              ],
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
                textInputAction: TextInputAction.next,
                prefixIcon: Icons.mail_outline_rounded,
                autofillHints: const [AutofillHints.email],
              ),
              const SizedBox(height: AppSpacing.lg),
              PasswordField(
                controller: _password,
                validator: Validators.loginPassword,
                onFieldSubmitted: (_) => _signIn(),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => context.pushNamed(RouteNames.forgotPassword),
                  child: const Text('Forgot password?'),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppButton(
                label: 'Sign in',
                expand: true,
                isLoading: isSubmitting,
                onPressed: _signIn,
              ),
              const SizedBox(height: AppSpacing.xl),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('New to Landora?', style: context.text.bodyMedium),
                  TextButton(
                    onPressed: () =>
                        context.pushReplacementNamed(RouteNames.register),
                    child: const Text('Create an account'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
