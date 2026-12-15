import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/feedback_widgets.dart';
import '../../../../shared/enums/listing_status.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../agent/providers/agent_providers.dart';
import '../../../authentication/providers/auth_providers.dart';
import '../../../properties/presentation/screens/property_details_screen.dart';
import '../../../properties/presentation/widgets/property_card.dart';
import '../../../properties/providers/property_providers.dart';
import '../../domain/entities/listing_input.dart';
import '../../domain/listing_validator.dart';
import '../../providers/listing_providers.dart';
import '../widgets/listing_form_steps.dart';
import '../widgets/listing_image_manager.dart';
import '../widgets/listing_status_chip.dart';
import '../../../../core/widgets/adaptive.dart';

/// Add or edit a listing. Loads the listing for edits, then hands over to
/// [ListingEditor].
class ListingEditorScreen extends ConsumerWidget {
  const ListingEditorScreen({super.key, this.listingId, this.initialStep = 0});

  final String? listingId;
  final int initialStep;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = listingId;
    if (id == null) {
      return ListingEditor(
        initial: const ListingInput(),
        initialStep: initialStep,
      );
    }
    final listing = ref.watch(myListingProvider(id));
    return listing.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator.adaptive()),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: EmptyState(
          icon: Icons.home_work_outlined,
          title: 'Listing not found',
          message: describeError(e),
          actionLabel: 'Back to listings',
          onAction: () => context.goNamed(RouteNames.agentListings),
        ),
      ),
      data: (p) => p.status.isEditableByAgent
          ? ListingEditor(
              key: ValueKey(p.id),
              initial: ListingInput.fromProperty(p),
              initialStep: initialStep,
            )
          : Scaffold(
              appBar: AppBar(),
              body: EmptyState(
                icon: Icons.lock_outline_rounded,
                title: '${p.status.label} listings can’t be edited',
                message: 'Archive it, then restore it as a draft to relist.',
                actionLabel: 'Back to listings',
                onAction: () => context.goNamed(RouteNames.agentListings),
              ),
            ),
    );
  }
}

class ListingEditor extends ConsumerStatefulWidget {
  const ListingEditor({super.key, required this.initial, this.initialStep = 0});

  final ListingInput initial;
  final int initialStep;

  @override
  ConsumerState<ListingEditor> createState() => _ListingEditorState();
}

class _ListingEditorState extends ConsumerState<ListingEditor> {
  late ListingInput _input = widget.initial;
  late int _step = widget.initialStep.clamp(0, ListingStep.values.length - 1);
  Map<String, String> _errors = const {};
  final _visited = <ListingStep>{};
  final _scroll = ScrollController();
  bool _saving = false;

  /// Photos uploaded so far during a save, as (done, total).
  (int, int)? _upload;
  bool _dirty = false;
  String? _error;

  ListingStep get _current => ListingStep.values[_step];
  bool get _isLast => _step == ListingStep.values.length - 1;

