import 'package:daysflow/core/errors/app_failure.dart';
import 'package:daysflow/core/time/clock.dart';
import 'package:daysflow/core/time/date_time_utils.dart';
import 'package:daysflow/domain/entities/task_occurrence.dart';
import 'package:daysflow/domain/entities/user_settings.dart';
import 'package:daysflow/domain/repositories/reports_repository.dart';
import 'package:daysflow/domain/usecases/calculate_monitoring_metrics_usecase.dart';
import 'package:daysflow/domain/usecases/evaluate_missed_tasks_usecase.dart';
import 'package:daysflow/domain/usecases/occurrence_status_usecase.dart';
import 'package:flutter_test/flutter_test.dart';

TaskOccurrence _occ({
  required String id,
  required String date,
  int startMin = 540, // 09:00
  int endMin = 600, // 10:00
  OccurrenceStatus status = OccurrenceStatus.pending,
}) {
  final now = DateTime(2026, 4, 1);
  return TaskOccurrence(
    id: id,
    scheduleId: 'sch_1',
    occurrenceDate: date,
    scheduledStartMinutes: startMin,
    scheduledEndMinutes: endMin,
    status: status,
    scheduleTitleSnapshot: 'Study Block',
    categorySnapshotId: 'study',
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  group('EvaluateMissedTasksUseCase (FR-ST-3, FR-ST-8, PRD 10.5)', () {
    test('respects grace period before marking Pending as Missed', () {
      final clock = FixedClock(DateTime(2026, 4, 10, 10, 5));
      final useCase = EvaluateMissedTasksUseCase(clock);
      final occ = _occ(id: 'o1', date: '2026-04-10', endMin: 600); // 10:00

      // 10:05 with 10 min grace -> still Pending
      final beforeGrace = useCase.evaluate(
        occurrences: [occ],
        gracePeriodMinutes: 10,
        lastEvaluatedAt: null,
      );
      expect(beforeGrace.newlyMissedIds, isEmpty);
      expect(beforeGrace.clockMovedBackwards, isFalse);

      // 10:10 with 10 min grace -> Missed
      clock.setNow(DateTime(2026, 4, 10, 10, 10));
      final afterGrace = useCase.evaluate(
        occurrences: [occ],
        gracePeriodMinutes: 10,
        lastEvaluatedAt: null,
      );
      expect(afterGrace.newlyMissedIds, ['o1']);
    });

    test('batch-evaluates multi-day missed tasks when app reopened later', () {
      final clock = FixedClock(DateTime(2026, 4, 15, 8, 0));
      final useCase = EvaluateMissedTasksUseCase(clock);
      final occs = [
        _occ(id: 'o1', date: '2026-04-12'),
        _occ(id: 'o2', date: '2026-04-13'),
        _occ(id: 'o3', date: '2026-04-15', startMin: 600, endMin: 660),
      ];

      final result = useCase.evaluate(
        occurrences: occs,
        gracePeriodMinutes: 0,
        lastEvaluatedAt: DateTime(2026, 4, 11, 22, 0),
      );

      expect(result.newlyMissedIds, ['o1', 'o2']);
    });

    test('clockMovedBackwards guard prevents mutating historical records', () {
      final clock = FixedClock(DateTime(2026, 4, 9, 12, 0));
      final useCase = EvaluateMissedTasksUseCase(clock);
      final occ = _occ(id: 'o1', date: '2026-04-08');

      final result = useCase.evaluate(
        occurrences: [occ],
        gracePeriodMinutes: 0,
        lastEvaluatedAt: DateTime(2026, 4, 10, 12, 0),
      );

      expect(result.clockMovedBackwards, isTrue);
      expect(result.newlyMissedIds, isEmpty);
    });
  });

  group('OccurrenceStatusUseCase (FR-ST-4, FR-ST-5, FR-ST-6)', () {
    test('prohibits completing or skipping future occurrences', () {
      final clock = FixedClock(DateTime(2026, 4, 10, 12, 0));
      final useCase = OccurrenceStatusUseCase(clock);
      final futureOcc = _occ(id: 'f1', date: '2026-04-11');

      expect(
        () => useCase.validateCompletion(futureOcc),
        throwsA(isA<ValidationFailure>()),
      );
      expect(
        () => useCase.validateSkip(futureOcc),
        throwsA(isA<ValidationFailure>()),
      );
    });

    test('permits late completion within 48h and flags isLate', () {
      // Ended 2026-04-09 10:00; now is 2026-04-10 18:00 (32h later)
      final clock = FixedClock(DateTime(2026, 4, 10, 18, 0));
      final useCase = OccurrenceStatusUseCase(clock);
      final missedOcc = _occ(
        id: 'm1',
        date: '2026-04-09',
        status: OccurrenceStatus.missed,
      );

      final result = useCase.validateCompletion(missedOcc);
      expect(result.isLate, isTrue);
      expect(result.completedAt, clock.now());
    });

    test('locks records older than 48h unless allowLockedPastEdit is true', () {
      // Ended 2026-04-07 10:00; now is 2026-04-10 12:00 (74h later)
      final clock = FixedClock(DateTime(2026, 4, 10, 12, 0));
      final useCase = OccurrenceStatusUseCase(clock);
      final oldMissed = _occ(
        id: 'old1',
        date: '2026-04-07',
        status: OccurrenceStatus.missed,
      );

      final eligibility = useCase.checkEligibility(oldMissed);
      expect(eligibility.isLockedOlderThan48h, isTrue);
      expect(eligibility.canEditPastRecord, isTrue);

      expect(
        () => useCase.validateCompletion(oldMissed),
        throwsA(isA<ValidationFailure>()),
      );

      final unlocked = useCase.validateCompletion(
        oldMissed,
        allowLockedPastEdit: true,
      );
      expect(unlocked.isLate, isTrue);
    });
  });

  group('CalculateMonitoringMetricsUseCase (FR-MO-2..5, PRD 10.3)', () {
    test('excludes skipped from denominator and returns null when empty', () {
      final clock = FixedClock(DateTime(2026, 4, 10, 12, 0));
      final calc = CalculateMonitoringMetricsUseCase(clock);

      final skippedOnly = calc.summarizeDay('2026-04-10', [
        _occ(id: 's1', date: '2026-04-10', status: OccurrenceStatus.skipped),
      ]);
      expect(skippedOnly.completionPercent, isNull);

      final mixed = calc.summarizeDay('2026-04-10', [
        _occ(id: 'c1', date: '2026-04-10', status: OccurrenceStatus.completed),
        _occ(id: 'c2', date: '2026-04-10', status: OccurrenceStatus.completed),
        _occ(id: 'm1', date: '2026-04-10', status: OccurrenceStatus.missed),
        _occ(id: 's2', date: '2026-04-10', status: OccurrenceStatus.skipped),
      ]);
      expect(mixed.completionPercent, closeTo(66.666, 0.01));
    });

    test('weekStartFor respects Monday vs Sunday preference', () {
      final clock = FixedClock(DateTime(2026, 4, 10)); // Friday
      final calc = CalculateMonitoringMetricsUseCase(clock);

      expect(
        DateTimeUtils.toIsoDate(
          calc.weekStartFor(DateTime(2026, 4, 10), WeekStartDay.monday),
        ),
        '2026-04-06',
      );
      expect(
        DateTimeUtils.toIsoDate(
          calc.weekStartFor(DateTime(2026, 4, 10), WeekStartDay.sunday),
        ),
        '2026-04-05',
      );
    });

    test('pooledCompletionPercent pools numerator and denominator across days',
        () {
      final clock = FixedClock(DateTime(2026, 4, 10));
      final calc = CalculateMonitoringMetricsUseCase(clock);

      // Day 1: 1/1 (100%), Day 2: 1/3 (33.3%). Pooled = 2/4 = 50% (not 66.7%).
      final pooled = calc.pooledCompletionPercent([
        const DailyProgressSummary(
          isoDate: '2026-04-09',
          completedCount: 1,
          pendingCount: 0,
          skippedCount: 0,
          missedCount: 0,
          completionPercent: 100,
        ),
        const DailyProgressSummary(
          isoDate: '2026-04-10',
          completedCount: 1,
          pendingCount: 0,
          skippedCount: 0,
          missedCount: 2,
          completionPercent: 33.33,
        ),
      ]);
      expect(pooled, closeTo(50.0, 0.001));
    });
  });
}
