abstract final class Formatters {
  /// Full naira amount with thousands separators: ₦45,000,000
  static String naira(num amount) {
    final whole = amount.round().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < whole.length; i++) {
      if (i > 0 && (whole.length - i) % 3 == 0) buffer.write(',');
      buffer.write(whole[i]);
    }
    return '₦$buffer';
  }

  /// Compact naira for tight spaces: ₦45M, ₦2.5M, ₦850K, ₦1.2B
  static String nairaCompact(num amount) {
    String trim(double v) =>
        v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
    if (amount >= 1e9) return '₦${trim(amount / 1e9)}B';
    if (amount >= 1e6) return '₦${trim(amount / 1e6)}M';
    if (amount >= 1e3) return '₦${trim(amount / 1e3)}K';
    return naira(amount);
  }

  /// Thousands-separated whole number: 1,200
  static String number(num value) => naira(value).substring(1);

  /// "1 view", "1,250 views".
  static String views(int count) =>
      count == 1 ? '1 view' : '${number(count)} views';

  /// Area without unit: "620", "1,200", "0.5".
  static String area(num sqm) => sqm == sqm.roundToDouble() || sqm >= 100
      ? number(sqm)
      : sqm.toStringAsFixed(1);

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  /// "Tue, 9 Dec 2026"
  static String date(DateTime d) =>
      '${_weekdays[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]} ${d.year}';

  /// "9 Dec"
  static String shortDate(DateTime d) => '${d.day} ${_months[d.month - 1]}';

  /// "2:30 PM"
  static String time(DateTime d) {
    final hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final minute = d.minute.toString().padLeft(2, '0');
    return '$hour:$minute ${d.hour < 12 ? 'AM' : 'PM'}';
  }

  /// "Tue, 9 Dec 2026 · 2:30 PM"
  static String dateTime(DateTime d) => '${date(d)} · ${time(d)}';

  /// "Today", "Yesterday", "3 days ago", "2 weeks ago", "5 months ago".
  static String relativeDate(DateTime date, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    final days = reference.difference(date).inDays;
    if (days <= 0) return 'Today';
    if (days == 1) return 'Yesterday';
    if (days < 7) return '$days days ago';
    if (days < 30) {
      final weeks = days ~/ 7;
      return weeks == 1 ? '1 week ago' : '$weeks weeks ago';
    }
    final months = days ~/ 30;
    return months <= 1 ? '1 month ago' : '$months months ago';
  }
}
