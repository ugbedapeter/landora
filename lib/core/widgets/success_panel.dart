import 'package:material_ui/material_ui.dart';

import '../../shared/extensions/context_extensions.dart';
import '../theme/app_spacing.dart';
import 'app_button.dart';
import 'motion.dart';

/// Confirmation shown inside a sheet after something is sent: a tick that
/// draws itself, so the person sees the action land.
class SuccessPanel extends StatelessWidget {
  const SuccessPanel({super.key, required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: AppSpacing.lg),
        const DrawnTick(),
        const SizedBox(height: AppSpacing.lg),
        Reveal(
          delay: const Duration(milliseconds: 260),
          child: Column(
            children: [
              Text(
                title,
                style: context.text.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                message,
                style: context.text.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        AppButton(
          label: 'Done',
          expand: true,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ],
    );
  }
}

/// A green disc that pops in, then a tick drawn stroke by stroke.
class DrawnTick extends StatelessWidget {
  const DrawnTick({super.key, this.size = 68});
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.primary;
    return Semantics(
      label: 'Done',
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: reduceMotion(context)
            ? Duration.zero
            : const Duration(milliseconds: 900),
        builder: (context, t, _) {
          final pop = Curves.easeOutBack.transform((t / 0.45).clamp(0, 1));
          final draw = Curves.easeOutCubic.transform(
            ((t - 0.35) / 0.65).clamp(0, 1),
          );
          return Transform.scale(
            scale: 0.5 + 0.5 * pop,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: context.tokens.subtleSurface,
                border: Border.all(
                  color: color.withValues(alpha: 0.18),
                  width: 6,
                ),
              ),
              child: CustomPaint(
                painter: _TickPainter(progress: draw, color: color),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TickPainter extends CustomPainter {
  const _TickPainter({required this.progress, required this.color});
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final w = size.width;
    final path = Path()
      ..moveTo(w * 0.28, w * 0.52)
      ..lineTo(w * 0.44, w * 0.66)
      ..lineTo(w * 0.72, w * 0.36);
    final metric = path.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * progress),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.075
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_TickPainter old) =>
      old.progress != progress || old.color != color;
}
