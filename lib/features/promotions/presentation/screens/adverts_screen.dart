import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/services/file_picker_service.dart';
import '../../../../core/services/image_validator.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/adaptive_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/feedback_widgets.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../core/widgets/responsive_layout.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/success_panel.dart';
import '../../../../shared/enums/ad_placement.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/models/paid_placement.dart';
import '../../../authentication/providers/auth_providers.dart';
import '../../providers/promotions_providers.dart';
import '../widgets/paid_request_list.dart';
import '../widgets/paid_request_widgets.dart';

/// Anyone signed in can apply to advertise. Applications are reviewed
/// first; payment opens only once approved.
class AdvertsScreen extends ConsumerWidget {
  const AdvertsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final apps = ref.watch(myAdApplicationsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Advertise'),
        leading: BackButton(
          onPressed: () => context.canPop()
              ? context.pop()
              : context.goNamed(RouteNames.account),
        ),
      ),
      body: RefreshIndicator.adaptive(
        onRefresh: () async => ref.invalidate(myAdApplicationsProvider),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ContentContainer(
            maxWidth: 820,
            verticalPadding: AppSpacing.xl,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Reveal(child: _Hero()),
                const SizedBox(height: AppSpacing.lg),
                Reveal(
                  delay: const Duration(milliseconds: 120),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: PressScale(
                      child: FilledButton.icon(
                        key: const Key('apply-advert'),
                        onPressed: user == null
                            ? () => context.goNamed(RouteNames.login)
                            : () => showAdaptiveSheet<void>(
                                context,
                                builder: (_) => const ApplyAdvertSheet(),
                              ),
                        icon: const Icon(Icons.add_rounded),
                        label: Text(
                          user == null
                              ? 'Sign in to apply'
                              : 'Apply for an advert',
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                if (user != null) ...[
                  Text('Your applications', style: context.text.titleMedium),
                  const SizedBox(height: AppSpacing.md),
                  apps.when(
                    loading: () => const SkeletonBox(height: 160),
                    error: (e, _) => InlineRetry(
                      message: describeError(e),
                      onRetry: () => ref.invalidate(myAdApplicationsProvider),
                    ),
                    data: (items) => items.isEmpty
                        ? const EmptyState(
                            icon: Icons.campaign_outlined,
                            title: 'No applications yet',
                            message: 'Apply above. We’ll let you know when it’s reviewed.',
                          )
                        : PaidRequestList(
                            items: items,
                            imageOf: (r) => (r as AdApplication).imageUrl,
                            subtitleOf: (r) {
                              final a = r as AdApplication;
                              return '${a.placement.label} · ${a.weeks} week'
                                  '${a.weeks == 1 ? '' : 's'} · applied '
                                  '${Formatters.date(a.createdAt)}';
                            },
                          ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero();

  static const _steps = [
    (Icons.edit_note_rounded, 'Apply', 'Tell us about your advert.'),
    (Icons.fact_check_outlined, 'We review', 'Usually within a day.'),
    (Icons.lock_outline_rounded, 'Pay & go live', 'Only after approval.'),
  ];

  @override
  Widget build(BuildContext context) {
    final primary = context.colors.primary;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        borderRadius: AppRadius.brXl,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            primary.withValues(alpha: 0.12),
            context.tokens.accent.withValues(alpha: 0.10),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Advertise on Landora', style: context.text.headlineSmall),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Reach people searching for homes and land across Nigeria, on '
            'the home page or above Explore results.',
            style: context.text.bodyMedium?.copyWith(
              color: context.tokens.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.md,
            children: [
              for (final (i, (icon, title, body)) in _steps.indexed)
                Reveal(
                  delay: Duration(milliseconds: 120 + 90 * i),
                  offset: const Offset(0, 12),
                  child: SizedBox(
                    width: 220,
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: context.colors.surface,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(icon, size: 18, color: primary),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${i + 1}. $title',
                                style: context.text.labelLarge,
                              ),
                              Text(body, style: context.text.bodySmall),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class ApplyAdvertSheet extends ConsumerStatefulWidget {
  const ApplyAdvertSheet({super.key});

  @override
  ConsumerState<ApplyAdvertSheet> createState() => _ApplyAdvertSheetState();
}

class _ApplyAdvertSheetState extends ConsumerState<ApplyAdvertSheet> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _body = TextEditingController();
  final _link = TextEditingController();
  AdPlacement _placement = AdPlacement.homeBanner;
  int _weeks = 1;
  PickedFile? _image;
  bool _sending = false;
  bool _sent = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _link.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final file = await ref.read(filePickerServiceProvider).pickImage();
      if (file == null) return;
      final error = ImageValidator.validate(file.name, file.bytes);
      if (!mounted) return;
      setState(() {
        _error = error;
        if (error == null) _image = file;
      });
    } catch (e) {
      if (mounted) setState(() => _error = describeError(e));
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    final repo = ref.read(paidPlacementRepositoryProvider);
    try {
      final image = _image;
      final imageUrl = image == null
          ? null
          : await repo.uploadAdImage(user.id, image);
      await repo.applyForAdvert(
        user.id,
        AdApplicationInput(
          title: _title.text,
          body: _body.text,
          imageUrl: imageUrl,
          targetUrl: _link.text.trim().isEmpty ? null : _link.text.trim(),
          placement: _placement,
          weeks: _weeks,
        ),
      );
      refreshPaidPlacements(ref.invalidate);
      if (mounted) setState(() => _sent = true);
    } catch (e) {
      if (mounted) setState(() => _error = describeError(e));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_sent) {
      return const SheetScaffold(
        title: 'Application sent',
        child: Reveal(
          offset: Offset(0, 20),
          child: SuccessPanel(
            title: 'We’re reviewing your advert',
            message:
                'You’ll get a notification with our decision. Once it’s '
                'approved you can pay here and it goes live straight away.',
          ),
        ),
      );
    }

    final pricing = ref.watch(placementPricingProvider).value;
    final price = pricing?.advert(_weeks);
    var delay = 0;
    Widget step(Widget child) {
      delay += 60;
      return Reveal(
        delay: Duration(milliseconds: delay),
        offset: const Offset(0, 12),
        child: child,
      );
    }

    return SheetScaffold(
      title: 'Apply for an advert',
      subtitle: 'Reviewed first. You pay only once it’s approved.',
      footer: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Total after approval', style: context.text.bodySmall),
                price == null
                    ? Text('…', style: context.text.titleLarge)
                    : AnimatedNaira(
                        price,
                        key: const Key('advert-price'),
                        style: context.text.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ],
            ),
          ),
          AppButton(
            key: const Key('submit-advert'),
            label: 'Send for review',
            isLoading: _sending,
            onPressed: _sending ? null : _submit,
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AnimatedSize(
              duration: AppDurations.medium,
              child: _error == null
                  ? const SizedBox(width: double.infinity)
                  : Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: ErrorBanner(message: _error!),
                    ),
            ),
            step(
              AppTextField(
                label: 'Title',
                overlineLabel: true,
                controller: _title,
                hint: 'e.g. Fast, verified home surveys in Lagos',
                maxLength: 80,
                textCapitalization: TextCapitalization.sentences,
                validator: AdApplicationValidator.title,
                fieldKey: const Key('advert-title'),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            step(
              AppTextField(
                label: 'Short description (optional)',
                overlineLabel: true,
                controller: _body,
                hint: 'One or two lines people will see under the title.',
                maxLines: 3,
                minLines: 2,
                maxLength: 200,
                textCapitalization: TextCapitalization.sentences,
                validator: AdApplicationValidator.body,
                fieldKey: const Key('advert-body'),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            step(
              AppTextField(
                label: 'Link (optional)',
                overlineLabel: true,
                controller: _link,
                hint: 'https://',
                keyboardType: TextInputType.url,
                validator: AdApplicationValidator.link,
                fieldKey: const Key('advert-link'),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            step(
              _ImagePickerTile(
                image: _image,
                onPick: _pickImage,
                onRemove: () => setState(() => _image = null),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Where should it appear?', style: context.text.titleSmall),
            const SizedBox(height: AppSpacing.sm),
            step(
              Column(
                children: [
                  for (final p in AdPlacement.values)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: _PlacementOption(
                        placement: p,
                        selected: p == _placement,
                        onTap: () => setState(() => _placement = p),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text('How long?', style: context.text.titleSmall),
            const SizedBox(height: AppSpacing.sm),
            step(
              WeekPicker(
                weeks: _weeks,
                onChanged: (w) => setState(() => _weeks = w),
              ),
            ),
            if (pricing != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                '${Formatters.naira(pricing.adPerWeek)} per week',
                style: context.text.bodySmall,
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            const ReviewFirstNote(
              message:
                  'Our team checks every advert for accuracy and safety. If '
                  'it isn’t approved we’ll tell you why, and you won’t be '
                  'charged.',
            ),
          ],
        ),
      ),
    );
  }
}

class _ImagePickerTile extends StatelessWidget {
  const _ImagePickerTile({
    required this.image,
    required this.onPick,
    required this.onRemove,
  });

  final PickedFile? image;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final img = image;
    return AnimatedSwitcher(
      duration: AppDurations.medium,
      child: img == null
          ? PressScale(
              key: const ValueKey('empty'),
              child: InkWell(
                key: const Key('advert-image'),
                onTap: onPick,
                borderRadius: AppRadius.brLg,
                child: Container(
                  height: 96,
                  decoration: BoxDecoration(
                    borderRadius: AppRadius.brLg,
                    border: Border.all(color: context.tokens.border),
                    color: context.tokens.subtleSurface.withValues(alpha: 0.5),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add_photo_alternate_outlined,
                        color: context.colors.primary,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Flexible(
                        child: Text(
                          'Add an image (optional)',
                          style: context.text.labelLarge,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          : ClipRRect(
              key: const ValueKey('image'),
              borderRadius: AppRadius.brLg,
              child: Stack(
                children: [
                  AspectRatio(
                    aspectRatio: 3,
                    child: Image.memory(
                      img.bytes,
                      fit: BoxFit.cover,
                      width: double.infinity,
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: IconButton.filledTonal(
                      key: const Key('remove-advert-image'),
                      tooltip: 'Remove image',
                      onPressed: onRemove,
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _PlacementOption extends StatelessWidget {
  const _PlacementOption({
    required this.placement,
    required this.selected,
    required this.onTap,
  });

  final AdPlacement placement;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primary = context.colors.primary;
    return AnimatedContainer(
      duration: AppDurations.medium,
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        borderRadius: AppRadius.brMd,
        color: selected ? context.tokens.subtleSurface : context.colors.surface,
        border: Border.all(
          color: selected ? primary : context.tokens.border,
          width: selected ? 1.6 : 1,
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: Key('placement-${placement.dbValue}'),
          borderRadius: AppRadius.brMd,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.md,
            ),
            child: Row(
              children: [
                Icon(
                  placement == AdPlacement.homeBanner
                      ? Icons.home_outlined
                      : Icons.travel_explore_rounded,
                  color: primary,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(placement.label, style: context.text.titleSmall),
                      Text(
                        placement.description,
                        style: context.text.bodySmall,
                      ),
                    ],
                  ),
                ),
                AnimatedScale(
                  scale: selected ? 1 : 0.6,
                  duration: AppDurations.medium,
                  child: AnimatedOpacity(
                    opacity: selected ? 1 : 0,
                    duration: AppDurations.medium,
                    child: Icon(Icons.check_circle_rounded, color: primary),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