  @override
  void initState() {
    super.initState();
    _visited.add(_current);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _update(ListingChange change) => _set(change(_input));

  void _set(ListingInput next) => setState(() {
    _input = next;
    _dirty = true;
    // Once errors are showing, re-check as the user fixes them.
    if (_errors.isNotEmpty) {
      _errors = ListingValidator.stepErrors(_current, next);
    }
  });

  void _goTo(int index) {
    if (index < 0 || index >= ListingStep.values.length) return;
    setState(() {
      _step = index;
      _errors = const {};
      _visited.add(_current);
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _next() {
    final errors = ListingValidator.stepErrors(_current, _input);
    if (errors.isNotEmpty) {
      setState(() => _errors = errors);
      return;
    }
    _goTo(_step + 1);
  }

  Future<void> _save({required bool submit}) async {
    final user = ref.read(currentUserProvider);
    if (user == null || _saving) return;

    if (submit) {
      for (final s in ListingStep.values) {
        final errors = ListingValidator.stepErrors(s, _input);
        if (errors.isNotEmpty) {
          _goTo(s.index);
          setState(() => _errors = errors);
          context.showSnack('Complete “${s.title}” before submitting.');
          return;
        }
      }
      if (_input.images.length < ListingValidator.minImagesToSubmit) {
        _goTo(ListingStep.images.index);
        setState(
          () => _errors = {
            'images':
                'Add at least ${ListingValidator.minImagesToSubmit} photos to submit',
          },
        );
        return;
      }
    } else {
      final errors = ListingValidator.draftErrors(_input);
      if (errors.isNotEmpty) {
        context.showSnack(errors.first);
        if (_input.title.trim().length < 3 || _input.category == null) {
          _goTo(ListingStep.basics.index);
        } else {
          _goTo(ListingStep.transaction.index);
        }
        return;
      }
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final wasNew = _input.isNew;
      final saved = await ref
          .read(agentListingRepositoryProvider)
          .save(
            user.id,
            _input,
            submit: submit,
            onProgress: (done, total) {
              if (mounted) setState(() => _upload = (done, total));
            },
          );
      ref
        ..invalidate(myListingsProvider)
        ..invalidate(myListingProvider(saved.id))
        ..invalidate(featuredPropertiesProvider)
        ..invalidate(recentPropertiesProvider);
      if (!mounted) return;
      _dirty = false;
      if (submit) {
        context.showSnack(
          'Submitted for review. It goes live once the Landora team approves it.',
        );
        context.goNamed(RouteNames.agentListings);
        return;
      }
      context.showSnack(
        saved.status == ListingStatus.pendingReview
            ? 'Changes saved and sent for review.'
            : 'Draft saved.',
      );
      if (wasNew) {
        // Move to the edit URL so a refresh keeps working on this listing.
        context.go(RoutePaths.editListing(saved.id), extra: _step);
      } else {
        setState(() => _input = ListingInput.fromProperty(saved));
      }
    } catch (e) {
      if (mounted) setState(() => _error = describeError(e));
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
          _upload = null;
        });
      }
    }
  }

  Future<void> _exit() async {
    if (_dirty) {
      final discard = await showConfirmDialog(
        context,
        title: 'Discard changes?',
        message: 'You have unsaved changes. Save a draft to keep them.',
        confirmLabel: 'Discard',
        cancelLabel: 'Keep editing',
        destructive: true,
      );
      if (!discard) return;
    }
    if (mounted) context.goNamed(RouteNames.agentListings);
  }

  Widget _stepBody() {
    final errors = _errors;
    return switch (_current) {
      ListingStep.basics => BasicsStep(
        input: _input,
        errors: errors,
        onChanged: _update,
      ),
      ListingStep.transaction => TransactionStep(
        input: _input,
        errors: errors,
        onChanged: _update,
      ),
      ListingStep.pricing => PricingStep(
        input: _input,
        errors: errors,
        onChanged: _update,
      ),
      ListingStep.location => LocationStep(
        input: _input,
        errors: errors,
        onChanged: _update,
      ),
      ListingStep.specifications => SpecificationsStep(
        input: _input,
        errors: errors,
        onChanged: _update,
      ),
      ListingStep.amenities => AmenitiesStep(
        input: _input,
        errors: errors,
        onChanged: _update,
      ),
      ListingStep.images => ListingImageManager(
        input: _input,
        onChanged: _set,
        error: errors['images'],
      ),
      ListingStep.preview => _PreviewStep(
        input: _input,
        onEditStep: (s) => _goTo(s.index),
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = context.isDesktop;
    final wasPublished = widget.initial.status == ListingStatus.published;

    final content = SingleChildScrollView(
      controller: _scroll,
      padding: EdgeInsets.fromLTRB(
        context.pageGutter,
        AppSpacing.xl,
        context.pageGutter,
        AppSpacing.huge,
      ),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: listingFormMaxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!isDesktop) _MobileProgress(step: _current),
              Text(_current.title, style: context.text.headlineSmall),
              const SizedBox(height: AppSpacing.xs),
              Text(_current.subtitle, style: context.text.bodyMedium),
              const SizedBox(height: AppSpacing.xl),
              if (wasPublished) ...[
                const _Notice(
                  icon: Icons.info_outline_rounded,
                  message:
                      'This listing is live. Saving changes sends it back for review, '
                      'and it is hidden until the Landora team approves it again.',
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
              if (widget.initial.status == ListingStatus.rejected &&
                  (widget.initial.rejectionReason?.isNotEmpty ?? false)) ...[
                _Notice(
                  icon: Icons.report_gmailerrorred_rounded,
                  message: 'Reviewer note: ${widget.initial.rejectionReason}',
                  error: true,
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
              if (_error != null) ...[
                ErrorBanner(message: _error!),
                const SizedBox(height: AppSpacing.lg),
              ],
              _stepBody(),
            ],
          ),
        ),
      ),
    );

    final bottomBar = _BottomBar(
      canGoBack: _step > 0,
      isLast: _isLast,
      saving: _saving,
      saveLabel: _input.isNew || _input.status == ListingStatus.draft
          ? 'Save draft'
          : 'Save changes',
      onBack: () => _goTo(_step - 1),
      onNext: _next,
      onSave: () => _save(submit: false),
      onSubmit: () => _save(submit: true),
    );

    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _exit();
      },
      child: Scaffold(
        appBar: AppBar(
          bottom: _upload == null
              ? null
              : PreferredSize(
                  preferredSize: const Size.fromHeight(28),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      0,
                      AppSpacing.lg,
                      AppSpacing.sm,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _upload!.$1 < _upload!.$2
                              ? 'Uploading photos… ${_upload!.$1} of ${_upload!.$2}'
                              : 'Photos uploaded, finishing…',
                          key: const Key('upload-progress'),
                          style: context.text.labelSmall,
                        ),
                        const SizedBox(height: 4),
                        LinearProgressIndicator(
                          value: _upload!.$2 == 0
                              ? null
                              : _upload!.$1 / _upload!.$2,
                        ),
                      ],
                    ),
                  ),
                ),
          leading: IconButton(
            tooltip: 'Close',
            icon: const Icon(Icons.close_rounded),
            onPressed: _exit,
          ),
          title: Row(
            children: [
              Flexible(
                child: Text(
                  _input.isNew ? 'New listing' : 'Edit listing',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (!_input.isNew) ...[
                const SizedBox(width: AppSpacing.md),
                ListingStatusChip(status: widget.initial.status),
              ],
            ],
          ),
        ),
        body: isDesktop
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _StepSidebar(
                    current: _current,
                    visited: _visited,
                    input: _input,
                    onSelect: (s) => _goTo(s.index),
                  ),
                  VerticalDivider(width: 1, color: context.tokens.border),
                  Expanded(child: content),
                ],
              )
            : content,
        bottomNavigationBar: bottomBar,
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.icon,
    required this.message,
    this.error = false,
  });
  final IconData icon;
  final String message;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final color = error ? context.colors.error : context.colors.primary;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: AppRadius.brMd,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(message, style: context.text.bodySmall)),
        ],
      ),
    );
  }
}

