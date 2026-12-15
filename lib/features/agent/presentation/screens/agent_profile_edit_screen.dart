import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/services/file_picker_service.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/feedback_widgets.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/models/agent_profile.dart';
import '../../../authentication/presentation/widgets/async_submit.dart';
import '../../../locations/presentation/widgets/location_selector.dart';
import '../../providers/agent_providers.dart';
import '../agent_shell.dart';
import '../widgets/agent_card.dart';

/// Validation for the agent's public profile.
abstract final class AgentProfileValidator {
  static const maxBio = 1200;

  static String? optionalPhone(String? v) =>
      (v?.trim() ?? '').isEmpty ? null : Validators.nigerianPhone(v);

  static String? optionalEmail(String? v) =>
      (v?.trim() ?? '').isEmpty ? null : Validators.email(v);

  static String? bio(String? v) {
    final value = v?.trim() ?? '';
    if (value.length > maxBio) return 'Keep your bio under $maxBio characters';
    return null;
  }
}

class AgentProfileEditScreen extends ConsumerWidget {
  const AgentProfileEditScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(myAgentProfileProvider);
    return AgentPage(
      title: 'Your profile',
      subtitle: 'This is what customers see on your listings and profile page.',
      child: profile.when(
        loading: () => const SkeletonBox(height: 420),
        error: (e, _) => InlineRetry(
          message: describeError(e),
          onRetry: () => ref.invalidate(myAgentProfileProvider),
        ),
        data: (p) => p == null
            ? const EmptyState(
                icon: Icons.person_off_outlined,
                title: 'No agent profile',
                message:
                    'Sign in with an agent account to manage a public profile.',
              )
            : _ProfileForm(profile: p),
      ),
    );
  }
}

class _ProfileForm extends ConsumerStatefulWidget {
  const _ProfileForm({required this.profile});
  final AgentProfile profile;

