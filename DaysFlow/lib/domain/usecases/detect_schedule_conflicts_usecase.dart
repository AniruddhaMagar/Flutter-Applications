import 'package:daysflow/core/time/date_time_utils.dart';
import 'package:daysflow/domain/entities/recurrence_rule.dart';
import 'package:daysflow/domain/entities/schedule.dart';

class ScheduleConflictResult {
  const ScheduleConflictResult({
    this.overlappingSchedules = const [],
    this.exactDuplicates = const [],
  });

  final List<Schedule> overlappingSchedules;
  final List<Schedule> exactDuplicates;

  bool get hasOverlap => overlappingSchedules.isNotEmpty;
  bool get hasExactDuplicate => exactDuplicates.isNotEmpty;
}

/// Detects time-window overlaps (FR-CR-5) and exact duplicates (FR-CR-6).
/// Warnings never block saving.
class DetectScheduleConflictsUseCase {
  const DetectScheduleConflictsUseCase();

  ScheduleConflictResult detect({
    required String title,
    required int startTimeMinutes,
    required int endTimeMinutes,
    required DateTime startDate,
    required DateTime endDate,
    required RecurrenceRule recurrenceRule,
    required List<Schedule> existingSchedules,
    String? excludingScheduleId,
  }) {
    final normalizedTitle = title.trim().toLowerCase();
    final startIso = DateTimeUtils.toIsoDate(startDate);
    final endIso = DateTimeUtils.toIsoDate(endDate);

    final overlaps = <Schedule>[];
    final duplicates = <Schedule>[];

    for (final s in existingSchedules) {
      if (s.isDeleted || s.status == ScheduleStatus.ended) continue;
      if (excludingScheduleId != null && s.id == excludingScheduleId) continue;

      final datesOverlap =
          startIso.compareTo(s.endDate) <= 0 && endIso.compareTo(s.startDate) >= 0;
      if (!datesOverlap) continue;

      final timeOverlaps = startTimeMinutes < s.endTimeMinutes &&
          endTimeMinutes > s.startTimeMinutes;

      final sameTitle = s.title.trim().toLowerCase() == normalizedTitle;
      final sameTime = s.startTimeMinutes == startTimeMinutes &&
          s.endTimeMinutes == endTimeMinutes;
      final sameRecurrence = _sameRule(s.recurrenceRule, recurrenceRule);

      if (sameTitle && sameTime && sameRecurrence) {
        duplicates.add(s);
      } else if (timeOverlaps) {
        overlaps.add(s);
      }
    }

    return ScheduleConflictResult(
      overlappingSchedules: overlaps,
      exactDuplicates: duplicates,
    );
  }

  bool _sameRule(RecurrenceRule a, RecurrenceRule b) {
    if (a.type != b.type) return false;
    return switch (a.type) {
      RecurrenceType.everyDay || RecurrenceType.weekends => true,
      RecurrenceType.weekdays =>
        a.selectedWeekdays.length == b.selectedWeekdays.length &&
            a.selectedWeekdays.containsAll(b.selectedWeekdays),
      RecurrenceType.customInterval => a.intervalDays == b.intervalDays,
    };
  }
}
