import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../shared/enums/ad_placement.dart';
import '../../../platform/presentation/widgets/ad_slot.dart';
import '../../../../app/router/route_names.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/adaptive_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/feedback_widgets.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../core/widgets/responsive_layout.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../shared/enums/property_category.dart';
import '../../../../shared/enums/transaction_type.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/models/property.dart';
import '../../../authentication/providers/auth_providers.dart';
import '../../../locations/presentation/widgets/use_my_location.dart';
import '../../domain/explore_home_location.dart';
import '../../domain/entities/property_search_query.dart';
import '../../providers/property_providers.dart';
import '../widgets/property_card.dart';
import '../widgets/property_filters.dart';

/// Human headline for a query: "Houses for sale in Lagos".
String listingHeadline(PropertySearchQuery q) {
  final what = q.category?.pluralLabel ?? 'Properties';
  final how = switch (q.transactionType) {
    null => '',
    TransactionType.shortlet =>
      q.category == PropertyCategory.shortlet ? '' : ' for short let',
    final t => ' ${t.label.toLowerCase()}',
  };
  final place = q.city ?? q.lga ?? (q.state == 'FCT' ? 'FCT (Abuja)' : q.state);
  return '$what$how${place == null ? '' : ' in $place'}';
}

String _countLabel(int? total) => switch (total) {
  null => 'Searching…',
  0 => 'No properties found',
  1 => '1 property found',
  final n => '${Formatters.number(n)} properties found',
};

/// Height of the search field and the square filter button beside it.
const double _kSearchHeight = 52;

/// Vertical breathing room around the pinned search bar.
const double _kSearchBarPadding = 12;

/// List rows stop growing past this width so text stays readable.
const double _kListMaxWidth = 880;

/// The marketplace listing screen (Explore tab). Filters live in the URL,
/// so searches are shareable and browser navigation works on web.
class PropertyListingScreen extends ConsumerStatefulWidget {
  const PropertyListingScreen({
    super.key,
    this.query = const PropertySearchQuery(),
  });

  final PropertySearchQuery query;

  @override
  ConsumerState<PropertyListingScreen> createState() =>
      _PropertyListingScreenState();
}

