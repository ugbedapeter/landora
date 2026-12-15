import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/services/file_picker_service.dart';
import '../../../../core/services/image_validator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../domain/entities/listing_input.dart';
import '../../domain/listing_validator.dart';

/// Photo management for a listing: add several at once, choose the cover,
/// reorder and remove. Files upload when the listing is saved.
class ListingImageManager extends ConsumerStatefulWidget {
  const ListingImageManager({
    super.key,
    required this.input,
    required this.onChanged,
    this.error,
  });

  final ListingInput input;
  final ValueChanged<ListingInput> onChanged;
  final String? error;

  @override
  ConsumerState<ListingImageManager> createState() =>
      _ListingImageManagerState();
}

class _ListingImageManagerState extends ConsumerState<ListingImageManager> {
  bool _picking = false;

  ListingInput get _input => widget.input;

  Future<void> _add() async {
    final remaining = ListingValidator.maxImages - _input.images.length;
    if (remaining <= 0) {
      context.showSnack(
        'You can add up to ${ListingValidator.maxImages} photos.',
      );
      return;
    }
    setState(() => _picking = true);
    try {
      final files = await ref
          .read(filePickerServiceProvider)
          .pickImages(limit: remaining);
      final problems = <String>[];
      final accepted = <PickedFile>[];
      for (final f in files) {
        final error = ImageValidator.validate(f.name, f.bytes);
        if (error != null) {
          problems.add(error);
        } else if (accepted.length < remaining) {
          accepted.add(f);
        }
      }
      final overLimit = files.length - problems.length - accepted.length;
      if (accepted.isNotEmpty) {
        final added = [
          for (final f in accepted) ListingImageDraft.picked(f.bytes, f.name),
        ];
        final images = [..._input.images, ...added];
        widget.onChanged(
          _input.copyWith(
            images: images,
            coverKey: _input.coverKey ?? images.first.key,
          ),
        );
      }
      if (mounted && (problems.isNotEmpty || overLimit > 0)) {
        context.showSnack(
          [
            if (problems.length == 1) problems.first,
            if (problems.length > 1)
              '${problems.length} photos were skipped: use JPG, PNG or WebP images under 10 MB.',
            if (overLimit > 0)
              '$overLimit more went over the ${ListingValidator.maxImages}-photo limit.',
          ].join(' '),
          isError: problems.isNotEmpty,
        );
      }
    } catch (_) {
      if (mounted) {
        context.showSnack(
          'Couldn’t open your photos. Check the app’s permissions.',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _remove(ListingImageDraft image) {
    final images = _input.images.where((i) => i != image).toList();
    final cover = _input.coverKey == image.key
        ? images.firstOrNull?.key
        : _input.coverKey;
    widget.onChanged(_input.copyWith(images: images, coverKey: cover));
  }

  void _move(ListingImageDraft image, int delta) {
    final images = [..._input.images];
    final from = images.indexOf(image);
    final to = from + delta;
    if (from < 0 || to < 0 || to >= images.length) return;
    images
      ..removeAt(from)
      ..insert(to, image);
    widget.onChanged(_input.copyWith(images: images));
  }

  void _setCover(ListingImageDraft image) =>
      widget.onChanged(_input.copyWith(coverKey: image.key));

  @override
  Widget build(BuildContext context) {
    final images = _input.images;
    final cover = _input.coverImage;
    final count = images.length;
    final enough = count >= ListingValidator.minImagesToSubmit;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(
              enough ? Icons.check_circle_rounded : Icons.info_outline_rounded,
              size: 18,
              color: enough ? AppColors.success : context.tokens.textSecondary,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                '$count of ${ListingValidator.maxImages} photos · at least ${ListingValidator.minImagesToSubmit} needed to submit',
                style: context.text.bodySmall,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = (constraints.maxWidth / 190).floor().clamp(2, 4);
            final width =
                (constraints.maxWidth - (columns - 1) * AppSpacing.md) /
                columns;
            return Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.md,
              children: [
                for (var i = 0; i < count; i++)
                  SizedBox(
                    width: width,
                    child: _Thumb(
                      image: images[i],
                      index: i,
                      isCover: images[i] == cover,
                      isFirst: i == 0,
                      isLast: i == count - 1,
                      onRemove: () => _remove(images[i]),
                      onSetCover: () => _setCover(images[i]),
                      onMove: (d) => _move(images[i], d),
                    ),
                  ),
                if (count < ListingValidator.maxImages)
                  SizedBox(
                    width: width,
                    child: AspectRatio(
                      aspectRatio: 4 / 3,
                      child: Material(
                        color: context.tokens.subtleSurface,
                        shape: RoundedRectangleBorder(
                          borderRadius: AppRadius.brMd,
                          side: BorderSide(
                            color: context.colors.primary.withValues(
                              alpha: 0.4,
                            ),
                          ),
                        ),
                        child: InkWell(
                          key: const Key('add-photos'),
                          borderRadius: AppRadius.brMd,
                          onTap: _picking ? null : _add,
                          child: Center(
                            child: _picking
                                ? const CircularProgressIndicator.adaptive()
                                : Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.add_photo_alternate_outlined,
                                        color: context.colors.primary,
                                        size: 30,
                                      ),
                                      const SizedBox(height: AppSpacing.xs),
                                      Text(
                                        'Add photos',
                                        style: context.text.labelLarge
                                            ?.copyWith(
                                              color: context.colors.primary,
                                            ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        if (widget.error != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            widget.error!,
            style: context.text.bodySmall?.copyWith(
              color: context.colors.error,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Tips: use bright, landscape photos. Start with the exterior or the best room, '
          'and include the kitchen, bathrooms and any outdoor space.',
          style: context.text.bodySmall,
        ),
      ],
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({
    required this.image,
    required this.index,
    required this.isCover,
    required this.isFirst,
    required this.isLast,
    required this.onRemove,
    required this.onSetCover,
    required this.onMove,
  });

  final ListingImageDraft image;
  final int index;
  final bool isCover;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onRemove;
  final VoidCallback onSetCover;
  final ValueChanged<int> onMove;

  @override
  Widget build(BuildContext context) {
    Widget smallButton(
      IconData icon,
      String tooltip,
      VoidCallback? onPressed,
    ) => Material(
      color: AppColors.surface.withValues(alpha: 0.94),
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: tooltip,
        iconSize: 18,
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints.tightFor(width: 34, height: 34),
        padding: EdgeInsets.zero,
        onPressed: onPressed,
        icon: Icon(icon, color: AppColors.textPrimary),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AspectRatio(
          aspectRatio: 4 / 3,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Container(
                decoration: BoxDecoration(
                  borderRadius: AppRadius.brMd,
                  border: isCover
                      ? Border.all(color: AppColors.accentGold, width: 3)
                      : null,
                ),
                child: AppNetworkImage(
                  image.url,
                  borderRadius: AppRadius.brMd,
                  semanticLabel: 'Photo ${index + 1}',
                ),
              ),
              if (isCover)
                Positioned(
                  left: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.accentGold,
                      borderRadius: AppRadius.brPill,
                    ),
                    child: Text(
                      'Cover',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.primaryDeep,
                      ),
                    ),
                  ),
                ),
              Positioned(
                right: 6,
                top: 6,
                child: smallButton(
                  Icons.close_rounded,
                  'Remove photo ${index + 1}',
                  onRemove,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            smallButton(
              Icons.chevron_left_rounded,
              'Move earlier',
              isFirst ? null : () => onMove(-1),
            ),
            smallButton(
              Icons.chevron_right_rounded,
              'Move later',
              isLast ? null : () => onMove(1),
            ),
            const Spacer(),
            if (!isCover)
              TextButton(
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: onSetCover,
                child: const Text('Set cover'),
              ),
          ],
        ),
      ],
    );
  }
}
