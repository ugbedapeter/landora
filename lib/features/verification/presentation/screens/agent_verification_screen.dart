import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/services/file_picker_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/feedback_widgets.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../shared/enums/verification_enums.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/models/verification.dart';
import '../../../agent/presentation/agent_shell.dart';
import '../../../agent/presentation/screens/agent_dashboard_screen.dart';
import '../../../agent/providers/agent_providers.dart';
import '../../../authentication/providers/auth_providers.dart';
import '../../../locations/presentation/widgets/location_selector.dart';
import '../../../platform/providers/platform_providers.dart';
import '../../domain/verification_validator.dart';
import '../../providers/verification_providers.dart';
import '../../../../core/widgets/adaptive.dart';
import '../../../../core/widgets/motion.dart';
import '../widgets/subscription_card.dart';

/// Stages of agent verification, shown as a timeline.
enum VerificationStage {
  application('Application', 'Choose a plan'),
  information('Information', 'Your details'),
  documents('Documents', 'Photo, ID and proof of address'),
  review('Admin review', 'Checked by Landora'),
  approval('Approval', 'Verified badge'),
  subscription('Active subscription', 'Paid plan');

  const VerificationStage(this.title, this.subtitle);
  final String title;
  final String subtitle;
}

class AgentVerificationScreen extends ConsumerWidget {
  const AgentVerificationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final application = ref.watch(myVerificationProvider);
    final profile = ref.watch(myAgentProfileProvider);
    final subscription = ref.watch(mySubscriptionProvider).value;

    return AgentPage(
      title: 'Agent verification',
      subtitle: 'Verified agents show a badge on their profile and listings, and appear in verified-only searches.',
      child: application.when(
        loading: () => const SkeletonBox(height: 320),
        error: (e, _) => InlineRetry(
          message: describeError(e),
          onRetry: () => ref.invalidate(myVerificationProvider),
        ),
        data: (app) {
          final isVerified = profile.value?.isVerified ?? false;
          final approved = app?.status == VerificationStatus.approved;
          // An approved application whose badge was removed (subscription
          // ended, or revoked by the Landora team) is paused, not verified.
          if (approved && !isVerified && !profile.hasValue) {
            return const SkeletonBox(height: 320);
          }
          final status = isVerified
              ? VerificationStatus.approved
              : (app?.status ?? VerificationStatus.notStarted);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isVerified)
                _ApprovedView(subscription: subscription)
              else if (approved)
                _PausedView(subscription: subscription)
              else if (status.isAwaitingAdmin)
                _UnderReviewView(application: app!)
              else
                _ApplicationFlow(existing: app),
            ],
          );
        },
      ),
    );
  }
}

class StageTimeline extends StatelessWidget {
  const StageTimeline({super.key, required this.current, this.completedUpTo});

  /// The stage in progress.
  final VerificationStage current;

  /// Stages before this index are shown as complete (defaults to [current]).
  final int? completedUpTo;

  @override
  Widget build(BuildContext context) {
    final done = completedUpTo ?? current.index;
    final items = [
      for (final s in VerificationStage.values)
        _StageDot(stage: s, complete: s.index < done, active: s == current),
    ];
    if (context.isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: items,
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [for (final i in items) Expanded(child: i)],
    );
  }
}

class _StageDot extends StatelessWidget {
  const _StageDot({
    required this.stage,
    required this.complete,
    required this.active,
  });