class _PropertyListingScreenState extends ConsumerState<PropertyListingScreen>
    with SingleTickerProviderStateMixin {
  /// Plays once each time a new set of results lands, so the first rows
  /// cascade in. Rows read it, so scrolling back never replays it.
  late final _cascade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    value: 1,
  );
  late final _keyword = TextEditingController(text: widget.query.keyword);
  final _keywordFocus = FocusNode();
  final _scroll = ScrollController();
  final _showBackToTop = ValueNotifier(false);
  Timer? _debounce;

  /// User's grid/list choice. Null until they pick: then phones default to
  /// the list and wider screens to the grid.
  bool? _listView;

  PropertySearchQuery get _query => widget.query;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(PropertyListingScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_keywordFocus.hasFocus && _keyword.text != widget.query.keyword) {
      _keyword.text = widget.query.keyword;
    }
    if (oldWidget.query != widget.query && _scroll.hasClients) {
      _scroll.jumpTo(0);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _keyword.dispose();
    _keywordFocus.dispose();
    _scroll.dispose();
    _showBackToTop.dispose();
    _cascade.dispose();
    super.dispose();
  }

  void _apply(PropertySearchQuery q) {
    _debounce?.cancel();
    context.goNamed(
      RouteNames.properties,
      queryParameters: q.toQueryParameters(),
    );
  }

  void _onKeywordChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) _apply(_query.copyWith(keyword: value.trim()));
    });
  }

  void _onScroll() {
    _maybeLoadMore();
    if (_scroll.hasClients) {
      _showBackToTop.value = _scroll.offset > 1200;
    }
  }

  /// Infinite scroll: fetch the next page when near the end.
  void _maybeLoadMore() {
    if (!_scroll.hasClients) return;
    if (_scroll.position.extentAfter < 600) {
      ref.read(propertyFeedProvider(_query).notifier).loadMore();
    }
  }

  void _scrollToTop() {
    if (!_scroll.hasClients) return;
    if (reduceMotion(context)) {
      _scroll.jumpTo(0);
    } else {
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _openFilterSheet() async {
    final result = await showAdaptiveSheet<PropertySearchQuery>(
      context,
      builder: (_) => _FilterSheet(initial: _query),
    );
    if (result != null && result != _query) _apply(result);
  }

  @override
  Widget build(BuildContext context) {
    final feed = ref.watch(propertyFeedProvider(_query));
    // Results that don't fill the screen should still page in.
    ref.listen(propertyFeedProvider(_query), (prev, next) {
      if (next.hasValue && (prev == null || !prev.hasValue || prev.isLoading)) {
        if (!reduceMotion(context)) _cascade.forward(from: 0);
      }
      if (next.hasValue) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _maybeLoadMore());
      }
    });

    final isDesktop = context.isDesktop;
    final isMobile = context.isMobile;
    final listView = _listView ?? isMobile;
    final total = feed.value?.total;

    final viewToggle = _ViewToggle(
      listView: listView,
      onChanged: (v) {
        setState(() => _listView = v);
        if (!reduceMotion(context)) _cascade.forward(from: 0);
      },
    );
    final sort = SortDropdown(
      value: _query.sort,
      onChanged: (s) => _apply(_query.copyWith(sort: s)),
    );

    final results = _ResultsSlivers(
      query: _query,
      feed: feed,
      listView: listView,
      cascade: _cascade,
      onClearFilters: () => _apply(_query.clearFilters().copyWith(keyword: '')),
    );

    final scrollView = RefreshIndicator.adaptive(
      onRefresh: () => ref.refresh(propertyFeedProvider(_query).future),
      child: CustomScrollView(
        controller: _scroll,
        slivers: [
          SliverToBoxAdapter(
            child: _Heading(
              query: _query,
              total: total,
              // Wide screens keep sort and view beside the headline;
              // phones get them in the toolbar below the search.
              trailing: isMobile
                  ? null
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        sort,
                        const SizedBox(width: AppSpacing.sm),
                        viewToggle,
                      ],
                    ),
            ),
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: _PinnedSearchDelegate(
              child: _SearchBar(
                keyword: _keyword,
                keywordFocus: _keywordFocus,
                activeFilterCount: _query.activeFilterCount,
                showFilterButton: !isDesktop,
                onKeywordChanged: _onKeywordChanged,
                onSubmitted: (v) => _apply(_query.copyWith(keyword: v.trim())),
                onOpenFilters: _openFilterSheet,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: _Toolbar(
              query: _query,
              showCategoryChips: !isDesktop,
              controls: isMobile
                  ? Row(
                      children: [
                        Flexible(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: sort,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        viewToggle,
                      ],
                    )
                  : null,
              onChanged: _apply,
            ),
          ),
          SliverToBoxAdapter(
            child: _NearYouBanner(
              query: _query,
              onShowAll: () =>
                  _apply(_query.copyWith(state: null, city: null, lga: null)),
            ),
          ),
          const SliverToBoxAdapter(
            child: ContentContainer(
              maxWidth: double.infinity,
              child: AdSlot(
                placement: AdPlacement.exploreTop,
                padding: EdgeInsets.only(bottom: AppSpacing.lg),
              ),
            ),
          ),
          ...results.build(context),
          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.huge)),
        ],
      ),
    );

    return Scaffold(
      floatingActionButton: ValueListenableBuilder(
        valueListenable: _showBackToTop,
        builder: (context, show, _) => AnimatedScale(
          scale: show ? 1 : 0,
          duration: reduceMotion(context)
              ? Duration.zero
              : const Duration(milliseconds: 220),
          curve: Curves.easeOutBack,
          child: FloatingActionButton.small(
            heroTag: 'listing-back-to-top',
            tooltip: 'Back to top',
            onPressed: show ? _scrollToTop : null,
            child: const Icon(Icons.arrow_upward_rounded),
          ),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: isDesktop
            ? Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1440),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        width: 320,
                        child: Reveal(
                          duration: const Duration(milliseconds: 620),
                          offset: const Offset(-36, 0),
                          child: _FilterSidebar(
                            query: _query,
                            onChanged: _apply,
                          ),
                        ),
                      ),
                      VerticalDivider(width: 1, color: context.tokens.border),
                      Expanded(child: scrollView),
                    ],
                  ),
                ),
              )
            : scrollView,
      ),
    );
  }
}