  @override
  ConsumerState<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<_ProfileForm>
    with AsyncSubmitMixin {
  final _formKey = GlobalKey<FormState>();
  late AgentProfile _profile = widget.profile;

  /// The profile as last saved, for spotting and discarding edits.
  late AgentProfile _saved = widget.profile;
  late final _name = TextEditingController(text: _profile.fullName);
  late final _agency = TextEditingController(text: _profile.agencyName ?? '');
  late final _bio = TextEditingController(text: _profile.bio ?? '');
  late final _phone = TextEditingController(text: _profile.phone ?? '');
  late final _whatsapp = TextEditingController(text: _profile.whatsapp ?? '');
  late final _email = TextEditingController(text: _profile.email ?? '');
  bool _uploading = false;

  List<TextEditingController> get _fields => [
    _name,
    _agency,
    _bio,
    _phone,
    _whatsapp,
    _email,
  ];

  @override
  void initState() {
    super.initState();
    for (final c in _fields) {
      c.addListener(_onEdited);
    }
  }

  void _onEdited() => setState(() {});

  bool get _dirty =>
      _name.text.trim() != _saved.fullName ||
      (_clean(_agency) ?? '') != (_saved.agencyName ?? '') ||
      (_clean(_bio) ?? '') != (_saved.bio ?? '') ||
      (_clean(_phone) ?? '') != (_saved.phone ?? '') ||
      (_clean(_whatsapp) ?? '') != (_saved.whatsapp ?? '') ||
      (_clean(_email) ?? '') != (_saved.email ?? '') ||
      _profile.state != _saved.state ||
      _profile.city != _saved.city;

  void _discard() {
    final s = _saved;
    setState(() {
      _profile = s;
      _name.text = s.fullName;
      _agency.text = s.agencyName ?? '';
      _bio.text = s.bio ?? '';
      _phone.text = s.phone ?? '';
      _whatsapp.text = s.whatsapp ?? '';
      _email.text = s.email ?? '';
    });
    _formKey.currentState?.reset();
  }

  @override
  void dispose() {
    for (final c in [_name, _agency, _bio, _phone, _whatsapp, _email]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _clean(TextEditingController c) =>
      c.text.trim().isEmpty ? null : c.text.trim();

  Future<void> _pickAvatar() async {
    setState(() => _uploading = true);
    try {
      final files = await ref
          .read(filePickerServiceProvider)
          .pickImages(limit: 2);
      if (files.isEmpty) return;
      final file = files.first;
      if (file.sizeInBytes > FilePickerService.maxImageBytes) {
        if (mounted) {
          context.showSnack('Choose a photo under 10 MB.', isError: true);
        }
        return;
      }
      final repo = ref.read(agentRepositoryProvider);
      final url = await repo.uploadAvatar(_profile.id, file);
      final saved = await repo.updateProfile(_profile.copyWith(avatarUrl: url));
      if (!mounted) return;
      setState(() {
        _profile = _profile.copyWith(avatarUrl: saved.avatarUrl);
        _saved = _saved.copyWith(avatarUrl: saved.avatarUrl);
      });
      ref.invalidate(myAgentProfileProvider);
      context.showSnack('Photo updated.');
    } catch (e) {
      if (mounted) context.showSnack(describeError(e), isError: true);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _save() => submit(() async {
    final saved = await ref
        .read(agentRepositoryProvider)
        .updateProfile(
          _profile.copyWith(
            fullName: _name.text.trim(),
            agencyName: _clean(_agency),
            bio: _clean(_bio),
            phone: _clean(_phone),
            whatsapp: _clean(_whatsapp),
            email: _clean(_email),
          ),
        );
    if (!mounted) return;
    setState(() {
      _profile = saved;
      _saved = saved;
    });
    ref
      ..invalidate(myAgentProfileProvider)
      ..invalidate(agentByIdProvider(saved.id));
    context.showSnack('Profile saved.');
  }, formKey: _formKey);

  @override
  Widget build(BuildContext context) {
    final p = _profile;
    const gap = SizedBox(height: AppSpacing.lg + 2);
    final twoUp = context.screenWidth >= 720;
    final dirty = _dirty;
    var step = 0;
    Widget staged(Widget child) => Reveal(
      delay: Duration(milliseconds: 45 * step++),
      offset: const Offset(0, 14),
      child: child,
    );

    Widget pair(Widget a, Widget b) => twoUp
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: a),
              const SizedBox(width: AppSpacing.lg),
              Expanded(child: b),
            ],
          )
        : Column(children: [a, gap, b]);

    final pad = context.isMobile ? AppSpacing.lg + 4 : AppSpacing.xxl;

    return Align(
      alignment: Alignment.topLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: Reveal(
          child: Container(
            padding: EdgeInsets.all(pad),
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
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Public profile',
                          style: context.text.titleLarge,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => context.pushNamed(
                          RouteNames.agentProfile,
                          pathParameters: {'id': p.id},
                        ),
                        iconAlignment: IconAlignment.end,
                        icon: const Icon(Icons.open_in_new_rounded, size: 16),
                        label: Text(
                          context.isMobile ? 'View' : 'View public profile',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      _AvatarEditor(
                        agent: p,
                        uploading: _uploading,
                        onTap: _uploading ? null : _pickAvatar,
                      ),
                      const SizedBox(width: AppSpacing.lg),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            PressScale(
                              child: OutlinedButton.icon(
                                key: const Key('change-avatar'),
                                onPressed: _uploading ? null : _pickAvatar,
                                style: OutlinedButton.styleFrom(
                                  shape: const StadiumBorder(),
                                  minimumSize: const Size(0, 46),
                                ),
                                icon: _uploading
                                    ? const SizedBox.square(
                                        dimension: 16,
                                        child:
                                            CircularProgressIndicator.adaptive(
                                              strokeWidth: 2,
                                            ),
                                      )
                                    : const Icon(
                                        Icons.file_upload_outlined,
                                        size: 18,
                                      ),
                                label: Text(
                                  p.avatarUrl == null
                                      ? 'Add photo'
                                      : 'Change photo',
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            AgentVerificationLabel(isVerified: p.isVerified),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Profile photos appear on your public profile (stored '
                    'publicly — anyone with the link can open them).',
                    style: context.text.bodySmall,
                  ),
                  if (!p.isVerified) ...[
                    const SizedBox(height: AppSpacing.md),
                    _VerifyNudge(
                      onTap: () =>
                          context.goNamed(RouteNames.agentVerification),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  AnimatedSize(
                    duration: AppDurations.medium,
                    child: errorMessage == null
                        ? const SizedBox(width: double.infinity)
                        : Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.lg,
                            ),
                            child: ErrorBanner(message: errorMessage!),
                          ),
                  ),
                  staged(
                    pair(
                      AppTextField(
                        label: 'Full name',
                        overlineLabel: true,
                        controller: _name,
                        textCapitalization: TextCapitalization.words,
                        validator: Validators.fullName,
                        fieldKey: const Key('agent-name'),
                      ),
                      AppTextField(
                        label: 'Agency (optional)',
                        overlineLabel: true,
                        controller: _agency,
                        hint: 'Leave blank if independent',
                        textCapitalization: TextCapitalization.words,
                      ),
                    ),
                  ),
                  gap,
                  staged(
                    pair(
                      AppTextField(
                        label: 'Phone number',
                        overlineLabel: true,
                        controller: _phone,
                        keyboardType: TextInputType.phone,
                        hint: '0803 000 0000',
                        validator: AgentProfileValidator.optionalPhone,
                        fieldKey: const Key('agent-phone'),
                      ),
                      AppTextField(
                        label: 'WhatsApp (optional)',
                        overlineLabel: true,
                        controller: _whatsapp,
                        keyboardType: TextInputType.phone,
                        hint: '0803 000 0000',
                        validator: AgentProfileValidator.optionalPhone,
                      ),
                    ),
                  ),
                  gap,
                  staged(
                    AppTextField(
                      label: 'Public email (optional)',
                      overlineLabel: true,
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      validator: AgentProfileValidator.optionalEmail,
                    ),
                  ),
                  gap,
                  staged(
                    AppTextField(
                      label: 'Biography',
                      overlineLabel: true,
                      controller: _bio,
                      hint:
                          'Areas you cover, property types you specialise in, '
                          'years of experience…',
                      maxLines: 6,
                      minLines: 4,
                      maxLength: AgentProfileValidator.maxBio,
                      showCounter: true,
                      validator: AgentProfileValidator.bio,
                      fieldKey: const Key('agent-bio'),
                    ),
                  ),
                  gap,
                  staged(
                    pair(
                      StateDropdown(
                        value: p.state,
                        overlineLabel: true,
                        onChanged: (s) => setState(
                          () => _profile = _profile.copyWith(
                            state: s,
                            city: s == p.state ? p.city : null,
                          ),
                        ),
                      ),
                      CityField(
                        state: p.state,
                        value: p.city,
                        label: 'City',
                        overlineLabel: true,
                        onChanged: (c) => setState(
                          () => _profile = _profile.copyWith(city: c),
                        ),
                        onPickedWithState: (city, state) => setState(
                          () => _profile = _profile.copyWith(
                            city: city,
                            state: state,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl + 4),
                  Wrap(
                    spacing: AppSpacing.md,
                    runSpacing: AppSpacing.md,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      AppButton(
                        key: const Key('save-agent-profile'),
                        label: 'Save changes',
                        isLoading: isSubmitting,
                        onPressed: isSubmitting || !dirty ? null : _save,
                      ),
                      AppButton.secondary(
                        label: 'Discard',
                        onPressed: isSubmitting || !dirty ? null : _discard,
                      ),
                      AnimatedOpacity(
                        duration: AppDurations.medium,
                        opacity: dirty ? 1 : 0,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: context.tokens.accent,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Unsaved changes',
                              style: context.text.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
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

/// Circular photo with a hover overlay; crossfades when the photo changes.
class _AvatarEditor extends StatefulWidget {
  const _AvatarEditor({
    required this.agent,
    required this.uploading,
    required this.onTap,
  });

  final AgentProfile agent;
  final bool uploading;
  final VoidCallback? onTap;

  @override
  State<_AvatarEditor> createState() => _AvatarEditorState();
}

class _AvatarEditorState extends State<_AvatarEditor> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    const size = 84.0;
    return Semantics(
      button: true,
      label: 'Change profile photo',
      child: MouseRegion(
        cursor: widget.onTap == null
            ? MouseCursor.defer
            : SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedScale(
            scale: _hover ? 1.04 : 1,
            duration: AppDurations.medium,
            curve: Curves.easeOutCubic,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: context.tokens.border, width: 1.5),
              ),
              child: ClipOval(
                child: SizedBox.square(
                  dimension: size,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      AnimatedSwitcher(
                        duration: AppDurations.slow,
                        child: AgentAvatar(
                          key: ValueKey(widget.agent.avatarUrl),
                          agent: widget.agent,
                          size: size,
                        ),
                      ),
                      AnimatedOpacity(
                        duration: AppDurations.medium,
                        opacity: _hover || widget.uploading ? 1 : 0,
                        child: ColoredBox(
                          color: const Color(0x66000000),
                          child: Center(
                            child: widget.uploading
                                ? const SizedBox.square(
                                    dimension: 22,
                                    child: CircularProgressIndicator.adaptive(
                                      strokeWidth: 2.2,
                                      valueColor: AlwaysStoppedAnimation(
                                        Colors.white,
                                      ),
                                    ),
                                  )
                                : const Icon(
                                    Icons.photo_camera_outlined,
                                    color: Colors.white,
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VerifyNudge extends StatelessWidget {
  const _VerifyNudge({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final gold = context.tokens.accent;
    return Material(
      color: gold.withValues(alpha: 0.1),
      borderRadius: AppRadius.brMd,
      child: InkWell(
        borderRadius: AppRadius.brMd,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Icon(Icons.verified_outlined, size: 18, color: gold),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    text: 'Your profile isn’t verified yet. ',
                    children: [
                      TextSpan(
                        text: 'Apply for verification',
                        style: TextStyle(
                          color: context.colors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  style: context.text.bodySmall?.copyWith(
                    color: context.tokens.textPrimary,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: context.tokens.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
