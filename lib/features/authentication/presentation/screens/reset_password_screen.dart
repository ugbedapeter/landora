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
import '../../providers/auth_providers.dart';
import '../widgets/async_submit.dart';
import '../widgets/auth_layout.dart';

/// Reached from the password-recovery email link.
class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen>
    with AsyncSubmitMixin {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final ok = await submit(
      formKey: _formKey,
      () => ref.read(authRepositoryProvider).updatePassword(_password.text),
    );
    if (!ok || !mounted) return;
    context.showSnack('Your password has been updated.');
    final signedIn = ref.read(currentUserProvider) != null;
    context.goNamed(signedIn ? RouteNames.home : RouteNames.login);
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      showBack: false,
      title: 'Choose a new password',
      subtitle: 'Use at least 8 characters with a mix of letters and numbers.',
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (errorMessage != null) ...[
                ErrorBanner(message: errorMessage!),
                const SizedBox(height: AppSpacing.lg),
              ],
              PasswordField(
                controller: _password,
                label: 'New password',
                hint: 'At least 8 characters',
                validator: Validators.newPassword,
                textInputAction: TextInputAction.next,
                isNewPassword: true,
              ),
              const SizedBox(height: AppSpacing.lg),
              PasswordField(
                controller: _confirm,
                label: 'Confirm new password',
                hint: 'Re-enter your new password',
                validator: Validators.confirmPassword(() => _password.text),
                isNewPassword: true,
                onFieldSubmitted: (_) => _save(),
              ),
              const SizedBox(height: AppSpacing.xl),
              AppButton(
                label: 'Update password',
                expand: true,
                isLoading: isSubmitting,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
