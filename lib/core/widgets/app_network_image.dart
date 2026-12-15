import 'package:material_ui/material_ui.dart';

import '../../shared/extensions/context_extensions.dart';
import '../services/memory_image_store.dart';
import '../theme/app_dimensions.dart';

/// Network image with a neutral placeholder, a fade-in, and a graceful
/// fallback when the image cannot load (offline, 404, tests).
class AppNetworkImage extends StatelessWidget {
  const AppNetworkImage(
    this.url, {
    super.key,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.semanticLabel,
  });

  final String url;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final placeholderColor = context.tokens.imagePlaceholder;
    final fallback = ColoredBox(
      color: placeholderColor,
      child: Center(
        child: Icon(
          Icons.home_work_outlined,
          color: context.tokens.textSecondary.withValues(alpha: 0.5),
          size: 32,
        ),
      ),
    );

    final memoryBytes = MemoryImageStore.isMemoryUrl(url)
        ? MemoryImageStore.get(url)
        : null;

    Widget image = url.isEmpty
        ? fallback
        : memoryBytes != null
        ? Image.memory(
            memoryBytes,
            fit: fit,
            semanticLabel: semanticLabel,
            excludeFromSemantics: semanticLabel == null,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => fallback,
          )
        : MemoryImageStore.isMemoryUrl(url)
        ? fallback
        : Image.network(
            url,
            fit: fit,
            semanticLabel: semanticLabel,
            excludeFromSemantics: semanticLabel == null,
            gaplessPlayback: true,
            frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
              if (wasSynchronouslyLoaded) return child;
              return Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: placeholderColor),
                  AnimatedOpacity(
                    opacity: frame == null ? 0 : 1,
                    duration: AppDurations.slow,
                    curve: Curves.easeOut,
                    child: child,
                  ),
                ],
              );
            },
            errorBuilder: (_, _, _) => fallback,
          );

    if (borderRadius != null) {
      image = ClipRRect(borderRadius: borderRadius!, child: image);
    }
    return image;
  }
}
