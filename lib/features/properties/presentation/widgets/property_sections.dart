import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../shared/enums/listing_status.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/models/property.dart';
import '../../domain/entities/amenity.dart';

/// White, bordered card that holds one block of the details page.
class DetailsCard extends StatelessWidget {
  const DetailsCard({
    super.key,
    required this.child,
    this.title,
    this.trailing,
  });

  final String? title;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final pad = context.screenWidth < 600 ? AppSpacing.lg + 2 : AppSpacing.xxl;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(pad),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: AppRadius.brLg,
        border: Border.all(color: context.tokens.border),
        boxShadow: AppShadows.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Row(
              children: [
                Expanded(child: Text(title!, style: context.text.titleLarge)),
                ?trailing,
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          child,
        ],
      ),
    );
  }
}

/// Human wording for a listing's availability.
String availabilityLabel(ListingStatus s) => switch (s) {
  ListingStatus.published => 'Available',
  ListingStatus.sold => 'Sold',
  ListingStatus.rented => 'Rented',
  _ => s.label,
};

/// Short public reference for a listing, e.g. "LN-3F9A1C".
String listingReference(Property p) {
  final raw = p.id.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();
  return 'LN-${raw.length > 6 ? raw.substring(0, 6) : raw}';
}

/// Floor area for buildings, land size otherwise.
double? _sizeOf(Property p) => p.category.hasFloorArea
    ? (p.sizeSqm ?? p.landSizeSqm)
    : (p.landSizeSqm ?? p.sizeSqm);

class _Stat {
  const _Stat(this.icon, this.value, this.label);
  final IconData icon;
  final String value;
  final String label;
}

List<_Stat> _statsOf(Property p) {
  final size = _sizeOf(p);
  return [
    _Stat(
      Icons.bed_outlined,
      p.category.hasBedrooms && p.bedrooms != null ? '${p.bedrooms}' : '—',
      'Bedrooms',
    ),
    _Stat(
      Icons.bathtub_outlined,
      p.category.hasBathrooms && p.bathrooms != null ? '${p.bathrooms}' : '—',
      'Bathrooms',
    ),
    _Stat(
      Icons.crop_free_rounded,
      size != null ? '${Formatters.area(size)} m²' : '—',
      'Size',
    ),
    _Stat(p.category.icon, p.category.label, 'Type'),
  ];
}

/// The four headline facts. Cards on wide layouts, a compact strip on phones.
class KeyStats extends StatelessWidget {
  const KeyStats({super.key, required this.property});
  final Property property;

  @override
  Widget build(BuildContext context) {
    final stats = _statsOf(property);
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 520) return _CompactStats(stats: stats);
        const gap = AppSpacing.lg;
        final width = (constraints.maxWidth - gap * 3) / 4;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (var i = 0; i < stats.length; i++)
              SizedBox(
                width: width,
                child: Reveal(
                  delay: Duration(milliseconds: 80 * i),
                  child: _StatCard(stat: stats[i]),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.stat});
  final _Stat stat;

