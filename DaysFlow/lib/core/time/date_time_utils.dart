import 'package:daysflow/core/time/clock.dart';

/// Pure Dart local calendar date & minute-of-day utilities (PRD Section 10.5).
class DateTimeUtils {
  const DateTimeUtils._();

  /// Formats a [DateTime] as an ISO 8601 local calendar date (`yyyy-MM-dd`).
  static String toIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Parses an ISO 8601 local calendar date (`yyyy-MM-dd`) into a local [DateTime] at midnight.
  static DateTime parseIsoDate(String isoDate) {
    final parts = isoDate.split('-');
    if (parts.length != 3) {
      throw FormatException('Invalid ISO date: $isoDate');
    }
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  /// Strips the time portion of [date] to local midnight.
  static DateTime dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  /// Minutes from local midnight for [date].
  static int minutesFromMidnight(DateTime date) => date.hour * 60 + date.minute;

  /// Formats minutes from midnight (0..1439) as `h:mm a` (e.g. `7:30 AM`).
  static String formatMinutes(int minutes) {
    final clamped = minutes.clamp(0, 1439);
    final hour24 = clamped ~/ 60;
    final minute = clamped % 60;
    final period = hour24 >= 12 ? 'PM' : 'AM';
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    return '$hour12:${minute.toString().padLeft(2, '0')} $period';
  }

  /// Formats a time range from [startMinutes] to [endMinutes].
  static String formatTimeRange(int startMinutes, int endMinutes) =>
      '${formatMinutes(startMinutes)} – ${formatMinutes(endMinutes)}';

  /// Returns a friendly time-of-day greeting for [clock].
  static String greetingForHour(int hour) {
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  static String greetingNow(Clock clock) => greetingForHour(clock.now().hour);

  /// Adds [days] calendar days safely across month/year/DST boundaries.
  static DateTime addDays(DateTime date, int days) =>
      DateTime(date.year, date.month, date.day + days);

  /// Inclusive calendar day difference between [from] and [to].
  static int daysBetween(DateTime from, DateTime to) {
    final a = DateTime.utc(from.year, from.month, from.day);
    final b = DateTime.utc(to.year, to.month, to.day);
    return b.difference(a).inDays;
  }
}
