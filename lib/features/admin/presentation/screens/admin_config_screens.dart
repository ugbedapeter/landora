import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/services/file_picker_service.dart';
import '../../../../core/services/image_validator.dart';
import '../../../../core/services/memory_image_store.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/feedback_widgets.dart';
import '../../../../core/widgets/theme_selector.dart';
import '../../../../shared/enums/ad_placement.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/models/advertisement.dart';
import '../../../../shared/models/platform_settings.dart';
import '../../../../shared/models/verification.dart';
import '../../../platform/presentation/widgets/ad_slot.dart';
import '../../../authentication/providers/auth_providers.dart';
import '../../../platform/providers/platform_providers.dart';
import '../../../promotions/providers/promotions_providers.dart';
import '../../domain/admin_repository.dart';
import '../../providers/admin_providers.dart';
import '../widgets/admin_widgets.dart';

// ---------------------------------------------------------------------------
// Advertisements
// ---------------------------------------------------------------------------

class AdminAdsScreen extends ConsumerWidget {
  const AdminAdsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ads = ref.watch(adminAdsProvider);
    final now = DateTime.now();
    final refresh = [adminAdsProvider, liveAdsProvider];

    Future<void> edit([Advertisement? ad]) async {
      final saved = await showDialog<bool>(
        context: context,
        builder: (_) => AdEditorDialog(ad: ad),
      );
      if (saved ?? false) {
        for (final p in refresh) {
          ref.invalidate(p);
        }
      }
    }

