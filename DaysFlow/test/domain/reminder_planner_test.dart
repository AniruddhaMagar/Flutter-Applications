import 'package:daysflow/core/constants/app_constants.dart';
import 'package:daysflow/core/time/clock.dart';
import 'package:daysflow/core/time/date_time_utils.dart';
import 'package:daysflow/domain/entities/recurrence_rule.dart';
import 'package:daysflow/domain/entities/reminder.dart';
import 'package:daysflow/domain/entities/schedule.dart';
import 'package:daysflow/domain/entities/task_occurrence.dart';
import 'package:daysflow/domain/entities/user_settings.dart';
import 'package:daysflow/domain/usecases/build_reminder_plan_usecase.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('BuildReminderPlanUseCase respects 7-day window and 400-alarm cap', () {
    final clock = FixedClock(DateTime(2026, 4, 10, 7, 0));
    final planner = BuildReminderPlanUseCase(clock);

    final schedules = List.generate(
      40,
      (i) => Schedule(
        id: 'sch_$i',
        title: 'Task $i',
        categoryId: 'work',
        startDate: '2026-04-10',
        endDate: '2026-04-30',
        startTimeMinutes: 9 * 60 + (i % 8) * 30,
        endTimeMinutes: 9 * 60 + (i % 8) * 30 + 25,
        recurrenceRule: const RecurrenceRule(type: RecurrenceType.everyDay),
        durationDays: 21,
        reminderEnabled: true,
        reminderMinutes: 10,
        status: ScheduleStatus.active,
        createdAt: clock.now(),
        updatedAt: clock.now(),
      ),
    );

    final occurrences = <TaskOccurrence>[];
    for (int d = 0; d < 14; d++) {
      final iso = DateTimeUtils.toIsoDate(DateTimeUtils.addDays(clock.now(), d));
      for (final s in schedules) {
        occurrences.add(
          TaskOccurrence(
            id: 'occ_${s.id}_$iso',
            scheduleId: s.id,
            occurrenceDate: iso,
            scheduledStartMinutes: s.startTimeMinutes,
            scheduledEndMinutes: s.endTimeMinutes,
            status: OccurrenceStatus.pending,
            scheduleTitleSnapshot: s.title,
            categorySnapshotId: s.categoryId,
            createdAt: clock.now(),
            updatedAt: clock.now(),
          ),
        );
      }
    }

    final plan = planner.buildPlan(
      schedules: schedules,
      occurrences: occurrences,
      settings: const AppSettings(notificationsEnabled: true),
    );

    expect(plan.length, AppConstants.maxPendingAlarms);
    final windowEnd = clock.now().add(
          const Duration(days: AppConstants.rollingAlarmWindowDays),
        );
    for (final item in plan) {
      expect(item.scheduledAt.isAfter(clock.now()), isTrue);
      expect(item.scheduledAt.isAfter(windowEnd), isFalse);
    }
  });

  test('BuildReminderPlanUseCase skips paused schedules and includes expiry',
      () {
    final clock = FixedClock(DateTime(2026, 4, 10, 7, 0));
    final planner = BuildReminderPlanUseCase(clock);

    final active = Schedule(
      id: 'sch_active',
      title: 'Study',
      categoryId: 'study',
      startDate: '2026-04-10',
      endDate: '2026-04-12',
      startTimeMinutes: 600,
      endTimeMinutes: 660,
      recurrenceRule: const RecurrenceRule(type: RecurrenceType.everyDay),
      durationDays: 3,
      reminderEnabled: true,
      reminderMinutes: 10,
      status: ScheduleStatus.active,
      createdAt: clock.now(),
      updatedAt: clock.now(),
    );

    final paused = active.copyWith(
      id: 'sch_paused',
      status: ScheduleStatus.paused,
    );

    final plan = planner.buildPlan(
      schedules: [active, paused],
      occurrences: [
        TaskOccurrence(
          id: 'occ_1',
          scheduleId: 'sch_active',
          occurrenceDate: '2026-04-10',
          scheduledStartMinutes: 600,
          scheduledEndMinutes: 660,
          status: OccurrenceStatus.pending,
          scheduleTitleSnapshot: 'Study',
          categorySnapshotId: 'study',
          createdAt: clock.now(),
          updatedAt: clock.now(),
        ),
        TaskOccurrence(
          id: 'occ_2',
          scheduleId: 'sch_paused',
          occurrenceDate: '2026-04-10',
          scheduledStartMinutes: 600,
          scheduledEndMinutes: 660,
          status: OccurrenceStatus.pending,
          scheduleTitleSnapshot: 'Study',
          categorySnapshotId: 'study',
          createdAt: clock.now(),
          updatedAt: clock.now(),
        ),
      ],
      settings: const AppSettings(notificationsEnabled: true),
    );

    expect(
      plan.where((p) => p.scheduleId == 'sch_paused'),
      isEmpty,
    );
    expect(
      plan.any((p) => p.type == ReminderType.expiry && p.scheduleId == 'sch_active'),
      isTrue,
    );
    expect(
      plan.any((p) => p.type == ReminderType.dailySummary),
      isTrue,
    );
  });
}