  final VerificationStage stage;
  final bool complete;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final color = complete
        ? AppColors.success
        : active
        ? context.colors.primary
        : context.tokens.border;
    final dot = CircleAvatar(
      radius: 14,
      backgroundColor: color,
      child: complete
          ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
          : Text(
              '${stage.index + 1}',
              style: context.text.labelSmall?.copyWith(
                color: active
                    ? context.colors.onPrimary
                    : context.tokens.textSecondary,
              ),
            ),
    );
    final label = Column(
      crossAxisAlignment: context.isMobile
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        Text(
          stage.title,
          style: context.text.labelLarge,
          textAlign: TextAlign.center,
        ),
        Text(
          stage.subtitle,
          style: context.text.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
    return Semantics(
      label:
          '${stage.title}: ${complete
              ? 'complete'
              : active
              ? 'in progress'
              : 'not started'}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.xs,
          horizontal: AppSpacing.xs,
        ),
        child: context.isMobile
            ? Row(
                children: [
                  dot,
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: label),
                ],
              )
            : Column(
                children: [
                  dot,
                  const SizedBox(height: AppSpacing.sm),
                  label,
                ],
              ),
      ),
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.xl),
    decoration: BoxDecoration(
      color: context.colors.surface,
      borderRadius: AppRadius.brLg,
      border: Border.all(color: context.tokens.border),
    ),
    child: child,
  );
}

class _ApprovedView extends StatelessWidget {
  const _ApprovedView({required this.subscription});
  final AgentSubscription? subscription;

  @override
  Widget build(BuildContext context) {
    final active =
        subscription?.effectiveStatus(DateTime.now()) ==
        SubscriptionStatus.active;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StageTimeline(
          current: VerificationStage.subscription,
          completedUpTo: active
              ? VerificationStage.values.length
              : VerificationStage.subscription.index,
        ),
        const SizedBox(height: AppSpacing.xl),
        _Box(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.verified_rounded, color: AppColors.success),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'You’re a verified agent',
                      style: context.text.titleLarge,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Your badge shows on your profile and every listing, and '
                'your listings rank above unverified agents’ in search.',
                style: context.text.bodyMedium,
              ),
            ],
          ),
        ),
        if (subscription case final sub?) ...[
          const SizedBox(height: AppSpacing.lg),
          Reveal(
            delay: const Duration(milliseconds: 120),
            child: SubscriptionCard(subscription: sub),
          ),
        ],
      ],
    );
  }
}

/// Approved before, but the badge is currently hidden.
class _PausedView extends ConsumerWidget {
  const _PausedView({required this.subscription});
  final AgentSubscription? subscription;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final support = ref.watch(platformSettingsProvider).value?.supportEmail;
    final reason = switch (subscription?.status) {
      SubscriptionStatus.cancelled =>
        'Your subscription was cancelled, so the verified badge is hidden '
            'from your profile and listings. It comes back as soon as your '
            'plan is reopened.',
      SubscriptionStatus.expired =>
        'Your subscription expired, so the verified badge is hidden from '
            'your profile and listings. Renew below and it comes back '
            'straight away.',
      _ =>
        'The Landora team removed your verified badge. Check your '
            'notifications for the reason.',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StageTimeline(
          current: VerificationStage.subscription,
          completedUpTo: VerificationStage.subscription.index,
        ),
        const SizedBox(height: AppSpacing.xl),
        _Box(
          key: const Key('verification-paused'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.pause_circle_outline_rounded,
                    color: AppColors.warning,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Your verified badge is paused',
                      style: context.text.titleLarge,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(reason, style: context.text.bodyMedium),
              const SizedBox(height: AppSpacing.lg),
              if (subscription == null)
                const _SummaryRow('Subscription', 'No subscription'),
              if (support != null && support.isNotEmpty)
                _SummaryRow('Support', support),
            ],
          ),
        ),
        if (subscription case final sub?) ...[
          const SizedBox(height: AppSpacing.lg),
          Reveal(
            delay: const Duration(milliseconds: 120),
            child: SubscriptionCard(subscription: sub),
          ),
        ],
      ],
    );
  }
}

