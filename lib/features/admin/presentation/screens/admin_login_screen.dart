import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/feedback_widgets.dart';
import '../../../../core/widgets/landora_logo.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../authentication/presentation/widgets/async_submit.dart';
import '../../../authentication/presentation/widgets/demo_credentials_note.dart';
import '../../../authentication/providers/auth_providers.dart';

/// Admin sign-in. Admin accounts are provisioned server-side; any non-admin
/// who signs in here is signed straight back out.
class AdminLoginScreen extends ConsumerStatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  ConsumerState<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends ConsumerState<AdminLoginScreen>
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
    await submit(formKey: _formKey, () async {
      final repo = ref.read(authRepositoryProvider);
      final user = await repo.signIn(
        email: _email.text,
        password: _password.text,
      );
      if (!user.isAdmin) {
        await repo.signOut();
        throw const AuthFailure(
          'This account does not have administrator access.',
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDemo = ref.watch(isDemoAuthProvider);
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppDimensions.maxFormWidth,
            ),
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.xxl),
              decoration: BoxDecoration(
                color: context.colors.surface,
                borderRadius: AppRadius.brXl,
                border: Border.all(color: context.tokens.border),
                boxShadow: AppShadows.md,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: LandoraLogo(size: 32),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Text('Admin console', style: context.text.headlineMedium),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Restricted to Landora staff.',
                      style: context.text.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    if (isDemo) ...[
                      const DemoNote(
                        message: 'Demo mode — admin@landora.ng / Password123',
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                    if (errorMessage != null) ...[
                      ErrorBanner(message: errorMessage!),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                    AppTextField(
                      label: 'Work email',
                      controller: _email,
                      validator: Validators.email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      prefixIcon: Icons.mail_outline_rounded,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    PasswordField(
                      controller: _password,
                      validator: Validators.loginPassword,
                      onFieldSubmitted: (_) => _signIn(),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    AppButton(
                      label: 'Sign in',
                      expand: true,
                      isLoading: isSubmitting,
                      onPressed: _signIn,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
