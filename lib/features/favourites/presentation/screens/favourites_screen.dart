import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/feedback_widgets.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../core/widgets/responsive_layout.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../properties/presentation/widgets/property_card.dart';
import '../../providers/favourites_providers.dart';

class FavouritesScreen extends ConsumerWidget {
  const FavouritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(savedPropertiesProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: saved.when(
          loading: () => const ContentContainer(
            verticalPadding: AppSpacing.xl,
            child: ResponsiveGrid(
              children: [PropertyCardSkeleton(), PropertyCardSkeleton()],
            ),
          ),
          error: (e, _) => ContentContainer(
            child: InlineRetry(
              message: describeError(e),
              onRetry: () => ref.invalidate(savedPropertiesProvider),
            ),
          ),
          data: (items) => items.isEmpty
              ? EmptyState(
                  icon: Icons.favorite_border_rounded,
                  title: 'No saved properties yet',
                  message: 'Tap the heart on any listing to keep it here and compare later.',
                  actionLabel: 'Explore properties',
                  onAction: () => context.goNamed(RouteNames.properties),
                )
              : SingleChildScrollView(
                  child: ContentContainer(
                    verticalPadding: AppSpacing.xl,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Saved properties',
                          style: context.responsive(
                            mobile: context.text.headlineSmall,
                            desktop: context.text.headlineLarge,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          items.length == 1
                              ? '1 property on your shortlist'
                              : '${items.length} properties on your shortlist',
                          style: context.text.bodyMedium,
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        ResponsiveGrid(
                          minTileWidth: 270,
                          children: [
                            for (final (i, p) in items.indexed)
                              Reveal(
                                key: ValueKey(p.id),
                                delay: Duration(milliseconds: 60 * (i % 6)),
                                child: PropertyCard(property: p),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