class _UnderReviewView extends ConsumerWidget {
  const _UnderReviewView({required this.application});
  final VerificationApplication application;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plans = ref.watch(subscriptionPlansProvider).value ?? const [];
    final plan = plans.where((p) => p.id == application.planId).firstOrNull;
    final a = application;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const StageTimeline(current: VerificationStage.review),
        const SizedBox(height: AppSpacing.xl),
        _Box(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.hourglass_top_rounded,
                    color: AppColors.warning,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Your application is ${a.status.label.toLowerCase()}',
                      style: context.text.titleLarge,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'A member of the Landora team will review your details and documents. '
                'Verification is never automatic; you’ll see the outcome here.',
                style: context.text.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.lg),
              _SummaryRow(
                'Submitted',
                a.submittedAt == null
                    ? '—'
                    : Formatters.dateTime(a.submittedAt!),
              ),
              _SummaryRow(
                'Plan',
                plan == null ? '—' : '${plan.name} · ${planPrice(plan)}',
              ),
              _SummaryRow('Legal name', a.legalName),
              if (a.businessName?.isNotEmpty ?? false)
                _SummaryRow('Business', a.businessName!),
              _SummaryRow('Documents', '${a.documents.length} uploaded'),
            ],
          ),
        ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 140, child: Text(label, style: context.text.bodySmall)),
        Expanded(child: Text(value, style: context.text.bodyMedium)),
      ],
    ),
  );
}

/// Plan → information → documents → review and submit.
class _ApplicationFlow extends ConsumerStatefulWidget {
  const _ApplicationFlow({required this.existing});
  final VerificationApplication? existing;

  @override
  ConsumerState<_ApplicationFlow> createState() => _ApplicationFlowState();
}

class _ApplicationFlowState extends ConsumerState<_ApplicationFlow> {
  final _formKey = GlobalKey<FormState>();
  late VerificationApplication _draft;
  late int _step;
  bool _busy = false;

  /// The passport photo picked in this session, shown until the uploaded
  /// copy's preview loads.
  Uint8List? _photoBytes;
  String? _error;
  String? _stateError;

  late final TextEditingController _legalName;
  late final TextEditingController _business;
  late final TextEditingController _cac;
  late final TextEditingController _idNumber;
  late final TextEditingController _phone;
  late final TextEditingController _address;

  @override
  void initState() {
    super.initState();
    final user = ref.read(currentUserProvider);
    _draft =
        widget.existing ??
        VerificationApplication(
          id: '',
          agentId: user?.id ?? '',
          legalName: user?.fullName ?? '',
          phone: user?.phone ?? '',
        );
    // Resume where the agent left off.
    _step = widget.existing == null
        ? 0
        : _draft.planId == null
        ? 0
        : VerificationValidator.submitErrors(_draft).isEmpty
        ? 3
        : 1;
    _legalName = TextEditingController(text: _draft.legalName);
    _business = TextEditingController(text: _draft.businessName ?? '');
    _cac = TextEditingController(text: _draft.cacNumber ?? '');
    _idNumber = TextEditingController(text: _draft.idNumber);
    _phone = TextEditingController(text: _draft.phone);
    _address = TextEditingController(text: _draft.officeAddress);
  }

