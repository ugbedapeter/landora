import 'package:material_ui/material_ui.dart';

import '../theme/app_dimensions.dart';
import '../utils/responsive.dart';

/// Builds a different widget per screen size. Prefer this over sprinkling
/// width checks through build methods when layouts differ structurally.
class ResponsiveLayout extends StatelessWidget {
  const ResponsiveLayout({
    super.key,
    required this.mobile,
    this.tablet,
    this.desktop,
  });

  final WidgetBuilder mobile;
  final WidgetBuilder? tablet;
  final WidgetBuilder? desktop;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = screenSizeForWidth(MediaQuery.sizeOf(context).width);
        final builder = switch (size) {
          ScreenSize.desktop => desktop ?? tablet ?? mobile,
          ScreenSize.tablet => tablet ?? mobile,
          ScreenSize.mobile => mobile,
        };
        return builder(context);
      },
    );
  }
}

/// Centers content and caps it at [maxWidth], with responsive side gutters.
/// Every page section goes through this so wide screens never stretch.
class ContentContainer extends StatelessWidget {
  const ContentContainer({
    super.key,
    required this.child,
    this.maxWidth = AppDimensions.maxContentWidth,
    this.padGutters = true,
    this.verticalPadding = 0,
  });

  final Widget child;
  final double maxWidth;
  final bool padGutters;
  final double verticalPadding;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxWidth + (padGutters ? context.pageGutter * 2 : 0),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: padGutters ? context.pageGutter : 0,
            vertical: verticalPadding,
          ),
          child: child,
        ),
      ),
    );
  }
}

/// A grid that picks its column count from the available width.
class ResponsiveGrid extends StatelessWidget {
  const ResponsiveGrid({
    super.key,
    required this.children,
    this.minTileWidth = 260,
    this.maxColumns = 4,
    this.spacing = 20,
    this.runSpacing = 28,
  });

  final List<Widget> children;
  final double minTileWidth;
  final int maxColumns;
  final double spacing;
  final double runSpacing;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = gridColumnsForWidth(
          constraints.maxWidth,
          minTileWidth: minTileWidth,
        ).clamp(1, maxColumns);
        final tileWidth =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        // Wrap shrinks to its content; pin it to the full width so a grid
        // with few items starts at the left rather than being centred.
        return SizedBox(
          width: constraints.maxWidth,
          child: Wrap(
            spacing: spacing,
            runSpacing: runSpacing,
            children: [
              for (final child in children)
                SizedBox(width: tileWidth, child: child),
            ],
          ),
        );
      },
    );
  }
}
