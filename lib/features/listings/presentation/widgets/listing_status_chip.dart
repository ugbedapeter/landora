import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../shared/enums/listing_status.dart';
import '../../../../shared/extensions/context_extensions.dart';

/// Colour-coded listing status.
class ListingStatusChip extends StatelessWidget {
  const ListingStatusChip({super.key, required this.status});

  final ListingStatus status;

  static (Color, IconData) styleFor(BuildContext context, ListingStatus s) =>
      switch (s) {
        ListingStatus.draft => (
          context.tokens.textSecondary,
          Icons.edit_note_rounded,
        ),
        ListingStatus.pendingReview => (
          AppColors.warning,
          Icons.hourglass_top_rounded,
        ),
        ListingStatus.published => (AppColors.success, Icons.public_rounded),
        ListingStatus.sold || ListingStatus.rented => (
          context.colors.primary,
          Icons.handshake_outlined,
        ),
        ListingStatus.rejected => (
          context.colors.error,
          Icons.report_gmailerrorred_rounded,
        ),
        ListingStatus.archived => (
          context.tokens.textSecondary,
          Icons.inventory_2_outlined,
        ),
      };

  @override
  Widget build(BuildContext context) {
    final (color, icon) = styleFor(context, status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: AppRadius.brPill,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              status.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.labelSmall?.copyWith(
                color: color,
                letterSpacing: 0.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
