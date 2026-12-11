import 'package:daysflow/core/time/clock.dart';
import 'package:daysflow/core/time/date_time_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Clock and DateTimeUtils', () {
    test('FixedClock returns deterministic time', () {
      final fixed = DateTime(2026, 3, 15, 9, 30);
      final clock = FixedClock(fixed);
      expect(clock.now(), fixed);
    });

    test('toIsoDate and parseIsoDate roundtrip', () {
      final date = DateTime(2024, 2, 29);
      final iso = DateTimeUtils.toIsoDate(date);
      expect(iso, '2024-02-29');
      expect(DateTimeUtils.parseIsoDate(iso), date);
    });

    test('addDays handles month and leap-year boundaries', () {
      final feb28 = DateTime(2024, 2, 28);
      expect(DateTimeUtils.toIsoDate(DateTimeUtils.addDays(feb28, 1)),
          '2024-02-29');
      expect(DateTimeUtils.toIsoDate(DateTimeUtils.addDays(feb28, 2)),
          '2024-03-01');
    });

    test('formatMinutes formats 12-hour clock', () {
      expect(DateTimeUtils.formatMinutes(0), '12:00 AM');
      expect(DateTimeUtils.formatMinutes(480), '8:00 AM');
      expect(DateTimeUtils.formatMinutes(720), '12:00 PM');
      expect(DateTimeUtils.formatMinutes(1305), '9:45 PM');
    });
  });
}
