import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/responsive.dart';
import '../../../agent/providers/agent_providers.dart';
import '../../../locations/data/repositories/location_repository.dart';
import '../../../platform/presentation/widgets/ad_slot.dart';
import '../../../platform/providers/platform_providers.dart';
import '../../../../core/widgets/responsive_layout.dart';
import '../../../../shared/enums/ad_placement.dart';
import '../../../properties/providers/property_providers.dart';
import '../widgets/hero_section.dart';
import '../widgets/home_sections.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  static const scrollKey = Key('home-scroll');

  Future<void> _refresh(WidgetRef ref) async {
    ref
      ..invalidate(featuredPropertiesProvider)
      ..invalidate(recentPropertiesProvider)
      ..invalidate(verifiedAgentsProvider)
      ..invalidate(popularLocationsProvider)
      ..invalidate(liveAdsProvider(AdPlacement.homeBanner));
    await ref.read(featuredPropertiesProvider.future);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gap = SizedBox(
      height: context.responsive(mobile: 44.0, tablet: 72.0, desktop: 96.0),
    );
    final isMobile = context.isMobile;

    return Scaffold(
      body: RefreshIndicator.adaptive(
        onRefresh: () => _refresh(ref),
        child: CustomScrollView(
          key: HomeScreen.scrollKey,
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.only(
                  top: isMobile ? AppSpacing.xs : AppSpacing.xl,
                ),
                child: const HeroSection(),
              ),
            ),
            SliverList.list(
              children: [
                const ContentContainer(
                  child: Column(
                    children: [
                      AnnouncementBanner(
                        padding: EdgeInsets.only(top: AppSpacing.xl),
                      ),
                      AdSlot(
                        placement: AdPlacement.homeBanner,
                        padding: EdgeInsets.only(top: AppSpacing.xl),
                      ),
                    ],
                  ),
                ),
                gap,
                const FeaturedPropertiesSection(),
                gap,
                const CategoriesSection(),
                gap,
                const LocationsSection(),
                gap,
                const RecentPropertiesSection(),
                gap,
                const VerifiedAgentsSection(),
                gap,
                const PromoCtaSection(),
                gap,
                const HomeFooter(),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