/// Tells the user Explore is showing their own area (from sign-up or their
/// profile), with a one-tap way to widen the search.
class _NearYouBanner extends ConsumerWidget {
  const _NearYouBanner({required this.query, required this.onShowAll});

  final PropertySearchQuery query;
  final VoidCallback onShowAll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final show = ExploreHomeLocation.isHome(query, user);
    final banner = !show
        ? const SizedBox(width: double.infinity)
        : ContentContainer(
            key: const Key('near-you-banner'),
            maxWidth: double.infinity,
            child: Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.lg),
              child: Container(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.sm,
                  AppSpacing.sm,
                  AppSpacing.xs,
                  AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: context.tokens.subtleSurface,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    SizedBox.square(
                      dimension: 40,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          PulseRing(color: context.colors.primary, size: 40),
                          Icon(
                            Icons.location_on_rounded,
                            size: 20,
                            color: context.colors.primary,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Homes near you',
                            style: context.text.titleSmall,
                          ),
                          Text(
                            user!.locationLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      key: const Key('near-you-show-all'),
                      onPressed: onShowAll,
                      child: const Text('Show all'),
                    ),
                  ],
                ),
              ),
            ),
          );
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 320),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, a) => FadeTransition(
        opacity: a,
        child: SizeTransition(
          sizeFactor: a,
          alignment: Alignment.topCenter,
          child: child,
        ),
      ),
      child: banner,
    );
  }
}

/// Headline and result count, with optional controls aligned to the
/// bottom of the headline on wider screens.
class _Heading extends StatelessWidget {
  const _Heading({required this.query, required this.total, this.trailing});

  final PropertySearchQuery query;
  final int? total;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final headline = listingHeadline(query);
    final baseStyle = context.responsive(
      mobile: context.text.headlineSmall,
      desktop: context.text.headlineMedium,
    );

    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _Crossfade(
          child: Text(
            headline,
            key: ValueKey(headline),
            style: baseStyle?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -0.6,
              height: 1.15,
            ),
          ),
        ),
        const SizedBox(height: 6),
        _Crossfade(
          child: Text(
            _countLabel(total),
            key: ValueKey(total),
            style: context.text.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );

    return ContentContainer(
      maxWidth: double.infinity,
      child: Padding(
        padding: const EdgeInsets.only(
          top: AppSpacing.xl,
          bottom: AppSpacing.xs,
        ),
        child: Reveal(
          child: trailing == null
              ? titleBlock
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(child: titleBlock),
                    const SizedBox(width: AppSpacing.lg),
                    trailing!,
                  ],
                ),
        ),
      ),
    );
  }
}

/// Keeps the search field reachable while results scroll underneath.
class _PinnedSearchDelegate extends SliverPersistentHeaderDelegate {
  _PinnedSearchDelegate({required this.child});

  final Widget child;

  static const double _extent = _kSearchHeight + _kSearchBarPadding * 2;

  @override
  double get minExtent => _extent;

