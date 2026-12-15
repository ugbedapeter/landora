import 'package:material_ui/material_ui.dart';

import '../../shared/extensions/context_extensions.dart';
import '../theme/app_radius.dart';

/// Gently pulsing placeholder block for loading states.
class SkeletonBox extends StatefulWidget {
  const SkeletonBox({
    super.key,
    this.width,
    this.height,
    this.borderRadius = AppRadius.brMd,
  });

  final double? width;
  final double? height;
  final BorderRadius borderRadius;

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.55, end: 1).animate(_controller),
      child: Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: context.tokens.imagePlaceholder,
          borderRadius: widget.borderRadius,
        ),
      ),
    );
  }
}

/// Skeleton shaped like a property card.
class PropertyCardSkeleton extends StatelessWidget {
  const PropertyCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AspectRatio(
          aspectRatio: 4 / 3,
          child: SkeletonBox(borderRadius: AppRadius.brLg),
        ),
        SizedBox(height: 14),
        SkeletonBox(width: 120, height: 18),
        SizedBox(height: 10),
        SkeletonBox(height: 14),
        SizedBox(height: 8),
        SkeletonBox(width: 160, height: 14),
      ],
    );
  }
}

/// Compact inline error with retry, for failed section loads.
class InlineRetry extends StatelessWidget {
  const InlineRetry({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Row(
        children: [
          Icon(Icons.cloud_off_rounded, color: context.tokens.textSecondary),
          const SizedBox(width: 12),
          Expanded(child: Text(message, style: context.text.bodyMedium)),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