class _MobileProgress extends StatelessWidget {
  const _MobileProgress({required this.step});
  final ListingStep step;

  @override
  Widget build(BuildContext context) {
    final total = ListingStep.values.length;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Step ${step.index + 1} of $total',
            style: context.text.labelMedium?.copyWith(
              color: context.colors.primary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: AppRadius.brPill,
            child: LinearProgressIndicator(
              value: (step.index + 1) / total,
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }
}

class _StepSidebar extends StatelessWidget {
  const _StepSidebar({
    required this.current,
    required this.visited,
    required this.input,
    required this.onSelect,
  });

  final ListingStep current;
  final Set<ListingStep> visited;
  final ListingInput input;
  final ValueChanged<ListingStep> onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 300,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          for (final s in ListingStep.values)
            Builder(
              builder: (context) {
                final selected = s == current;
                final complete =
                    visited.contains(s) &&
                    s != current &&
                    ListingValidator.stepErrors(s, input).isEmpty;
                final hasIssue =
                    visited.contains(s) && s != current && !complete;
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Material(
                    color: selected
                        ? context.tokens.subtleSurface
                        : Colors.transparent,
                    borderRadius: AppRadius.brMd,
                    child: ListTile(
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.brMd,
                      ),
                      onTap: () => onSelect(s),
                      leading: CircleAvatar(
                        radius: 14,
                        backgroundColor: complete
                            ? AppColors.success
                            : selected
                            ? context.colors.primary
                            : context.tokens.border,
                        child: complete
                            ? const Icon(
                                Icons.check_rounded,
                                size: 16,
                                color: Colors.white,
                              )
                            : Text(
                                '${s.index + 1}',
                                style: context.text.labelSmall?.copyWith(
                                  color: selected
                                      ? context.colors.onPrimary
                                      : context.tokens.textPrimary,
                                ),
                              ),
                      ),
                      title: Text(s.title, style: context.text.titleSmall),
                      subtitle: Text(
                        hasIssue ? 'Needs attention' : s.subtitle,
                        style: context.text.bodySmall?.copyWith(
                          color: hasIssue ? context.colors.error : null,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.canGoBack,
    required this.isLast,
    required this.saving,
    required this.saveLabel,
    required this.onBack,
    required this.onNext,
    required this.onSave,
    required this.onSubmit,
  });

  final bool canGoBack;
  final bool isLast;
  final bool saving;
  final String saveLabel;
  final VoidCallback onBack;
  final VoidCallback onNext;
  final VoidCallback onSave;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final compact = context.isMobile;
    return Material(
      color: context.colors.surface,
      elevation: 8,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: context.pageGutter,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              if (canGoBack)
                compact
                    ? IconButton.outlined(
                        tooltip: 'Back',
                        onPressed: saving ? null : onBack,
                        icon: const Icon(Icons.arrow_back_rounded),
                      )
                    : AppButton.text(
                        label: 'Back',
                        icon: Icons.arrow_back_rounded,
                        onPressed: saving ? null : onBack,
                      ),
              const Spacer(),
              AppButton.secondary(
                key: const Key('save-draft'),
                label: saveLabel,
                compact: compact,
                isLoading: saving && !isLast,
                onPressed: saving ? null : onSave,
              ),
              const SizedBox(width: AppSpacing.sm),
              if (isLast)
                AppButton(
                  key: const Key('submit-listing'),
                  label: compact ? 'Submit' : 'Submit for review',
                  icon: Icons.send_rounded,
                  compact: compact,
                  isLoading: saving,
                  onPressed: saving ? null : onSubmit,
                )
              else
                AppButton(
                  key: const Key('next-step'),
                  label: 'Next',
                  compact: compact,
                  onPressed: saving ? null : onNext,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Step 8: card preview, full-page preview and a submission checklist.
class _PreviewStep extends ConsumerWidget {
  const _PreviewStep({required this.input, required this.onEditStep});

  final ListingInput input;
  final ValueChanged<ListingStep> onEditStep;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final verified =
        ref.watch(myAgentProfileProvider).value?.isVerified ?? false;
    final preview = input.toPreview(
      agentId: user?.id ?? '',
      agentVerified: verified,
    );

    final checks = <(ListingStep, bool)>[
      for (final s in ListingStep.values.where(
        (s) => s != ListingStep.preview && s != ListingStep.amenities,
      ))
        (
          s,
          ListingValidator.stepErrors(s, input).isEmpty &&
              (s != ListingStep.images ||
                  input.images.length >= ListingValidator.minImagesToSubmit),
        ),
    ];
    final ready = checks.every((c) => c.$2);

    void openFullPreview() => Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Listing preview')),
          body: PropertyDetailsView(property: preview, preview: true),
        ),
      ),
    );

    final card = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('How customers will see it', style: context.text.titleSmall),
        const SizedBox(height: AppSpacing.md),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: PropertyCard(
            property: preview,
            showFavourite: false,
            onTap: openFullPreview,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Align(
          alignment: Alignment.centerLeft,
          child: AppButton.secondary(
            label: 'Preview full listing',
            icon: Icons.visibility_outlined,
            compact: true,
            onPressed: openFullPreview,
          ),
        ),
      ],
    );

    final checklist = Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: AppRadius.brLg,
        border: Border.all(color: context.tokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            ready ? 'Ready to submit' : 'Before you submit',
            style: context.text.titleSmall,
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final (step, ok) in checks)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                ok
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: ok ? AppColors.success : context.tokens.textSecondary,
                size: 20,
              ),
              title: Text(step.title),
              trailing: ok
                  ? null
                  : TextButton(
                      onPressed: () => onEditStep(step),
                      child: const Text('Fix'),
                    ),
            ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Every listing is checked by the Landora review team before it is published. '
            'Agents can’t publish or approve listings themselves.',
            style: context.text.bodySmall,
          ),
        ],
      ),
    );

    if (context.isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          card,
          const SizedBox(height: AppSpacing.xl),
          checklist,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: card),
        const SizedBox(width: AppSpacing.xl),
        Expanded(child: checklist),
      ],
    );
  }
}
