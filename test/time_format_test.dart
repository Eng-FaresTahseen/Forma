import 'package:flutter_test/flutter_test.dart';
import 'package:forma/core/utils/time_format.dart';

void main() {
  final now = DateTime(2026, 12, 12, 15, 0);
  group('formatWhen', () {
    test('recent', () {
      expect(
        formatWhen(DateTime(2026, 12, 12, 14, 59, 40), now: now),
        'Just now',
      );
      expect(
        formatWhen(DateTime(2026, 12, 12, 14, 45), now: now),
        '15 min ago',
      );
      expect(formatWhen(DateTime(2026, 12, 12, 11, 0), now: now), '4 h ago');
    });
    test('yesterday and older', () {
      expect(formatWhen(DateTime(2026, 12, 11, 8, 0), now: now), 'Yesterday');
      expect(formatWhen(DateTime(2026, 12, 4, 8, 0), now: now), 'Dec 4');
      expect(formatWhen(DateTime(2025, 12, 4, 8, 0), now: now), 'Dec 4, 2025');
    });
    test('a time slightly in the future never shows a negative age', () {
      expect(formatWhen(DateTime(2026, 12, 12, 15, 5), now: now), 'Just now');
    });
  });
  test('formatDate always shows the year, also for the future', () {
    expect(formatDate(DateTime(2027, 1, 9)), 'Jan 9, 2027');
  });
  test('formatClock pads', () {
    expect(formatClock(DateTime(2026, 1, 1, 2, 5)), '02:05');
  });
  test('formatCount groups thousands', () {
    expect(formatCount(60000), '60,000');
    expect(formatCount(999), '999');
    expect(formatCount(1234567), '1,234,567');
    expect(formatCount(0), '0');
  });
}
