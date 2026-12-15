import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/feedback_widgets.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../core/widgets/responsive_layout.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../authentication/presentation/widgets/async_submit.dart';
import '../../../authentication/providers/auth_providers.dart';
import '../../../locations/presentation/widgets/location_selector.dart';

/// Edit name, phone and location. Email and role are shown read-only: role can't be
/// changed by the user, and email changes need re-verification.
class CustomerProfileScreen extends ConsumerStatefulWidget {
  const CustomerProfileScreen({super.key});

  @override
  ConsumerState<CustomerProfileScreen> createState() =>
      _CustomerProfileScreenState();
}

class _CustomerProfileScreenState extends ConsumerState<CustomerProfileScreen>
    with AsyncSubmitMixin {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: ref.read(currentUserProvider)?.fullName ?? '',
  );
  late final _phone = TextEditingController(
    text: ref.read(currentUserProvider)?.phone ?? '',
  );

  late LocationSelection _location = (
    state: ref.read(currentUserProvider)?.state,
    city: ref.read(currentUserProvider)?.city,
    lga: null,
  );

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() => submit(() async {
    await ref
        .read(authRepositoryProvider)
        .updateProfile(
          fullName: _name.text,
          phone: _phone.text,
          state: _location.state ?? '',
          city: _location.city ?? '',
        );
    if (mounted) context.showSnack('Profile updated.');
  }, formKey: _formKey);

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        leading: BackButton(
          onPressed: () => context.canPop()
              ? context.pop()
              : context.goNamed(RouteNames.account),
        ),
      ),
      body: SingleChildScrollView(
        child: ContentContainer(
          maxWidth: 560,
          verticalPadding: AppSpacing.xl,
          child: Form(
            key: _formKey,
            child: Reveal(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (errorMessage != null) ...[
                    ErrorBanner(message: errorMessage!),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  AppTextField(
                    label: 'Full name',
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    validator: Validators.fullName,
                    autofillHints: const [AutofillHints.name],
                    fieldKey: const Key('profile-name'),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: 'Phone number',
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    hint: '0803 000 0000',
                    validator: Validators.nigerianPhone,
                    autofillHints: const [AutofillHints.telephoneNumber],
                    fieldKey: const Key('profile-phone'),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  LocationSelector(
                    value: _location,
                    onChanged: (l) => setState(() => _location = l),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Text(
                      'Explore opens on homes in this location.',
                      style: context.text.bodySmall,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: 'Email',
                    initialValue: user?.email ?? '',
                    enabled: false,
                    helperText:
                        'Contact support to change the email on your account.',
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: 'Account type',
                    initialValue: user?.role.label ?? '',
                    enabled: false,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AppButton(
                    label: 'Save changes',
                    isLoading: isSubmitting,
                    expand: true,
                    onPressed: _save,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
