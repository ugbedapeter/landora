import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/models/property.dart';
import '../../../listings/presentation/widgets/listing_status_chip.dart';
import '../../providers/admin_providers.dart';

/// Shows a listing's full details to an admin.
Future<void> showAdminPropertyDetails(BuildContext context, Property p) =>
    showDialog<void>(
      context: context,
      builder: (_) => _DetailsDialog(child: AdminPropertyDetails(property: p)),
    );

/// Loads a listing by id (any status) and shows its details.
Future<void> showAdminPropertyById(BuildContext context, String id) =>
    showDialog<void>(
      context: context,
      builder: (_) => _DetailsDialog(child: _LoadProperty(id: id)),
    );

class _DetailsDialog extends StatelessWidget {
  const _DetailsDialog({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Dialog(
    key: const Key('admin-property-details'),
    clipBehavior: Clip.antiAlias,
    insetPadding: const EdgeInsets.all(AppSpacing.lg),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 680, maxHeight: 760),
      child: Stack(
        children: [
          child,
          Positioned(
            top: AppSpacing.sm,
            right: AppSpacing.sm,
            child: IconButton.filledTonal(
              key: const Key('close-property-details'),
              tooltip: 'Close',
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close_rounded),
            ),
          ),
        ],
      ),
    ),
  );
}

class _LoadProperty extends ConsumerWidget {
  const _LoadProperty({required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(adminPropertyProvider(id));
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: switch (value) {
        AsyncData(:final value) => AdminPropertyDetails(property: value),
        AsyncError(:final error) => Padding(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline_rounded, color: context.colors.error),
              const SizedBox(height: AppSpacing.md),
              Text(
                error is Failure ? error.message : 'Couldn’t load the listing.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.md),
              TextButton(
                onPressed: () => ref.invalidate(adminPropertyProvider(id)),
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
        _ => const SizedBox(
          height: 240,
          child: Center(child: CircularProgressIndicator.adaptive()),
        ),
      },
    );
  }
}

/// Photos, price, facts, location and description of one listing.
class AdminPropertyDetails extends StatefulWidget {
  const AdminPropertyDetails({super.key, required this.property});
  final Property property;

  @override
  State<AdminPropertyDetails> createState() => _AdminPropertyDetailsState();
}

class _AdminPropertyDetailsState extends State<AdminPropertyDetails> {
  final _pages = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.property;
    final images = p.imageUrls;
    final facts = <(IconData, String)>[
      if (p.bedrooms case final n?) (Icons.bed_outlined, '$n bed'),
      if (p.bathrooms case final n?) (Icons.bathtub_outlined, '$n bath'),
      if (p.toilets case final n?) (Icons.wc_outlined, '$n toilet'),
      if (p.parkingSpaces case final n?)
        (Icons.local_parking_outlined, '$n parking'),
      if (p.sizeSqm case final n?)
        (Icons.square_foot_outlined, Formatters.area(n)),
      if (p.landSizeSqm case final n?)
        (Icons.landscape_outlined, '${Formatters.area(n)} land'),
    ];
    final location = [
      p.address,
      p.lga,
      p.city,
      p.state,
    ].whereType<String>().where((s) => s.isNotEmpty).join(', ');

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: images.isEmpty
                ? ColoredBox(
                    color: context.tokens.subtleSurface,
                    child: Icon(
                      Icons.home_work_outlined,
                      size: 48,
                      color: context.colors.primary,
                    ),
                  )
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      PageView.builder(
                        controller: _pages,
                        itemCount: images.length,
                        onPageChanged: (i) => setState(() => _page = i),
                        itemBuilder: (_, i) => AppNetworkImage(images[i]),
                      ),
                      if (images.length > 1) ...[
                        _Arrow(
                          left: true,
                          visible: _page > 0,
                          onTap: () => _pages.previousPage(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOutCubic,
                          ),
                        ),
                        _Arrow(
                          left: false,
                          visible: _page < images.length - 1,
                          onTap: () => _pages.nextPage(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOutCubic,
                          ),
                        ),
                        Positioned(
                          bottom: AppSpacing.md,
                          left: 0,
                          right: 0,
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: const BoxDecoration(
                                color: Colors.black54,
                                borderRadius: AppRadius.brPill,
                              ),
                              child: Text(
                                '${_page + 1} / ${images.length}',
                                style: context.text.labelSmall?.copyWith(
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ListingStatusChip(status: p.status),
                    Text(
                      '${p.transactionType.label} · ${p.category.label}',
                      style: context.text.labelMedium?.copyWith(
                        color: context.tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(p.title, style: context.text.titleLarge),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${Formatters.naira(p.price)}'
                  '${p.negotiable ? ' · negotiable' : ''}',
                  style: context.text.titleMedium?.copyWith(
                    color: context.colors.primary,
                  ),
                ),
                if (location.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.place_outlined,
                        size: 18,
                        color: context.tokens.textSecondary,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(location, style: context.text.bodyMedium),
                      ),
                    ],
                  ),
                ],
                if (facts.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final (icon, label) in facts)
                        Chip(
                          avatar: Icon(icon, size: 18),
                          label: Text(label),
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                Text('Description', style: context.text.titleSmall),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  p.description.isEmpty ? '(No description)' : p.description,
                  style: context.text.bodyMedium,
                ),
                if (p.amenities.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Text('Amenities', style: context.text.titleSmall),
                  const SizedBox(height: AppSpacing.xs),
                  Text(p.amenities.join(' · '), style: context.text.bodyMedium),
                ],
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Listing ID ${p.id} · agent ${p.agentId}',
                  style: context.text.labelSmall?.copyWith(
                    color: context.tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Arrow extends StatelessWidget {
  const _Arrow({
    required this.left,
    required this.visible,
    required this.onTap,
  });
  final bool left;
  final bool visible;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Positioned(
    left: left ? AppSpacing.sm : null,
    right: left ? null : AppSpacing.sm,
    top: 0,
    bottom: 0,
    child: Center(
      child: AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: const Duration(milliseconds: 200),
        child: IgnorePointer(
          ignoring: !visible,
          child: IconButton.filledTonal(
            tooltip: left ? 'Previous photo' : 'Next photo',
            onPressed: onTap,
            icon: Icon(
              left ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
            ),
          ),
        ),
      ),
    ),
  );
}
