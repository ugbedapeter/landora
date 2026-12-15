import 'package:flutter_test/flutter_test.dart';
import 'package:landora/core/utils/formatters.dart';

void main() {
  test('naira formats with thousands separators', () {
    expect(Formatters.naira(0), '₦0');
    expect(Formatters.naira(950), '₦950');
    expect(Formatters.naira(150000), '₦150,000');
    expect(Formatters.naira(450000000), '₦450,000,000');
    expect(Formatters.naira(1200000000.4), '₦1,200,000,000');
  });

  test('nairaCompact abbreviates', () {
    expect(Formatters.nairaCompact(850000), '₦850K');
    expect(Formatters.nairaCompact(2500000), '₦2.5M');
    expect(Formatters.nairaCompact(45000000), '₦45M');
    expect(Formatters.nairaCompact(1.2e9), '₦1.2B');
    expect(Formatters.nairaCompact(500), '₦500');
  });

  test('relativeDate', () {
    final now = DateTime(2026, 12, 7);
    expect(Formatters.relativeDate(now, now: now), 'Today');
    expect(
      Formatters.relativeDate(DateTime(2026, 12, 6), now: now),
      'Yesterday',
    );
    expect(
      Formatters.relativeDate(DateTime(2026, 12, 2), now: now),
      '5 days ago',
    );
    expect(
      Formatters.relativeDate(DateTime(2026, 11, 23), now: now),
      '2 weeks ago',
    );
    expect(
      Formatters.relativeDate(DateTime(2026, 9, 1), now: now),
      '3 months ago',
    );
  });
}
