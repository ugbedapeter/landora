import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/feedback_widgets.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../locations/presentation/widgets/location_selector.dart';
import '../../domain/entities/registration_request.dart';
import '../../providers/auth_providers.dart';
import '../widgets/account_type_selector.dart';
import '../widgets/async_submit.dart';
import '../widgets/auth_layout.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key, this.initialRole = UserRole.customer});

  final UserRole initialRole;

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen>
    with AsyncSubmitMixin {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  late UserRole _role = widget.initialRole.isPublicRegistrationRole
      ? widget.initialRole
      : UserRole.customer;
  LocationSelection _location = (state: null, city: null, lga: null);
  String? _locationError;
  bool _acceptedTerms = false;
  bool _showTermsError = false;

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _register() async {
    setState(() {
      _showTermsError = !_acceptedTerms;
      _locationError = (_location.state ?? '').isEmpty
          ? 'Choose the state you live in or are searching'
          : null;
    });
    final formValid = _formKey.currentState?.validate() ?? false;
    if (!formValid || !_acceptedTerms || _locationError != null) return;

    final email = _email.text.trim();
    var needsVerification = true;
    final ok = await submit(() async {
      final result = await ref
          .read(authRepositoryProvider)
          .register(
            RegistrationRequest(
              fullName: _name.text,
              email: email,
              phone: _phone.text,
              password: _password.text,
              role: _role,
              state: _location.state!,
              city: _location.city ?? '',
            ),
          );
      needsVerification = result.needsEmailVerification;
    });
    // Without verification the user is signed in and the guard redirects.
    if (ok && needsVerification && mounted) {
      context.goNamed(
        RouteNames.verifyEmail,
        queryParameters: {'email': email},
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAgent = _role == UserRole.agent;

    return AuthLayout(
      title: 'Create your account',
      subtitle: isAgent
          ? 'List properties, reach serious buyers and tenants, and manage enquiries in one place.'
          : 'Save homes you love, message agents and book inspections.',
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('I am joining as', style: context.text.labelMedium),
              const SizedBox(height: AppSpacing.sm),
              AccountTypeSelector(
                value: _role,
                onChanged: (r) => setState(() => _role = r),
              ),
              const SizedBox(height: AppSpacing.xl),
              if (errorMessage != null) ...[
                ErrorBanner(message: errorMessage!),
                const SizedBox(height: AppSpacing.lg),
              ],
              AppTextField(
                label: 'Full name',
                hint: 'e.g. Adaeze Okafor',
                controller: _name,
                validator: Validators.fullName,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.words,
                prefixIcon: Icons.person_outline_rounded,
                autofillHints: const [AutofillHints.name],
              ),
              const SizedBox(height: AppSpacing.lg),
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
              AppTextField(
                label: 'Phone number',
                hint: '0803 123 4567',
                controller: _phone,
                validator: Validators.nigerianPhone,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                prefixIcon: Icons.phone_outlined,
                autofillHints: const [AutofillHints.telephoneNumber],
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[\d+\s-]')),
                ],
                maxLength: 17,
              ),
              const SizedBox(height: AppSpacing.lg),
              _LocationField(
                value: _location,
                error: _locationError,
                isAgent: isAgent,
                onChanged: (l) => setState(() {
                  _location = l;
                  if ((l.state ?? '').isNotEmpty) _locationError = null;
                }),
              ),
              const SizedBox(height: AppSpacing.lg),
              PasswordField(
                controller: _password,
                hint: 'At least 8 characters',
                validator: Validators.newPassword,
                textInputAction: TextInputAction.next,
                isNewPassword: true,
              ),
              const SizedBox(height: AppSpacing.lg),
              PasswordField(
                controller: _confirm,
                label: 'Confirm password',
                hint: 'Re-enter your password',
                validator: Validators.confirmPassword(() => _password.text),
                isNewPassword: true,
                onFieldSubmitted: (_) => _register(),
              ),
              const SizedBox(height: AppSpacing.md),
              _TermsCheckbox(
                value: _acceptedTerms,
                showError: _showTermsError,
                onChanged: (v) => setState(() {
                  _acceptedTerms = v;
                  if (v) _showTermsError = false;
                }),
              ),
              const SizedBox(height: AppSpacing.xl),
              AppButton(
                label: isAgent ? 'Create agent account' : 'Create account',
                expand: true,
                isLoading: isSubmitting,
                onPressed: _register,
              ),
              const SizedBox(height: AppSpacing.xl),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Already have an account?',
                    style: context.text.bodyMedium,
                  ),
                  TextButton(
                    onPressed: () =>
                        context.pushReplacementNamed(RouteNames.login),
                    child: const Text('Sign in'),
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

/// State and area, with a short note on why we ask.
class _LocationField extends StatelessWidget {
  const _LocationField({
    required this.value,
    required this.onChanged,
    required this.isAgent,
    this.error,
  });

  final LocationSelection value;
  final ValueChanged<LocationSelection> onChanged;
  final bool isAgent;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: context.tokens.subtleSurface.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: error != null ? context.colors.error : context.tokens.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.location_on_outlined,
                size: 18,
                color: context.colors.primary,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  isAgent ? 'Where you work. Explore opens on homes here.' : 'Where you live or want to live. Explore opens on homes here.',
                  style: context.text.bodySmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          LocationSelector(
            value: value,
            onChanged: onChanged,
            errors: {'state': ?error},
          ),
        ],
      ),
    );
  }
}

class _TermsCheckbox extends StatelessWidget {
  const _TermsCheckbox({
    required this.value,
    required this.showError,
    required this.onChanged,
  });

  final bool value;
  final bool showError;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () => onChanged(!value),
          borderRadius: BorderRadius.circular(8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox.adaptive(
                value: value,
                onChanged: (v) => onChanged(v ?? false),
              ),
              const Expanded(
                child: Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: _AgreementText(),
                ),
              ),
            ],
          ),
        ),
        if (showError)
          Padding(
            padding: const EdgeInsets.only(left: 12, top: 2),
            child: Text(
              'Please accept the terms to continue',
              style: context.text.bodySmall?.copyWith(
                color: context.colors.error,
              ),
            ),
          ),
      ],
    );
  }
}

/// "I agree to … Terms … and Privacy Policy", with both names as links
/// that open over the form (so nothing typed is lost).
class _AgreementText extends StatefulWidget {
  const _AgreementText();

  @override
  State<_AgreementText> createState() => _AgreementTextState();
}

class _AgreementTextState extends State<_AgreementText> {
  late final _terms = TapGestureRecognizer()
    ..onTap = () => context.pushNamed(RouteNames.terms);
  late final _privacy = TapGestureRecognizer()
    ..onTap = () => context.pushNamed(RouteNames.privacy);

  @override
  void dispose() {
    _terms.dispose();
    _privacy.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final link = context.text.bodySmall?.copyWith(
      color: context.colors.primary,
      fontWeight: FontWeight.w600,
      decoration: TextDecoration.underline,
      decorationColor: context.colors.primary.withValues(alpha: 0.4),
    );
    return Text.rich(
      TextSpan(
        style: context.text.bodySmall,
        children: [
          const TextSpan(text: 'I agree to Landora’s '),
          TextSpan(text: 'Terms of Service', style: link, recognizer: _terms),
          const TextSpan(text: ' and '),
          TextSpan(text: 'Privacy Policy', style: link, recognizer: _privacy),
          const TextSpan(text: '.'),
        ],
      ),
    );
  }
}