  @override
  Widget build(BuildContext context) {
    return HoverLift(
      borderRadius: AppRadius.brLg,
      restShadow: const [],
      hoverShadow: AppShadows.md,
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg + 4,
          AppSpacing.lg + 2,
          AppSpacing.lg,
          AppSpacing.lg + 2,
        ),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: AppRadius.brLg,
          border: Border.all(color: context.tokens.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(stat.icon, size: 22, color: context.colors.primary),
            const SizedBox(height: AppSpacing.lg),
            Text(
              stat.value,
              style: context.text.titleMedium?.copyWith(fontSize: 18),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(stat.label, style: context.text.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _CompactStats extends StatelessWidget {
  const _CompactStats({required this.stats});
  final List<_Stat> stats;

  @override
  Widget build(BuildContext context) {
    // On phones the type is already in the tags; keep the strip to three.
    final shown = stats.take(3).where((s) => s.value != '—').toList();
    if (shown.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      decoration: BoxDecoration(
        border: Border.symmetric(
          horizontal: BorderSide(color: context.tokens.border),
        ),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            for (var i = 0; i < shown.length; i++) ...[
              if (i > 0)
                VerticalDivider(width: 1, color: context.tokens.border),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      shown[i].icon,
                      size: 18,
                      color: context.tokens.textSecondary,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        shown[i].label == 'Size'
                            ? shown[i].value
                            : '${shown[i].value} ${shown[i].label.toLowerCase()}',
                        style: context.text.bodySmall?.copyWith(
                          color: context.tokens.textPrimary,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Label/value rows for the details table. Only facts that apply to the
/// listing's category and were provided are included.
List<(String, String)> propertyDetailRows(Property p) {
  final c = p.category;
  return [
    ('Property type', c.label),
    ('Transaction', p.transactionType.label),
    if (c.hasBedrooms && p.bedrooms != null) ('Bedrooms', '${p.bedrooms}'),
    if (c.hasBathrooms && p.bathrooms != null) ('Bathrooms', '${p.bathrooms}'),
    if (c.hasToilets && p.toilets != null) ('Toilets', '${p.toilets}'),
    if (c.hasParking && p.parkingSpaces != null)
      (
        'Parking',
        '${p.parkingSpaces} ${p.parkingSpaces == 1 ? 'space' : 'spaces'}',
      ),
    if (c.hasFloorArea && p.sizeSqm != null)
      ('Floor area', '${Formatters.area(p.sizeSqm!)} m²'),
    if (c.hasLandSize && p.landSizeSqm != null)
      ('Land size', '${Formatters.area(p.landSizeSqm!)} m²'),
    ('Price negotiable', p.negotiable ? 'Yes' : 'No'),
    ('Availability', availabilityLabel(p.status)),
    ('Listed', Formatters.date(p.listedAt).split(', ').last),
    ('Reference', listingReference(p)),
  ];
}

/// Two-column (one on phones) table of label/value rows.
class DetailsTable extends StatelessWidget {
  const DetailsTable({super.key, required this.rows});
  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final twoCol = constraints.maxWidth >= 560;
        Widget row((String, String) r) => Container(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md + 2),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: context.tokens.border)),
          ),
          child: Row(
            children: [
              Expanded(child: Text(r.$1, style: context.text.bodyMedium)),
              const SizedBox(width: AppSpacing.md),
              Flexible(
                child: Text(
                  r.$2,
                  textAlign: TextAlign.right,
                  style: context.text.titleSmall,
                ),
              ),
            ],
          ),
        );
        if (!twoCol) {
          return Column(children: [for (final r in rows) row(r)]);
        }
        const gap = AppSpacing.xl + 4;
        final width = (constraints.maxWidth - gap) / 2;
        return Wrap(
          spacing: gap,
          children: [
            for (final r in rows) SizedBox(width: width, child: row(r)),
          ],
        );
      },
    );
  }
}

/// Amenities as a tidy checklist grid.
class AmenitiesGrid extends StatelessWidget {
  const AmenitiesGrid({super.key, required this.amenityIds});
  final List<String> amenityIds;

  @override
  Widget build(BuildContext context) {
    final amenities = amenityIds
        .map(Amenities.byId)
        .whereType<Amenity>()
        .toList();
    if (amenities.isEmpty) {
      return Text(
        'The agent hasn’t listed amenities for this property.',
        style: context.text.bodyMedium,
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 640
            ? 3
            : (constraints.maxWidth >= 300 ? 2 : 1);
        const gap = AppSpacing.lg;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: AppSpacing.md + 2,
          children: [
            for (var i = 0; i < amenities.length; i++)
              SizedBox(
                width: width,
                child: Reveal(
                  delay: Duration(milliseconds: 40 * i),
                  offset: const Offset(0, 12),
                  child: Row(
                    children: [
                      Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: context.tokens.subtleSurface,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.check_rounded,
                          size: 16,
                          color: context.colors.primary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm + 2),
                      Expanded(
                        child: Text(
                          amenities[i].label,
                          style: context.text.bodyMedium?.copyWith(
                            color: context.tokens.textPrimary,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Address breakdown with an illustrative area map and a link out to a
/// real map. Coordinates aren't stored yet, so the drawing is decorative
/// and labelled as approximate.
class LocationMap extends StatelessWidget {
  const LocationMap({super.key, required this.property});
  final Property property;

  Future<void> _openMaps(BuildContext context) async {
    final query = property.fullAddress.isEmpty
        ? property.locationLabel
        : property.fullAddress;
    final uri = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': '$query, Nigeria',
    });
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      context.showSnack('Couldn’t open maps on this device.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = property;
    final rows = [
      if (p.address.isNotEmpty) ('Address', p.address),
      ('City / area', p.city),
      if (p.lga != null && p.lga!.isNotEmpty) ('Local government', p.lga!),
      ('State', p.state == 'FCT' ? 'FCT (Abuja)' : p.state),
    ];
    final mapHeight = context.screenWidth < 600 ? 200.0 : 260.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: AppRadius.brMd,
          child: SizedBox(
            height: mapHeight,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CustomPaint(
                  painter: _AreaMapPainter(
                    seed: p.id.hashCode,
                    base: context.tokens.imagePlaceholder,
                    road: context.colors.surface,
                    park: context.tokens.subtleSurface,
                    accent: context.colors.primary,
                  ),
                ),
                Center(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      PulseRing(color: context.colors.primary, size: 96),
                      Transform.translate(
                        offset: const Offset(0, -12),
                        child: Icon(
                          Icons.location_on_rounded,
                          size: 38,
                          color: context.colors.primary,
                          shadows: const [
                            Shadow(color: Color(0x33000000), blurRadius: 8),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  right: AppSpacing.md,
                  bottom: AppSpacing.md,
                  child: PressScale(
                    child: Material(
                      color: context.colors.surface,
                      borderRadius: AppRadius.brPill,
                      elevation: 2,
                      shadowColor: const Color(0x33000000),
                      child: InkWell(
                        borderRadius: AppRadius.brPill,
                        onTap: () => _openMaps(context),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 9,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.map_outlined,
                                size: 16,
                                color: context.colors.primary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Open in Maps',
                                style: context.text.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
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
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Map shows the general area only. Confirm the exact location with '
          'the agent before you visit.',
          style: context.text.bodySmall,
        ),
        const SizedBox(height: AppSpacing.md),
        DetailsTable(rows: rows),
      ],
    );
  }
}

/// A quiet, street-map-like drawing, varied per listing.
class _AreaMapPainter extends CustomPainter {
  _AreaMapPainter({
    required this.seed,
    required this.base,
    required this.road,
    required this.park,
    required this.accent,
  });

  final int seed;
  final Color base;
  final Color road;
  final Color park;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(seed);
    canvas.drawRect(Offset.zero & size, Paint()..color = base);

    final parkPaint = Paint()..color = park;
    for (var i = 0; i < 3; i++) {
      final w = 60 + rnd.nextDouble() * 90;
      final h = 40 + rnd.nextDouble() * 60;
      final x = rnd.nextDouble() * (size.width - w);
      final y = rnd.nextDouble() * (size.height - h);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, w, h),
          const Radius.circular(10),
        ),
        parkPaint,
      );
    }

    final minor = Paint()
      ..color = road
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (
      var x = rnd.nextDouble() * 40;
      x < size.width;
      x += 46 + rnd.nextDouble() * 50
    ) {
      canvas.drawLine(Offset(x, 0), Offset(x + 10, size.height), minor);
    }
    for (
      var y = rnd.nextDouble() * 30;
      y < size.height;
      y += 40 + rnd.nextDouble() * 40
    ) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y - 6), minor);
    }

    final major = Paint()
      ..color = road
      ..strokeWidth = 11
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(-10, size.height * (0.2 + rnd.nextDouble() * 0.5))
      ..cubicTo(
        size.width * 0.35,
        size.height * rnd.nextDouble(),
        size.width * 0.6,
        size.height * rnd.nextDouble(),
        size.width + 10,
        size.height * (0.3 + rnd.nextDouble() * 0.5),
      );
    canvas.drawPath(path, major);

    final center = size.center(Offset.zero);
    final radius = math.min(size.width, size.height) * 0.32;
    canvas.drawCircle(
      center,
      radius,
      Paint()..color = accent.withValues(alpha: 0.08),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = accent.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(_AreaMapPainter old) =>
      old.seed != seed ||
      old.base != base ||
      old.road != road ||
      old.park != park ||
      old.accent != accent;
}

/// A read-more description for long text, expanding smoothly.
class ExpandableText extends StatefulWidget {
  const ExpandableText(this.text, {super.key, this.trimLines = 6});
  final String text;
  final int trimLines;

  @override
  State<ExpandableText> createState() => _ExpandableTextState();
}

class _ExpandableTextState extends State<ExpandableText> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final style = context.text.bodyLarge?.copyWith(
      color: context.tokens.textSecondary,
      height: 1.7,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: widget.text, style: style),
          maxLines: widget.trimLines,
          textDirection: Directionality.of(context),
        )..layout(maxWidth: constraints.maxWidth);
        final overflows = painter.didExceedMaxLines;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedSize(
              duration: const Duration(milliseconds: 380),
              curve: Curves.easeInOutCubic,
              alignment: Alignment.topCenter,
              child: Text(
                widget.text,
                style: style,
                maxLines: _expanded ? null : widget.trimLines,
                overflow: _expanded ? null : TextOverflow.fade,
              ),
            ),
            if (overflows)
              TextButton.icon(
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                onPressed: () => setState(() => _expanded = !_expanded),
                iconAlignment: IconAlignment.end,
                icon: AnimatedRotation(
                  turns: _expanded ? 0.5 : 0,
                  duration: AppDurations.medium,
                  child: const Icon(Icons.expand_more_rounded, size: 18),
                ),
                label: Text(_expanded ? 'Show less' : 'Read more'),
              ),
          ],
        );
      },
    );
  }
}
