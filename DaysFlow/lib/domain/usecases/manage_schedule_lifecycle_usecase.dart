import 'package:daysflow/core/time/clock.dart';
import 'package:daysflow/core/time/date_time_utils.dart';
import 'package:daysflow/domain/entities/schedule.dart';
import 'package:daysflow/domain/entities/task_occurrence.dart';
import 'package:daysflow/domain/repositories/schedule_repository.dart';
import 'package:daysflow/domain/usecases/generate_occurrences_usecase.dart';

/// Pure Dart use case for schedule lifecycle transitions (PRD 8.5, 10.4, 10.6):
/// - Edit scope (`thisAndFuture` / `allFutureFromToday`) without rewriting past records
/// - Pause (removes future pending occurrences, keeps history)
/// - Resume (generates from resume date to original end date; no backfill)
/// - End (stops today, removes future pending occurrences)
/// - Auto-end schedules whose endDate has passed
class ManageScheduleLifecycleUseCase {
  const ManageScheduleLifecycleUseCase(
    this._clock,
    this._generator,
  );

  final Clock _clock;
  final GenerateOccurrencesUseCase _generator;

  /// Returns future replacement occurrences when editing [updatedSchedule].
  /// Past occurrences (< effective boundary) and non-pending occurrences on/after
  /// boundary are preserved.
  List<TaskOccurrence> buildReplacementOccurrencesForEdit({
    required Schedule updatedSchedule,
    required EditScope scope,
    required List<TaskOccurrence> existingOccurrences,
  }) {
    final today = DateTimeUtils.dateOnly(_clock.now());
    final scheduleStart = DateTimeUtils.parseIsoDate(updatedSchedule.startDate);

    final boundaryDate = switch (scope) {
      EditScope.allFutureFromToday => today,
      EditScope.thisAndFuture =>
        scheduleStart.isAfter(today) ? scheduleStart : today,
    };
    final boundaryIso = DateTimeUtils.toIsoDate(boundaryDate);

    // Keep any date that already has a non-pending occurrence (completed/skipped/missed)
    // so history is never overwritten (FR-CR-7).
    final preservedIsoDates = existingOccurrences
        .where(
          (o) =>
              o.occurrenceDate.compareTo(boundaryIso) < 0 ||
              o.status != OccurrenceStatus.pending,
        )
        .map((o) => o.occurrenceDate)
        .toSet();

    return _generator.generateOccurrences(
      schedule: updatedSchedule,
      fromDate: boundaryDate,
      existingIsoDates: preservedIsoDates,
    );
  }

  /// Generates occurrences from today (resume date) up to original [schedule.endDate],
  /// without back-filling dates missed while paused (FR-SD-5).
  List<TaskOccurrence> buildOccurrencesForResume({
    required Schedule schedule,
    required List<TaskOccurrence> existingOccurrences,
  }) {
    final today = DateTimeUtils.dateOnly(_clock.now());
    final existingDates =
        existingOccurrences.map((o) => o.occurrenceDate).toSet();

    return _generator.generateOccurrences(
      schedule: schedule.copyWith(status: ScheduleStatus.active),
      fromDate: today,
      existingIsoDates: existingDates,
    );
  }

  /// Returns true if an active/paused schedule has passed its [endDate] and
  /// should auto-transition to [ScheduleStatus.ended] (PRD 10.4).
  bool shouldAutoEnd(Schedule schedule) {
    if (schedule.isDeleted || schedule.status == ScheduleStatus.ended) {
      return false;
    }
    final todayIso = DateTimeUtils.toIsoDate(_clock.now());
    return schedule.endDate.compareTo(todayIso) < 0;
  }
}
