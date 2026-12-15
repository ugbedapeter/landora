import 'package:material_ui/material_ui.dart';

import '../../shared/extensions/context_extensions.dart';
import '../theme/app_radius.dart';

/// A small calendar leaf: month on top, the day large. Lets a list of
/// appointments be scanned by date at a glance.
class DateLeaf extends StatelessWidget {
  const DateLeaf({super.key, required this.date, this.muted = false});

  final DateTime date;

  /// Greyed out for past or closed items.
  final bool muted;

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  @override
  Widget build(BuildContext context) {
    final d = date.toLocal();
    final accent = muted
        ? context.tokens.textSecondary
        : context.colors.primary;
    return Container(
      width: 48,
      padding: const EdgeInsets.symmetric(vertical: 5),
      decoration: BoxDecoration(
        color: context.tokens.subtleSurface,
        borderRadius: AppRadius.brSm,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _months[d.month - 1],
            style: context.text.labelSmall?.copyWith(
              color: accent,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            '${d.day}',
            style: context.text.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              height: 1.1,
              color: muted ? context.tokens.textSecondary : null,
            ),
          ),
        ],
      ),
    );
  }
}