  @override
  void dispose() {
    for (final c in [
      _legalName,
      _business,
      _cac,
      _idNumber,
      _phone,
      _address,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  VerificationApplication _withFields() => _draft.copyWith(
    legalName: _legalName.text.trim(),
    businessName: _business.text.trim().isEmpty ? null : _business.text.trim(),
    cacNumber: _cac.text.trim().isEmpty ? null : _cac.text.trim(),
    idNumber: _idNumber.text.trim(),
    phone: _phone.text.trim(),
    officeAddress: _address.text.trim(),
  );

  Future<void> _run(
    Future<VerificationApplication> Function() action, {
    int? thenStep,
    String? success,
  }) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final updated = await action();
      if (!mounted) return;
      setState(() {
        _draft = updated;
        if (thenStep != null) _step = thenStep;
      });
      if (success != null) context.showSnack(success);
    } catch (e) {
      if (mounted) setState(() => _error = describeError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveInformation() async {
    final valid = _formKey.currentState?.validate() ?? false;
    setState(
      () => _stateError = _draft.state == null
          ? 'Choose the state you operate in'
          : null,
    );
    if (!valid || _draft.state == null) return;
    await _run(
      () => ref
          .read(verificationRepositoryProvider)
          .saveApplication(_withFields()),
      thenStep: 2,
    );
    ref.invalidate(myVerificationProvider);
  }

  /// Passport photograph: the front camera on phones, or a saved photo.
  Future<void> _addPassportPhoto() async {
    var camera = false;
    if (context.isMobile && !kIsWeb) {
      final choice = await showChoiceSheet<bool>(
        context,
        title: 'Passport photograph',
        message: 'A clear photo of your face on a plain background.',
        actions: const [
          SheetAction(
            key: Key('passport-camera'),
            label: 'Take a photo',
            value: true,
            icon: Icons.photo_camera_front_outlined,
          ),
          SheetAction(
            key: Key('passport-gallery'),
            label: 'Choose from library',
            value: false,
            icon: Icons.photo_library_outlined,
          ),
        ],
      );
      if (choice == null) return;
      camera = choice;
    }
    final PickedFile? file;
    try {
      file = await ref
          .read(filePickerServiceProvider)
          .pickImage(camera: camera, frontCamera: true, maxWidth: 1200);
    } catch (_) {
      if (mounted) {
        context.showSnack(
          camera ? 'Couldn’t open the camera.' : 'Couldn’t open your photos.',
          isError: true,
        );
      }
      return;
    }
    if (file == null || !mounted) return;
    final picked = file;
    await _run(
      () => ref
          .read(verificationRepositoryProvider)
          .uploadDocument(
            _draft.agentId,
            VerificationDocumentType.passportPhoto,
            picked,
          ),
      success: 'Passport photograph added.',
    );
    if (mounted && _error == null) {
      setState(() => _photoBytes = picked.bytes);
    }
  }

  Future<void> _upload(VerificationDocumentType type) async {
    final file = await ref.read(filePickerServiceProvider).pickDocument();
    if (file == null) return;
    await _run(
      () => ref
          .read(verificationRepositoryProvider)
          .uploadDocument(_draft.agentId, type, file),
      success: '${type.label} uploaded.',
    );
  }

  Future<void> _submit() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Submit for review?',
      message:
          'The Landora team will review your details and documents. You won’t be able to edit '
          'your application while it’s being reviewed. No payment is taken now.',
      confirmLabel: 'Submit',
    );
    if (!confirmed) return;
    await _run(
      () => ref.read(verificationRepositoryProvider).submit(_draft.agentId),
    );
    ref
      ..invalidate(myVerificationProvider)
      ..invalidate(agentVerificationStatusProvider);
  }

  @override
  Widget build(BuildContext context) {
    final stage = switch (_step) {
      0 => VerificationStage.application,
      1 => VerificationStage.information,
      2 => VerificationStage.documents,
      _ => VerificationStage.review,
    };
    final body = switch (_step) {
      0 => _planStep(),
      1 => _infoStep(),
      2 => _documentsStep(),
      _ => _reviewStep(),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StageTimeline(
          current: stage,
          completedUpTo: _step == 3 ? 3 : stage.index,
        ),
        const SizedBox(height: AppSpacing.xl),
        if (_draft.status == VerificationStatus.rejected) ...[
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: context.colors.error.withValues(alpha: 0.08),
              borderRadius: AppRadius.brMd,
            ),
            child: Text(
              'Changes requested${_draft.reviewNote == null ? '' : ': ${_draft.reviewNote}'}. '
              'Update your application and submit it again.',
              style: context.text.bodyMedium,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (_error != null) ...[
          ErrorBanner(message: _error!),
          const SizedBox(height: AppSpacing.lg),
        ],
        _Box(child: body),
      ],
    );
  }

  Widget _stepHeader(String title, String subtitle) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: context.text.titleLarge),
      const SizedBox(height: AppSpacing.xs),
      Text(subtitle, style: context.text.bodyMedium),
      const SizedBox(height: AppSpacing.xl),
    ],
  );

  Widget _nav({
    required VoidCallback? onNext,
    String nextLabel = 'Continue',
    bool showBack = true,
  }) {
    final back = showBack && _step > 0
        ? AppButton.text(
            label: 'Back',
            icon: Icons.arrow_back_rounded,
            onPressed: _busy ? null : () => setState(() => _step--),
          )
        : null;
    final next = AppButton(
      label: nextLabel,
      isLoading: _busy,
      onPressed: _busy ? null : onNext,
    );
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl),
      child: LayoutBuilder(
        // Narrow phones stack the buttons so long labels never clip:
        // "Back" beside "Save and continue" needs about 400px.
        builder: (context, constraints) => constraints.maxWidth < 420
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  next,
                  if (back != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    back,
                  ],
                ],
              )
            : Row(children: [?back, const Spacer(), next]),
      ),
    );
  }

  Widget _planStep() {
    final plans = ref.watch(subscriptionPlansProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepHeader(
          'Choose a plan',
          'You won’t be charged now. Payment is arranged after the Landora team approves your application.',
        ),
        plans.when(
          loading: () => const SkeletonBox(height: 120),
          error: (e, _) => InlineRetry(
            message: describeError(e),
            onRetry: () => ref.invalidate(subscriptionPlansProvider),
          ),
          data: (items) => items.isEmpty
              ? Text(
                  'Plans will be published soon.',
                  style: context.text.bodyMedium,
                )
              : Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.md,
                  children: [
                    for (final p in items)
                      SizedBox(
                        width: context.isMobile ? double.infinity : 300,
                        child: _PlanCard(
                          plan: p,
                          selected: _draft.planId == p.id,
                          onTap: () => setState(
                            () => _draft = _draft.copyWith(planId: p.id),
                          ),
                        ),
                      ),
                  ],
                ),
        ),
        _nav(
          onNext: _draft.planId == null
              ? null
              : () => setState(() => _step = 1),
          showBack: false,
        ),
      ],
    );
  }

  Widget _infoStep() {
    final kind = _draft.idKind;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _stepHeader(
            'Your information',
            'Use the details on your ID and business registration.',
          ),
          AppTextField(
            label: 'Full legal name',
            controller: _legalName,
            textCapitalization: TextCapitalization.words,
            validator: VerificationValidator.legalName,
            fieldKey: const Key('verification-legal-name'),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            label: 'Business or agency name (optional)',
            controller: _business,
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            label: 'CAC registration number (optional)',
            controller: _cac,
            hint: 'RC1234567 or BN1234567',
            validator: VerificationValidator.cacNumber,
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('ID type', style: context.text.labelMedium),
          const SizedBox(height: AppSpacing.sm),
          DropdownButtonFormField<IdDocumentKind>(
            key: ValueKey('id-kind-$kind'),
            initialValue: kind,
            isExpanded: true,
            hint: const Text('Select ID type'),
            validator: VerificationValidator.idKind,
            items: [
              for (final k in IdDocumentKind.values)
                DropdownMenuItem(value: k, child: Text(k.label)),
            ],
            onChanged: (k) =>
                setState(() => _draft = _withFields().copyWith(idKind: k)),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            label: 'ID number',
            controller: _idNumber,
            keyboardType: kind == IdDocumentKind.nin
                ? TextInputType.number
                : TextInputType.text,
            validator: (v) => VerificationValidator.idNumber(v, _draft.idKind),
            fieldKey: const Key('verification-id-number'),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            label: 'Phone number',
            controller: _phone,
            keyboardType: TextInputType.phone,
            hint: '0803 000 0000',
            validator: VerificationValidator.phone,
          ),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            label: 'Office or business address',
            controller: _address,
            textCapitalization: TextCapitalization.words,
            validator: VerificationValidator.officeAddress,
          ),
          const SizedBox(height: AppSpacing.lg),
          LocationSelector(
            value: (state: _draft.state, city: _draft.city, lga: null),
            stacked: false,
            errors: {'state': ?_stateError},
            onChanged: (l) => setState(() {
              _draft = _withFields().copyWith(state: l.state, city: l.city);
              if (l.state != null) _stateError = null;
            }),
          ),
          _nav(onNext: _saveInformation, nextLabel: 'Save and continue'),
        ],
      ),
    );
  }

  Widget _documentsStep() {
    const hint =
        'PDF, JPG or PNG, up to 10 MB. '
        'Documents are stored privately and only seen by the Landora review team.';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepHeader('Supporting documents', hint),
        _PassportPhotoCard(
          document: _draft.documentOf(VerificationDocumentType.passportPhoto),
          localBytes: _photoBytes,
          busy: _busy,
          onAdd: _addPassportPhoto,
          onRemove: (doc) async {
            await _run(
              () => ref
                  .read(verificationRepositoryProvider)
                  .removeDocument(_draft.agentId, doc.id),
            );
            if (mounted) setState(() => _photoBytes = null);
          },
        ),
        const SizedBox(height: AppSpacing.md),
        for (final type in VerificationDocumentType.values.where(
          (t) => !t.isPhoto,
        )) ...[
          _DocumentRow(
            type: type,
            document: _draft.documentOf(type),
            busy: _busy,
            onUpload: () => _upload(type),
            onRemove: (doc) => _run(
              () => ref
                  .read(verificationRepositoryProvider)
                  .removeDocument(_draft.agentId, doc.id),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        _nav(
          onNext: _draft.hasRequiredDocuments
              ? () => setState(() => _step = 3)
              : null,
        ),
      ],
    );
  }

  Widget _reviewStep() {
    final errors = VerificationValidator.submitErrors(_draft);
    final plans = ref.watch(subscriptionPlansProvider).value ?? const [];
    final plan = plans.where((p) => p.id == _draft.planId).firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepHeader(
          'Review and submit',
          'Check your details. Approval is a manual review by the Landora team.',
        ),
        _SummaryRow(
          'Plan',
          plan == null ? '—' : '${plan.name} · ${planPrice(plan)}',
        ),
        _SummaryRow('Legal name', _draft.legalName),
        if (_draft.businessName != null)
          _SummaryRow('Business', _draft.businessName!),
        if (_draft.cacNumber != null)
          _SummaryRow('CAC number', _draft.cacNumber!),
        _SummaryRow(
          'ID',
          '${_draft.idKind?.label ?? '—'} · ${_draft.idNumber}',
        ),
        _SummaryRow('Phone', _draft.phone),
        _SummaryRow(
          'Address',
          [
            _draft.officeAddress,
            _draft.city,
            _draft.state,
          ].whereType<String>().where((s) => s.isNotEmpty).join(', '),
        ),
        _SummaryRow(
          'Documents',
          [for (final d in _draft.documents) d.type.label].join(', '),
        ),
        if (errors.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          for (final e in errors)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 16,
                    color: context.colors.error,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: Text(e, style: context.text.bodySmall)),
                ],
              ),
            ),
        ],
        _nav(
          onNext: errors.isEmpty ? _submit : null,
          nextLabel: 'Submit for review',
        ),
      ],
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.plan,
    required this.selected,
    required this.onTap,
  });

  final SubscriptionPlan plan;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? context.tokens.subtleSurface : context.colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.brLg,
        side: BorderSide(
          color: selected ? context.colors.primary : context.tokens.border,
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        key: Key('plan-${plan.id}'),
        borderRadius: AppRadius.brLg,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(plan.name, style: context.text.titleMedium),
                  ),
                  Icon(
                    selected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    color: selected
                        ? context.colors.primary
                        : context.tokens.textSecondary,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(planPrice(plan), style: context.text.headlineSmall),
              const SizedBox(height: AppSpacing.sm),
              Text(
                // Benefits are only shown once Landora publishes them.
                plan.description ??
                    'Plan details will be confirmed by Landora before payment.',
                style: context.text.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DocumentRow extends StatelessWidget {
  const _DocumentRow({
    required this.type,
    required this.document,
    required this.busy,
    required this.onUpload,
    required this.onRemove,
  });

  final VerificationDocumentType type;
  final VerificationDocument? document;
  final bool busy;
  final VoidCallback onUpload;
  final ValueChanged<VerificationDocument> onRemove;

  @override
  Widget build(BuildContext context) {
    final doc = document;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        borderRadius: AppRadius.brMd,
        border: Border.all(color: context.tokens.border),
      ),
      child: Row(
        children: [
          Icon(
            doc == null ? Icons.upload_file_rounded : Icons.task_alt_rounded,
            color: doc == null
                ? context.tokens.textSecondary
                : AppColors.success,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${type.label}${type.required ? '' : ' (optional)'}',
                  style: context.text.titleSmall,
                ),
                Text(
                  doc?.fileName ??
                      (type.required ? 'Required' : 'Not uploaded'),
                  style: context.text.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (doc != null)
            IconButton(
              tooltip: 'Remove',
              onPressed: busy ? null : () => onRemove(doc),
              icon: const Icon(Icons.delete_outline_rounded),
            ),
          TextButton(
            onPressed: busy ? null : onUpload,
            child: Text(doc == null ? 'Upload' : 'Replace'),
          ),
        ],
      ),
    );
  }
}

/// The agent's passport photograph, with a round preview and guidance.
class _PassportPhotoCard extends ConsumerWidget {
  const _PassportPhotoCard({
    required this.document,
    required this.localBytes,
    required this.busy,
    required this.onAdd,
    required this.onRemove,
  });

  final VerificationDocument? document;
  final Uint8List? localBytes;
  final bool busy;
  final VoidCallback onAdd;
  final ValueChanged<VerificationDocument> onRemove;

  static const _tips = [
    'A recent photo of your face, looking at the camera',
    'Plain, light background and good lighting',
    'No hat, sunglasses or filters',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final doc = document;
    final bytes = localBytes;
    final url = doc == null || bytes != null
        ? null
        : ref.watch(verificationDocumentUrlProvider(doc)).value;
    final Widget avatar = bytes != null
        ? Image.memory(bytes, fit: BoxFit.cover, key: const ValueKey('local'))
        : url != null
        ? AppNetworkImage(url, key: ValueKey(url))
        : ColoredBox(
            key: ValueKey(doc == null ? 'empty' : 'uploaded'),
            color: context.tokens.subtleSurface,
            child: Icon(
              doc == null
                  ? Icons.person_outline_rounded
                  : Icons.task_alt_rounded,
              size: 40,
              color: doc == null ? context.colors.primary : AppColors.success,
            ),
          );

    final photo = SizedBox.square(
      dimension: 96,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: doc == null ? context.tokens.border : AppColors.success,
            width: 2,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: ClipOval(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              transitionBuilder: (child, a) => FadeTransition(
                opacity: a,
                child: ScaleTransition(
                  scale: Tween(begin: 0.85, end: 1.0).animate(a),
                  child: child,
                ),
              ),
              child: SizedBox.expand(key: avatar.key, child: avatar),
            ),
          ),
        ),
      ),
    );

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Passport photograph', style: context.text.titleSmall),
        Text(
          doc == null ? 'Required' : 'Added · only the review team sees it',
          style: context.text.bodySmall?.copyWith(
            color: doc == null ? null : AppColors.success,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final tip in _tips)
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.check_rounded,
                  size: 14,
                  color: context.tokens.textSecondary,
                ),
                const SizedBox(width: 6),
                Expanded(child: Text(tip, style: context.text.bodySmall)),
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilledButton.tonalIcon(
              key: const Key('passport-photo'),
              onPressed: busy ? null : onAdd,
              icon: const Icon(Icons.photo_camera_front_outlined, size: 18),
              label: Text(doc == null ? 'Add photo' : 'Replace'),
            ),
            if (doc != null)
              TextButton(
                onPressed: busy ? null : () => onRemove(doc),
                child: const Text('Remove'),
              ),
          ],
        ),
      ],
    );

    return Container(
      key: const Key('passport-photo-card'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: AppRadius.brMd,
        border: Border.all(
          color: doc == null
              ? context.colors.primary.withValues(alpha: 0.35)
              : context.tokens.border,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, c) => c.maxWidth < 360
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  photo,
                  const SizedBox(height: AppSpacing.md),
                  details,
                ],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  photo,
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(child: details),
                ],
              ),
      ),
    );
  }
}
