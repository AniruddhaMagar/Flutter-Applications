import 'package:daysflow/core/time/clock.dart';
import 'package:daysflow/core/time/date_time_utils.dart';
import 'package:daysflow/domain/entities/recurrence_rule.dart';
import 'package:daysflow/domain/entities/schedule.dart';
import 'package:daysflow/domain/entities/task_occurrence.dart';
import 'package:daysflow/domain/repositories/schedule_repository.dart';
import 'package:daysflow/domain/usecases/detect_schedule_conflicts_usecase.dart';
import 'package:daysflow/domain/usecases/generate_occurrences_usecase.dart';
import 'package:daysflow/domain/usecases/manage_schedule_lifecycle_usecase.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late FixedClock clock;
  late GenerateOccurrencesUseCase generator;
  late DetectScheduleConflictsUseCase conflictDetector;
  late ManageScheduleLifecycleUseCase lifecycle;

  setUp(() {
    clock = FixedClock(DateTime(2024, 2, 28, 9, 0));
    generator = GenerateOccurrencesUseCase(clock);
    conflictDetector = const DetectScheduleConflictsUseCase();
    lifecycle = ManageScheduleLifecycleUseCase(clock, generator);
  });

  group('Schedule validation (FR-CR-1, PRD 10.6)', () {
    test('rejects empty title, invalid times, and past start date on create',
        () {
      final result = generator.validate(
        ScheduleDraft(
          title: '   ',
          categoryId: 'personal',
          startDate: DateTime(2024, 2, 27),
          startTimeMinutes: 600,
          endTimeMinutes: 540,
          durationDays: 7,
          recurrenceRule: const RecurrenceRule(type: RecurrenceType.everyDay),
          reminderEnabled: true,
          reminderMinutes: 10,
        ),
      );

      expect(result.isValid, isFalse);
      expect(result.titleError, isNotNull);
      expect(result.timeError, isNotNull);
      expect(result.startDateError, isNotNull);
    });

    test('returns "No tasks would be created." when weekday never occurs', () {
      // 2024-02-28 is Wednesday. A 2-day duration (Wed, Thu) with Sunday-only
      // recurrence creates 0 tasks.
      final result = generator.validate(
        ScheduleDraft(
          title: 'Sunday Review',
          categoryId: 'personal',
          startDate: DateTime(2024, 2, 28),
          startTimeMinutes: 600,
          endTimeMinutes: 660,
          durationDays: 2,
          recurrenceRule: const RecurrenceRule(
            type: RecurrenceType.weekdays,
            selectedWeekdays: {DateTime.sunday},
          ),
          reminderEnabled: true,
          reminderMinutes: 10,
        ),
      );

      expect(result.isValid, isFalse);
      expect(result.recurrenceError, 'No tasks would be created.');
    });
  });

  group('Occurrence generation & date arithmetic (FR-CR-2, FR-CR-3)', () {
    test('crosses leap day and month boundary accurately', () {
      final preview = generator.computePreview(
        startDate: DateTime(2024, 2, 28),
        durationDays: 5,
        rule: const RecurrenceRule(type: RecurrenceType.everyDay),
      );

      expect(DateTimeUtils.toIsoDate(preview.endDate), '2024-03-03');
      expect(
        preview.occurrenceDates.map(DateTimeUtils.toIsoDate).toList(),
        [
          '2024-02-28',
          '2024-02-29',
          '2024-03-01',
          '2024-03-02',
          '2024-03-03',
        ],
      );
    });

    test('custom interval generates every Nth day from start', () {
      final preview = generator.computePreview(
        startDate: DateTime(2024, 2, 28),
        durationDays: 7,
        rule: const RecurrenceRule(
          type: RecurrenceType.customInterval,
          intervalDays: 3,
        ),
      );

      expect(
        preview.occurrenceDates.map(DateTimeUtils.toIsoDate).toList(),
        ['2024-02-28', '2024-03-02', '2024-03-05'],
      );
    });
  });

  group('Conflict & duplicate detection (FR-CR-5, FR-CR-6)', () {
    final existing = Schedule(
      id: 'sch_1',
      title: 'Deep Work',
      categoryId: 'work',
      startDate: '2024-02-28',
      endDate: '2024-03-10',
      startTimeMinutes: 540,
      endTimeMinutes: 660,
      recurrenceRule: const RecurrenceRule(type: RecurrenceType.everyDay),
      durationDays: 12,
      reminderEnabled: true,
      reminderMinutes: 10,
      status: ScheduleStatus.active,
      createdAt: DateTime(2024, 2, 28),
      updatedAt: DateTime(2024, 2, 28),
    );

    test('detects overlapping schedule with different title', () {
      final result = conflictDetector.detect(
        title: 'Study',
        startTimeMinutes: 600,
        endTimeMinutes: 720,
        startDate: DateTime(2024, 2, 28),
        endDate: DateTime(2024, 3, 5),
        recurrenceRule: const RecurrenceRule(type: RecurrenceType.everyDay),
        existingSchedules: [existing],
      );

      expect(result.hasOverlap, isTrue);
      expect(result.hasExactDuplicate, isFalse);
    });

    test('detects exact duplicate title, time and recurrence', () {
      final result = conflictDetector.detect(
        title: 'deep work ',
        startTimeMinutes: 540,
        endTimeMinutes: 660,
        startDate: DateTime(2024, 2, 28),
        endDate: DateTime(2024, 3, 5),
        recurrenceRule: const RecurrenceRule(type: RecurrenceType.everyDay),
        existingSchedules: [existing],
      );

      expect(result.hasExactDuplicate, isTrue);
    });
  });

  group('Schedule lifecycle (FR-CR-7, FR-SD-4..7, PRD 10.4)', () {
    test('edit preserves past & non-pending occurrences and updates future',
        () {
      final now = clock.now();
      final updatedSchedule = Schedule(
        id: 'sch_1',
        title: 'Deep Work Updated',
        categoryId: 'work',
        startDate: '2024-02-26',
        endDate: '2024-03-01',
        startTimeMinutes: 600,
        endTimeMinutes: 660,
        recurrenceRule: const RecurrenceRule(type: RecurrenceType.everyDay),
        durationDays: 5,
        reminderEnabled: true,
        reminderMinutes: 10,
        status: ScheduleStatus.active,
        createdAt: DateTime(2024, 2, 26),
        updatedAt: now,
      );

      final existingOccurrences = [
        TaskOccurrence(
          id: 'occ_1',
          scheduleId: 'sch_1',
          occurrenceDate: '2024-02-27',
          scheduledStartMinutes: 540,
          scheduledEndMinutes: 600,
          status: OccurrenceStatus.completed,
          scheduleTitleSnapshot: 'Deep Work',
          categorySnapshotId: 'work',
          createdAt: now,
          updatedAt: now,
        ),
        TaskOccurrence(
          id: 'occ_2',
          scheduleId: 'sch_1',
          occurrenceDate: '2024-02-28',
          scheduledStartMinutes: 540,
          scheduledEndMinutes: 600,
          status: OccurrenceStatus.completed,
          scheduleTitleSnapshot: 'Deep Work',
          categorySnapshotId: 'work',
          createdAt: now,
          updatedAt: now,
        ),
        TaskOccurrence(
          id: 'occ_3',
          scheduleId: 'sch_1',
          occurrenceDate: '2024-02-29',
          scheduledStartMinutes: 540,
          scheduledEndMinutes: 600,
          status: OccurrenceStatus.pending,
          scheduleTitleSnapshot: 'Deep Work',
          categorySnapshotId: 'work',
          createdAt: now,
          updatedAt: now,
        ),
      ];

      final replacements = lifecycle.buildReplacementOccurrencesForEdit(
        updatedSchedule: updatedSchedule,
        scope: EditScope.allFutureFromToday,
        existingOccurrences: existingOccurrences,
      );

      expect(
        replacements.map((o) => o.occurrenceDate).toList(),
        ['2024-02-29', '2024-03-01'],
      );
      expect(replacements.first.scheduleTitleSnapshot, 'Deep Work Updated');
    });

    test('resume generates from resume date to original end date without backfill',
        () {
      // Clock is 2024-02-28; schedule started 2024-02-20 and ends 2024-03-01.
      final paused = Schedule(
        id: 'sch_paused',
        title: 'Reading',
        categoryId: 'personal',
        startDate: '2024-02-20',
        endDate: '2024-03-01',
        startTimeMinutes: 1200,
        endTimeMinutes: 1230,
        recurrenceRule: const RecurrenceRule(type: RecurrenceType.everyDay),
        durationDays: 11,
        reminderEnabled: true,
        reminderMinutes: 10,
        status: ScheduleStatus.paused,
        pausedAt: DateTime(2024, 2, 23),
        createdAt: DateTime(2024, 2, 20),
        updatedAt: DateTime(2024, 2, 23),
      );

      final resumedOccurrences = lifecycle.buildOccurrencesForResume(
        schedule: paused,
        existingOccurrences: const [],
      );

      expect(
        resumedOccurrences.map((o) => o.occurrenceDate).toList(),
        ['2024-02-28', '2024-02-29', '2024-03-01'],
      );
    });

    test('shouldAutoEnd returns true when endDate is before today', () {
      final expired = Schedule(
        id: 'sch_old',
        title: 'Old Routine',
        categoryId: 'personal',
        startDate: '2024-02-01',
        endDate: '2024-02-27',
        startTimeMinutes: 480,
        endTimeMinutes: 510,
        recurrenceRule: const RecurrenceRule(type: RecurrenceType.everyDay),
        durationDays: 27,
        reminderEnabled: false,
        reminderMinutes: 10,
        status: ScheduleStatus.active,
        createdAt: DateTime(2024, 2, 1),
        updatedAt: DateTime(2024, 2, 1),
      );

      expect(lifecycle.shouldAutoEnd(expired), isTrue);
    });
  });
}