    return AdminPage(
      title: 'Advertisements',
      subtitle: 'Sponsored placements on the home page and Explore. Ads show only while active and within their dates.',
      actions: [
        FilledButton.icon(
          key: const Key('new-ad'),
          onPressed: edit,
          icon: const Icon(Icons.add_rounded),
          label: const Text('New advertisement'),
        ),
      ],
      child: AdminAsync<List<Advertisement>>(
        value: ads,
        onRetry: () => ref.invalidate(adminAdsProvider),
        isEmpty: (l) => l.isEmpty,
        emptyTitle: 'No advertisements',
        emptyMessage:
            'Create one to show a sponsored card on the home page or Explore.',
        emptyIcon: Icons.campaign_outlined,
        builder: (list) => Column(
          children: [
            for (final ad in list)
              AdminRow(
                key: Key('ad-${ad.id}'),
                title: ad.title,
                subtitle: ad.body,
                meta: [
                  StatusPill(
                    ad.statusLabel(now),
                    color: ad.isLiveAt(now) ? context.colors.primary : null,
                  ),
                  StatusPill(ad.placement.label),
                  Text(
                    '${Formatters.date(ad.startsAt)} – ${Formatters.date(ad.endsAt.subtract(const Duration(seconds: 1)))}',
                    style: context.text.labelSmall,
                  ),
                  if (ad.targetUrl != null)
                    Text(ad.targetUrl!, style: context.text.labelSmall),
                ],
                actions: [
                  Switch.adaptive(
                    key: Key('ad-active-${ad.id}'),
                    value: ad.isActive,
                    onChanged: (v) => runAdminAction(
                      context,
                      ref,
                      () => ref
                          .read(adminRepositoryProvider)
                          .saveAd(ad.copyWith(isActive: v)),
                      success: v
                          ? 'Advertisement activated.'
                          : 'Advertisement paused.',
                      refresh: refresh,
                    ),
                  ),
                  TextButton(
                    onPressed: () => edit(ad),
                    child: const Text('Edit'),
                  ),
                  IconButton(
                    tooltip: 'Delete',
                    icon: const Icon(Icons.delete_outline_rounded),
                    onPressed: () async {
                      final ok = await confirmAdmin(
                        context,
                        title: 'Delete “${ad.title}”?',
                        message: 'This can’t be undone.',
                        confirm: 'Delete',
                        destructive: true,
                      );
                      if (!ok || !context.mounted) return;
                      await runAdminAction(
                        context,
                        ref,
                        () => ref.read(adminRepositoryProvider).deleteAd(ad.id),
                        success: 'Advertisement deleted.',
                        refresh: refresh,
                      );
                    },
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class AdEditorDialog extends ConsumerStatefulWidget {
  const AdEditorDialog({super.key, this.ad});
  final Advertisement? ad;

  @override
  ConsumerState<AdEditorDialog> createState() => _AdEditorDialogState();
}

class _AdEditorDialogState extends ConsumerState<AdEditorDialog> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.ad?.title ?? '');
  late final _body = TextEditingController(text: widget.ad?.body ?? '');
  late final _image = TextEditingController(text: widget.ad?.imageUrl ?? '');
  late final _target = TextEditingController(text: widget.ad?.targetUrl ?? '');
  late AdPlacement _placement = widget.ad?.placement ?? AdPlacement.homeBanner;

  /// Inclusive first and last day of the campaign.
  late DateTimeRange _dates = widget.ad == null
      ? DateTimeRange(
          start: DateUtils.dateOnly(DateTime.now()),
          end: DateUtils.dateOnly(DateTime.now()).add(const Duration(days: 30)),
        )
      : DateTimeRange(
          start: DateUtils.dateOnly(widget.ad!.startsAt),
          end: DateUtils.dateOnly(
            widget.ad!.endsAt.subtract(const Duration(seconds: 1)),
          ),
        );
  late bool _active = widget.ad?.isActive ?? false;
  bool _saving = false;
  bool _uploading = false;
  String? _error;

  /// Uploads a picked image straight away, so the preview shows exactly
  /// what will be saved. Pasting a link instead still works.
  Future<void> _uploadImage() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    try {
      final file = await ref.read(filePickerServiceProvider).pickImage();
      if (file == null || !mounted) return;
      final invalid = ImageValidator.validate(file.name, file.bytes);
      if (invalid != null) {
        setState(() => _error = invalid);
        return;
      }
      setState(() {
        _uploading = true;
        _error = null;
      });
      final url = await ref
          .read(paidPlacementRepositoryProvider)
          .uploadAdImage(user.id, file);
      if (mounted) setState(() => _image.text = url);
    } catch (e) {
      if (mounted) setState(() => _error = describeError(e));
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  /// Demo uploads live at `memory://` URLs, which aren't https links.
  static String? _imageLink(String? v) =>
      MemoryImageStore.isMemoryUrl(v?.trim() ?? '')
      ? null
      : AdminValidator.httpsUrl(v);

  @override
  void dispose() {
    for (final c in [_title, _body, _image, _target]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDates() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
      initialDateRange: _dates,
    );
    if (picked != null) setState(() => _dates = picked);
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final now = DateTime.now();
      await ref
          .read(adminRepositoryProvider)
          .saveAd(
            Advertisement(
              id: widget.ad?.id ?? '',
              title: _title.text.trim(),
              body: _body.text.trim(),
              imageUrl: _image.text.trim().isEmpty ? null : _image.text.trim(),
              targetUrl: _target.text.trim().isEmpty
                  ? null
                  : _target.text.trim(),
              placement: _placement,
              // The campaign runs to the end of its last day.
              startsAt: DateUtils.dateOnly(_dates.start),
              endsAt: DateUtils.dateOnly(_dates.end)
                  .add(const Duration(days: 1)),
              isActive: _active,
              createdAt: widget.ad?.createdAt ?? now,
            ),
          );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => _error = describeError(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: AppSpacing.md);
    return AlertDialog(
      title: Text(
        widget.ad == null ? 'New advertisement' : 'Edit advertisement',
      ),
      content: SizedBox(
        width: 520,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_error != null) ...[ErrorBanner(message: _error!), gap],
                TextFormField(
                  key: const Key('ad-title'),
                  controller: _title,
                  decoration: const InputDecoration(labelText: 'Title'),
                  maxLength: 80,
                  validator: AdminValidator.adTitle,
                ),
                TextFormField(
                  controller: _body,
                  decoration: const InputDecoration(
                    labelText: 'Text (optional)',
                  ),
                  maxLength: 200,
                  maxLines: 2,
                  validator: AdminValidator.adBody,
                ),
                Text('Image (optional)', style: context.text.labelMedium),
                const SizedBox(height: AppSpacing.xs),
                _AdImageField(
                  url: _image.text.trim(),
                  uploading: _uploading,
                  onUpload: _saving ? null : _uploadImage,
                  onRemove: () => setState(_image.clear),
                ),
                gap,
                TextFormField(
                  key: const Key('ad-image-url'),
                  controller: _image,
                  enabled: !_uploading,
                  decoration: const InputDecoration(
                    labelText: 'Or paste an image link (https)',
                  ),
                  onChanged: (_) => setState(() {}),
                  validator: _imageLink,
                ),
                gap,
                TextFormField(
                  key: const Key('ad-target'),
                  controller: _target,
                  decoration: const InputDecoration(
                    labelText: 'Link (optional, https)',
                  ),
                  validator: AdminValidator.httpsUrl,
                ),
                gap,
                DropdownButtonFormField<AdPlacement>(
                  initialValue: _placement,
                  decoration: const InputDecoration(labelText: 'Placement'),
                  items: [
                    for (final p in AdPlacement.values)
                      DropdownMenuItem(value: p, child: Text(p.label)),
                  ],
                  onChanged: (p) =>
                      setState(() => _placement = p ?? _placement),
                ),
                Text(_placement.description, style: context.text.bodySmall),
                gap,
                OutlinedButton.icon(
                  onPressed: _pickDates,
                  icon: const Icon(Icons.date_range_outlined),
                  label: Text(
                    'Runs ${Formatters.date(_dates.start)} – ${Formatters.date(_dates.end)}',
                  ),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Active'),
                  subtitle: const Text(
                    'Shown only while active and within its dates.',
                  ),
                  value: _active,
                  onChanged: (v) => setState(() => _active = v),
                ),
                if (_title.text.isNotEmpty) ...[
                  Text('Preview', style: context.text.labelMedium),
                  const SizedBox(height: AppSpacing.xs),
                  AdCard(
                    ad: Advertisement(
                      id: 'preview',
                      title: _title.text,
                      body: _body.text,
                      imageUrl: _imageLink(_image.text) == null
                          ? _image.text.trim()
                          : null,
                      placement: _placement,
                      startsAt: _dates.start,
                      endsAt: _dates.end,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('save-ad'),
          onPressed: _saving || _uploading ? null : _save,
          child: Text(_saving ? 'Saving…' : 'Save'),
        ),
      ],
    );
  }
}

/// The advert's image: a preview with Replace / Remove, or an upload tile.
class _AdImageField extends StatelessWidget {
  const _AdImageField({
    required this.url,
    required this.uploading,
    required this.onUpload,
    required this.onRemove,
  });

  final String url;
  final bool uploading;
  final VoidCallback? onUpload;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    if (uploading) {
      return Container(
        height: 120,
        decoration: BoxDecoration(
          borderRadius: AppRadius.brLg,
          border: Border.all(color: context.tokens.border),
        ),
        alignment: Alignment.center,
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: AppSpacing.sm),
            Text('Uploading image…'),
          ],
        ),
      );
    }
    if (url.isEmpty) {
      return InkWell(
        key: const Key('ad-upload-image'),
        onTap: onUpload,
        borderRadius: AppRadius.brLg,
        child: Container(
          height: 120,
          decoration: BoxDecoration(
            borderRadius: AppRadius.brLg,
            border: Border.all(color: context.tokens.border),
            color: context.tokens.subtleSurface.withValues(alpha: 0.5),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.add_photo_alternate_outlined,
                color: context.colors.primary,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text('Upload an image', style: context.text.labelLarge),
              Text(
                'JPG, PNG or WebP, up to 5 MB',
                style: context.text.bodySmall,
              ),
            ],
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: AppRadius.brLg,
          child: AspectRatio(aspectRatio: 3, child: AppNetworkImage(url)),
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.sm,
          children: [
            TextButton.icon(
              key: const Key('ad-replace-image'),
              onPressed: onUpload,
              icon: const Icon(Icons.upload_outlined, size: 18),
              label: const Text('Replace'),
            ),
            TextButton.icon(
              key: const Key('ad-remove-image'),
              onPressed: onRemove,
              icon: const Icon(Icons.delete_outline_rounded, size: 18),
              label: const Text('Remove'),
            ),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Settings and plans
// ---------------------------------------------------------------------------

class AdminSettingsScreen extends ConsumerWidget {
  const AdminSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(adminSettingsProvider);
    final plans = ref.watch(adminPlansProvider);

    Future<void> editPlan([SubscriptionPlan? plan]) async {
      final saved = await showDialog<bool>(
        context: context,
        builder: (_) => PlanEditorDialog(plan: plan),
      );
      if (saved ?? false) ref.invalidate(adminPlansProvider);
    }

    return AdminPage(
      title: 'Settings',
      subtitle: 'Marketplace configuration and subscription plans.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Appearance', style: context.text.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Choose how the admin console looks on this device. System follows your operating system setting.',
            style: context.text.bodySmall,
          ),
          const SizedBox(height: AppSpacing.md),
          const Align(
            alignment: Alignment.centerLeft,
            child: ThemeSelector(key: Key('admin-theme-selector')),
          ),
          const SizedBox(height: AppSpacing.xxl),
          Text('Marketplace', style: context.text.titleMedium),
          const SizedBox(height: AppSpacing.md),
          AdminAsync<PlatformSettings>(
            value: settings,
            onRetry: () => ref.invalidate(adminSettingsProvider),
            builder: (s) => _SettingsForm(settings: s),
          ),
          const SizedBox(height: AppSpacing.xxl),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.sm,
            children: [
              Text('Subscription plans', style: context.text.titleMedium),
              OutlinedButton.icon(
                key: const Key('new-plan'),
                onPressed: editPlan,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add plan'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Agents choose a plan when applying for verification. Describe only benefits Landora actually provides.',
            style: context.text.bodySmall,
          ),
          const SizedBox(height: AppSpacing.md),
          AdminAsync<List<SubscriptionPlan>>(
            value: plans,
            onRetry: () => ref.invalidate(adminPlansProvider),
            isEmpty: (l) => l.isEmpty,
            emptyTitle: 'No plans',
            builder: (list) => Column(
              children: [
                for (final p in list)
                  AdminRow(
                    key: Key('plan-${p.id}'),
                    title:
                        '${p.name} · ${Formatters.naira(p.monthlyPrice)}/${p.periodLabel}',
                    subtitle: p.description ?? 'No benefits published yet',
                    meta: [
                      p.isActive
                          ? StatusPill('Offered', color: context.colors.primary)
                          : const StatusPill('Hidden'),
                      Text(
                        'Order ${p.sortOrder}',
                        style: context.text.labelSmall,
                      ),
                    ],
                    actions: [
                      TextButton(
                        onPressed: () => editPlan(p),
                        child: const Text('Edit'),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsForm extends ConsumerStatefulWidget {
  const _SettingsForm({required this.settings});
  final PlatformSettings settings;

  @override
  ConsumerState<_SettingsForm> createState() => _SettingsFormState();
}

class _SettingsFormState extends ConsumerState<_SettingsForm> {
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.settings.supportEmail);
  late final _phone = TextEditingController(text: widget.settings.supportPhone);
  late final _announcement = TextEditingController(
    text: widget.settings.announcement,
  );
  late bool _inspections = widget.settings.inspectionsEnabled;
  late final _featuredPrice = _price(widget.settings.featuredPricePerWeek);
  late final _promotedPrice = _price(widget.settings.promotedPricePerWeek);
  late final _adPrice = _price(widget.settings.adPricePerWeek);
  bool _saving = false;

  static TextEditingController _price(double v) =>
      TextEditingController(text: v.round().toString());

  static double _parse(TextEditingController c) =>
      double.parse(c.text.replaceAll(',', '').trim());

  @override
  void dispose() {
    for (final c in [
      _email,
      _phone,
      _announcement,
      _featuredPrice,
      _promotedPrice,
      _adPrice,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    await runAdminAction(
      context,
      ref,
      () => ref
          .read(adminRepositoryProvider)
          .saveSettings(
            widget.settings.copyWith(
              supportEmail: _email.text,
              supportPhone: _phone.text,
              announcement: _announcement.text,
              inspectionsEnabled: _inspections,
              featuredPricePerWeek: _parse(_featuredPrice),
              promotedPricePerWeek: _parse(_promotedPrice),
              adPricePerWeek: _parse(_adPrice),
            ),
          ),
      success: 'Settings saved.',
      refresh: [adminSettingsProvider, platformSettingsProvider],
    );
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: AppSpacing.md);
    return AdminCard(
      child: Form(
        key: _form,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('support-email'),
                controller: _email,
                decoration: const InputDecoration(labelText: 'Support email'),
                validator: (v) =>
                    (v?.trim().isEmpty ?? true) ? null : Validators.email(v),
              ),
              gap,
              TextFormField(
                controller: _phone,
                decoration: const InputDecoration(labelText: 'Support phone'),
                validator: (v) => (v?.trim().isEmpty ?? true)
                    ? null
                    : Validators.nigerianPhone(v),
              ),
              gap,
              TextFormField(
                key: const Key('announcement'),
                controller: _announcement,
                maxLength: 200,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Announcement banner (optional)',
                  helperText: 'Shown at the top of the home page while set.',
                ),
                validator: AdminValidator.announcement,
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Inspection bookings'),
                subtitle: const Text(
                  'Turn off to pause new inspection requests across the marketplace.',
                ),
                value: _inspections,
                onChanged: (v) => setState(() => _inspections = v),
              ),
              gap,
              Text(
                'Paid placements (₦ per week)',
                style: context.text.titleSmall,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Charged after a request is approved. Changes apply to new '
                'requests only.',
                style: context.text.bodySmall,
              ),
              gap,
              Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.md,
                children: [
                  for (final (key, label, c) in [
                    ('featured-price', 'Featured listing', _featuredPrice),
                    ('promoted-price', 'Promoted listing', _promotedPrice),
                    ('advert-price', 'Advert', _adPrice),
                  ])
                    SizedBox(
                      width: 200,
                      child: TextFormField(
                        key: Key(key),
                        controller: c,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9,]')),
                        ],
                        decoration: InputDecoration(
                          labelText: label,
                          prefixText: '₦ ',
                        ),
                        validator: AdminValidator.planPrice,
                      ),
                    ),
                ],
              ),
              gap,
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  key: const Key('save-settings'),
                  onPressed: _saving ? null : _save,
                  child: Text(_saving ? 'Saving…' : 'Save settings'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Billing periods the plan editor offers, in months.
const planPeriodChoices = [1, 3, 6, 12];

class PlanEditorDialog extends ConsumerStatefulWidget {
  const PlanEditorDialog({super.key, this.plan});
  final SubscriptionPlan? plan;

  @override
  ConsumerState<PlanEditorDialog> createState() => _PlanEditorDialogState();
}

class _PlanEditorDialogState extends ConsumerState<PlanEditorDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.plan?.name ?? '');
  late final _price = TextEditingController(
    text: widget.plan == null
        ? ''
        : widget.plan!.monthlyPrice.toStringAsFixed(0),
  );
  late final _description = TextEditingController(
    text: widget.plan?.description ?? '',
  );
  late final _order = TextEditingController(
    text: '${widget.plan?.sortOrder ?? 0}',
  );
  late bool _active = widget.plan?.isActive ?? true;
  late int _months = widget.plan?.months ?? 1;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _price, _description, _order]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final base =
          widget.plan ??
          const SubscriptionPlan(id: '', name: '', monthlyPrice: 0);
      await ref
          .read(adminRepositoryProvider)
          .savePlan(
            base.copyWith(
              name: _name.text.trim(),
              monthlyPrice: double.parse(
                _price.text.replaceAll(',', '').trim(),
              ),
              periodMonths: _months,
              description: _description.text.trim().isEmpty
                  ? null
                  : _description.text.trim(),
              isActive: _active,
              sortOrder: int.tryParse(_order.text.trim()) ?? 0,
            ),
          );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => _error = describeError(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.plan == null ? 'Add plan' : 'Edit plan'),
    content: SizedBox(
      width: 480,
      child: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_error != null) ErrorBanner(message: _error!),
              TextFormField(
                key: const Key('plan-name'),
                controller: _name,
                decoration: const InputDecoration(labelText: 'Name'),
                validator: AdminValidator.planName,
              ),
              DropdownButtonFormField<int>(
                key: const Key('plan-period'),
                initialValue: _months,
                decoration: const InputDecoration(
                  labelText: 'Each payment covers',
                ),
                items: [
                  for (final m in {
                    ...planPeriodChoices,
                    _months,
                  }.toList()..sort())
                    DropdownMenuItem(
                      value: m,
                      child: Text(m == 1 ? '1 month' : '$m months'),
                    ),
                ],
                onChanged: (v) => setState(() => _months = v ?? 1),
              ),
              TextFormField(
                key: const Key('plan-price'),
                controller: _price,
                decoration: InputDecoration(
                  labelText: _months == 1
                      ? 'Price per month (₦)'
                      : 'Price for $_months months (₦)',
                  helperText: _months == 1
                      ? null
                      : 'Charged once, every $_months months.',
                ),
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9,.]')),
                ],
                validator: AdminValidator.planPrice,
              ),
              TextFormField(
                controller: _description,
                maxLines: 3,
                maxLength: 500,
                decoration: const InputDecoration(
                  labelText: 'Benefits (optional)',
                  helperText: 'Leave empty until benefits are confirmed.',
                ),
              ),
              TextFormField(
                controller: _order,
                decoration: const InputDecoration(labelText: 'Display order'),
                keyboardType: TextInputType.number,
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Offered to agents'),
                value: _active,
                onChanged: (v) => setState(() => _active = v),
              ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context, false),
        child: const Text('Cancel'),
      ),
      FilledButton(
        key: const Key('save-plan'),
        onPressed: _saving ? null : _save,
        child: Text(_saving ? 'Saving…' : 'Save'),
      ),
    ],
  );
}