  @override
  double get maxExtent => _extent;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final stuck = shrinkOffset > 0 || overlapsContent;
    final background = Theme.of(context).scaffoldBackgroundColor;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      height: _extent,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        border: Border(
          bottom: BorderSide(
            color: stuck ? context.tokens.border : background.withAlpha(0),
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: stuck ? 0.05 : 0),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ContentContainer(maxWidth: double.infinity, child: child),
    );
  }

  @override
  bool shouldRebuild(_PinnedSearchDelegate oldDelegate) =>
      oldDelegate.child != child;
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({
    required this.keyword,
    required this.keywordFocus,
    required this.activeFilterCount,
    required this.showFilterButton,
    required this.onKeywordChanged,
    required this.onSubmitted,
    required this.onOpenFilters,
  });

  final TextEditingController keyword;
  final FocusNode keywordFocus;
  final int activeFilterCount;
  final bool showFilterButton;
  final ValueChanged<String> onKeywordChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onOpenFilters;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(14);
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: color, width: width),
        );

    final field = TextField(
      key: const Key('listing-search'),
      controller: keyword,
      focusNode: keywordFocus,
      onChanged: onKeywordChanged,
      onSubmitted: onSubmitted,
      textInputAction: TextInputAction.search,
      textAlignVertical: TextAlignVertical.center,
      style: context.text.bodyLarge,
      decoration: InputDecoration(
        hintText: 'Search by area, city or keyword',
        filled: true,
        fillColor: colors.surfaceContainerLowest,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        prefixIcon: Icon(Icons.search_rounded, color: colors.onSurfaceVariant),
        border: border(context.tokens.border),
        enabledBorder: border(context.tokens.border),
        focusedBorder: border(colors.primary, 1.6),
        suffixIcon: ValueListenableBuilder(
          valueListenable: keyword,
          builder: (_, value, _) => value.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  tooltip: 'Clear search',
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () {
                    keyword.clear();
                    onSubmitted('');
                  },
                ),
        ),
      ),
    );

    // The field lifts with a soft green glow while you type in it.
    final search = ListenableBuilder(
      listenable: keywordFocus,
      child: field,
      builder: (context, child) => AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: colors.primary.withValues(
                alpha: keywordFocus.hasFocus ? 0.16 : 0,
              ),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: child,
      ),
    );

    return SizedBox(
      height: _kSearchHeight,
      child: Row(
        children: [
          Expanded(child: search),
          if (showFilterButton) ...[
            const SizedBox(width: AppSpacing.sm),
            Stack(
              clipBehavior: Clip.none,
              children: [
                PressScale(
                  scale: 0.92,
                  child: SizedBox.square(
                    dimension: _kSearchHeight,
                    child: IconButton.outlined(
                      key: const Key('open-filters'),
                      tooltip: 'Filters',
                      onPressed: onOpenFilters,
                      style: IconButton.styleFrom(
                        animationDuration: const Duration(milliseconds: 240),
                        side: BorderSide(
                          color: activeFilterCount > 0
                              ? colors.primary
                              : context.tokens.border,
                        ),
                        backgroundColor: activeFilterCount > 0
                            ? colors.primaryContainer
                            : colors.surfaceContainerLowest,
                        shape: RoundedRectangleBorder(borderRadius: radius),
                      ),
                      icon: const Icon(Icons.tune_rounded),
                    ),
                  ),
                ),
                Positioned(
                  right: -5,
                  top: -5,
                  child: IgnorePointer(
                    child: _CountBubble(count: activeFilterCount),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Category quick-picks (narrow screens), applied filters, and on phones
/// the sort and view controls.
class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.query,
    required this.showCategoryChips,
    required this.controls,
    required this.onChanged,
  });

  final PropertySearchQuery query;
  final bool showCategoryChips;
  final Widget? controls;
  final ValueChanged<PropertySearchQuery> onChanged;

  @override
  Widget build(BuildContext context) {
    final hasFilters = query.activeFilterCount > 0;
    final chips = SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: PropertyCategory.values.length + 2,
        // The "Near me" chip hides itself where the device can't be
        // located; no gap is left for it then.
        separatorBuilder: (_, i) => i == 0
            ? const SizedBox.shrink()
            : const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, i) {
          if (i == 0) {
            return NearMeChip(
              padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
              onLocated: (place) => onChanged(query.near(place)),
            );
          }
          final c = i == 1 ? null : PropertyCategory.values[i - 2];
          return Reveal(
            delay: Duration(milliseconds: 160 + 45 * i),
            offset: const Offset(24, 0),
            child: PressScale(
              scale: 0.94,
              child: ChoiceChip(
                label: Text(c?.pluralLabel ?? 'All'),
                selected: query.category == c,
                showCheckmark: false,
                onSelected: (_) => onChanged(query.copyWith(category: c)),
              ),
            ),
          );
        },
      ),
    );

    return ContentContainer(
      maxWidth: double.infinity,
      child: Padding(
        padding: const EdgeInsets.only(
          top: AppSpacing.xs,
          bottom: AppSpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showCategoryChips) chips,
            // Applied filters slide the content down rather than jump.
            AnimatedSize(
              duration: reduceMotion(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topLeft,
              child: hasFilters
                  ? Padding(
                      padding: EdgeInsets.only(
                        top: showCategoryChips ? AppSpacing.md : 0,
                      ),
                      child: ActiveFilterChips(
                        value: query,
                        onChanged: onChanged,
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
            if (controls != null)
              Padding(
                padding: EdgeInsets.only(
                  top: showCategoryChips || hasFilters ? AppSpacing.md : 0,
                ),
                child: controls,
              ),
          ],
        ),
      ),
    );
  }
}

/// Two-state grid/list switch.
class _ViewToggle extends StatelessWidget {
  const _ViewToggle({required this.listView, required this.onChanged});

  final bool listView;
  final ValueChanged<bool> onChanged;

  static const _segmentSize = Size(38, 32);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.tokens.border),
      ),
      child: SizedBox(
        width: _segmentSize.width * 2 + 2,
        height: _segmentSize.height,
        child: Stack(
          children: [
            AnimatedAlign(
              alignment: listView
                  ? Alignment.centerRight
                  : Alignment.centerLeft,
              duration: reduceMotion(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 280),
              curve: Curves.easeOutBack,
              child: Container(
                width: _segmentSize.width,
                height: _segmentSize.height,
                decoration: BoxDecoration(
                  color: colors.secondaryContainer,
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
            ),
            Row(
              children: [
                _segment(
                  context,
                  Icons.grid_view_rounded,
                  'Grid view',
                  !listView,
                  () => onChanged(false),
                ),
                const SizedBox(width: 2),
                _segment(
                  context,
                  Icons.view_agenda_outlined,
                  'List view',
                  listView,
                  () => onChanged(true),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _segment(
    BuildContext context,
    IconData icon,
    String label,
    bool selected,
    VoidCallback onTap,
  ) {
    final colors = Theme.of(context).colorScheme;
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(9),
            onTap: selected ? null : onTap,
            child: SizedBox(
              width: _segmentSize.width,
              height: _segmentSize.height,
              child: TweenAnimationBuilder<Color?>(
                tween: ColorTween(
                  end: selected
                      ? colors.onSecondaryContainer
                      : colors.onSurfaceVariant,
                ),
                duration: const Duration(milliseconds: 220),
                builder: (context, color, _) => AnimatedScale(
                  scale: selected ? 1 : 0.9,
                  duration: const Duration(milliseconds: 220),
                  child: Icon(icon, size: 18, color: color),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A small round count that pops in, bumps when the number changes and
/// shrinks away at zero.
class _CountBubble extends StatelessWidget {
  const _CountBubble({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final still = reduceMotion(context);
    return AnimatedScale(
      scale: count > 0 ? 1 : 0,
      duration: still ? Duration.zero : const Duration(milliseconds: 260),
      curve: count > 0 ? Curves.easeOutBack : Curves.easeIn,
      child: AnimatedSwitcher(
        duration: still ? Duration.zero : const Duration(milliseconds: 240),
        transitionBuilder: (child, animation) => ScaleTransition(
          scale: Tween(begin: 0.4, end: 1.0).animate(
            CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
          ),
          child: FadeTransition(opacity: animation, child: child),
        ),
        child: Container(
          key: ValueKey(count),
          constraints: const BoxConstraints(minWidth: 20),
          height: 20,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: colors.primary,
            borderRadius: BorderRadius.circular(99),
          ),
          child: Text(
            '$count',
            semanticsLabel: count == 1 ? '1 filter on' : '$count filters on',
            style: context.text.labelSmall?.copyWith(
              color: colors.onPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

/// Swaps short text with a quick fade and lift, left-aligned.
class _Crossfade extends StatelessWidget {
  const _Crossfade({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: reduceMotion(context)
          ? Duration.zero
          : const Duration(milliseconds: 280),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.centerLeft,
        children: [...previous, ?current],
      ),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, 0.25),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// Builds the result slivers for the current feed state.
class _ResultsSlivers {
  const _ResultsSlivers({
    required this.query,
    required this.feed,
    required this.listView,
    required this.cascade,
    required this.onClearFilters,
  });

  final PropertySearchQuery query;
  final AsyncValue<PropertyFeed> feed;
  final bool listView;
  final Animation<double> cascade;
  final VoidCallback onClearFilters;

  List<Widget> build(BuildContext context) {
    Widget padded(Widget child) =>
        ContentContainer(maxWidth: double.infinity, child: child);

    return feed.when(
      skipLoadingOnRefresh: true,
      loading: () => [
        SliverToBoxAdapter(
          child: padded(
            listView
                ? Align(
                    alignment: Alignment.topLeft,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: _kListMaxWidth,
                      ),
                      child: Column(
                        children: [
                          for (var i = 0; i < 4; i++)
                            const Padding(
                              padding: EdgeInsets.only(bottom: AppSpacing.md),
                              child: PropertyCardSkeleton(),
                            ),
                        ],
                      ),
                    ),
                  )
                : ResponsiveGrid(
                    minTileWidth: 270,
                    maxColumns: 3,
                    children: [
                      for (var i = 0; i < 6; i++) const PropertyCardSkeleton(),
                    ],
                  ),
          ),
        ),
      ],
      error: (e, _) => [
        SliverToBoxAdapter(
          child: padded(
            Consumer(
              builder: (context, ref, _) => InlineRetry(
                message: describeError(e),
                onRetry: () => ref.invalidate(propertyFeedProvider(query)),
              ),
            ),
          ),
        ),
      ],
      data: (data) {
        if (data.items.isEmpty) {
          return [
            SliverToBoxAdapter(
              child: EmptyState(
                icon: Icons.search_off_rounded,
                title: 'No properties match',
                message: query.isEmpty
                    ? 'There are no published listings yet. Check back soon.'
                    : 'Try removing a filter or searching a nearby area.',
                actionLabel: query.isEmpty ? null : 'Clear filters',
                onAction: query.isEmpty ? null : onClearFilters,
              ),
            ),
          ];
        }
        return [
          SliverLayoutBuilder(
            builder: (context, constraints) {
              final width =
                  constraints.crossAxisExtent - 2 * context.pageGutter;
              final columns = listView
                  ? 1
                  : gridColumnsForWidth(width, minTileWidth: 270).clamp(1, 3);
              final rows = (data.items.length / columns).ceil();
              return SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: context.pageGutter),
                sliver: SliverList.builder(
                  itemCount: rows,
                  itemBuilder: (context, row) {
                    final start = row * columns;
                    final slice = data.items.skip(start).take(columns).toList();
                    return Padding(
                      padding: EdgeInsets.only(
                        bottom: listView ? AppSpacing.md : AppSpacing.xl,
                      ),
                      child: _Cascade(
                        animation: cascade,
                        index: row,
                        child: _ResultRow(
                          items: slice,
                          columns: columns,
                          listView: listView,
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
          SliverToBoxAdapter(
            child: padded(_FeedFooter(query: query, feed: data)),
          ),
        ];
      },
    );
  }
}

/// Rises and fades the first few rows in on a shared clock; later rows
/// reveal themselves on scroll.
class _Cascade extends StatelessWidget {
  const _Cascade({
    required this.animation,
    required this.index,
    required this.child,
  });

  final Animation<double> animation;
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Rows below the first screenful rise in as they are scrolled to.
    if (index > 5) return Reveal(child: child);
    final start = index * 0.09;
    final curve = Interval(start, start + 0.5, curve: Curves.easeOutCubic);
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final t = curve.transform(animation.value);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, 22 * (1 - t)),
            child: child,
          ),
        );
      },
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({
    required this.items,
    required this.columns,
    required this.listView,
  });

  final List<Property> items;
  final int columns;
  final bool listView;

  @override
  Widget build(BuildContext context) {
    if (listView) {
      return Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _kListMaxWidth),
          child: PropertyListTile(property: items.single),
        ),
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < columns; i++) ...[
          if (i > 0) const SizedBox(width: 20),
          Expanded(
            child: i < items.length
                ? PropertyCard(property: items[i])
                : const SizedBox.shrink(),
          ),
        ],
      ],
    );
  }
}

class _FeedFooter extends ConsumerWidget {
  const _FeedFooter({required this.query, required this.feed});

  final PropertySearchQuery query;
  final PropertyFeed feed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Widget child;
    if (feed.isLoadingMore) {
      child = const SizedBox.square(
        dimension: 28,
        child: CircularProgressIndicator.adaptive(strokeWidth: 2.5),
      );
    } else if (feed.loadMoreError != null) {
      child = InlineRetry(
        message: describeError(feed.loadMoreError!),
        onRetry: () =>
            ref.read(propertyFeedProvider(query).notifier).loadMore(),
      );
    } else if (feed.hasMore) {
      child = AppButton.secondary(
        label: 'Load more',
        onPressed: () =>
            ref.read(propertyFeedProvider(query).notifier).loadMore(),
      );
    } else if (feed.total > PropertyFeedController.pageSize) {
      child = Text(
        'You’ve seen all ${Formatters.number(feed.total)} properties',
        style: context.text.bodySmall,
      );
    } else {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: Center(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 260),
          child: KeyedSubtree(
            key: ValueKey(
              feed.isLoadingMore
                  ? 'loading'
                  : feed.loadMoreError != null
                  ? 'error'
                  : feed.hasMore
                  ? 'more'
                  : 'end',
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Desktop filters: a fixed header with the active count and reset,
/// over a scrolling body that applies changes live.
class _FilterSidebar extends StatelessWidget {
  const _FilterSidebar({required this.query, required this.onChanged});

  final PropertySearchQuery query;
  final ValueChanged<PropertySearchQuery> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final count = query.activeFilterCount;

    // Material (not a ColoredBox) so the switch tiles' ink shows.
    return Material(
      color: colors.surfaceContainerLow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.md,
            ),
            child: SizedBox(
              height: 40,
              child: Row(
                children: [
                  Icon(Icons.tune_rounded, size: 20, color: colors.primary),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: Text(
                      'Filters',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _CountBubble(count: count),
                  const Spacer(),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween(
                          begin: const Offset(0.3, 0),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: count > 0
                        ? TextButton(
                            key: const ValueKey('reset'),
                            onPressed: () => onChanged(query.clearFilters()),
                            child: const Text('Reset all'),
                          )
                        : const SizedBox.shrink(key: ValueKey('no-reset')),
                  ),
                ],
              ),
            ),
          ),
          Divider(height: 1, color: context.tokens.border),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.lg,
                AppSpacing.xl,
                AppSpacing.huge,
              ),
              child: PropertyFilters(value: query, onChanged: onChanged),
            ),
          ),
        ],
      ),
    );
  }
}

/// Mobile/tablet filters: edits a draft and applies it in one go.
class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.initial});
  final PropertySearchQuery initial;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late PropertySearchQuery _draft = widget.initial;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.88,
      ),
      child: SheetScaffold(
        title: 'Filters',
        footer: Row(
          children: [
            Expanded(
              child: AppButton.secondary(
                label: 'Reset',
                onPressed: _draft.activeFilterCount == 0
                    ? null
                    : () => setState(() => _draft = _draft.clearFilters()),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              flex: 2,
              child: AppButton(
                key: const Key('apply-filters'),
                label: 'Show results',
                onPressed: () => Navigator.of(context).pop(_draft),
              ),
            ),
          ],
        ),
        child: PropertyFilters(
          value: _draft,
          onChanged: (q) => setState(() => _draft = q),
        ),
      ),
    );
  }
}
