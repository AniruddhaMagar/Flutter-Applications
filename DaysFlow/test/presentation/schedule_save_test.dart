import 'package:daysflow/core/time/clock.dart';
import 'package:daysflow/core/time/date_time_utils.dart';
import 'package:daysflow/data/database/app_database.dart';
import 'package:daysflow/data/services/notification_service.dart';
import 'package:daysflow/domain/entities/recurrence_rule.dart';
import 'package:daysflow/domain/entities/schedule.dart';
import 'package:daysflow/domain/entities/task_occurrence.dart';
import 'package:daysflow/presentation/providers/app_providers.dart';
import 'package:daysflow/presentation/viewmodels/schedule_viewmodel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('saving a schedule persists its occurrences and refreshes the list',
      () async {
    final clock = FixedClock(DateTime(2026, 4, 10, 9));
    final database = AppDatabase(clock: clock);
    final container = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(clock),
        appDatabaseProvider.overrideWithValue(database),
        notificationServiceProvider.overrideWithValue(
          NotificationService(enabled: false),
        ),
      ],
    );
    addTearDown(container.dispose);

    await container.read(scheduleProvider.future);
    final date = DateTimeUtils.toIsoDate(clock.now());
    final schedule = Schedule(
      id: 'sch_save_regression',
      title: 'Save regression task',
      categoryId: 'study',
      startDate: date,
      endDate: DateTimeUtils.toIsoDate(DateTime(2026, 4, 16)),
      startTimeMinutes: 9 * 60,
      endTimeMinutes: 10 * 60,
      recurrenceRule: const RecurrenceRule(type: RecurrenceType.everyDay),
      durationDays: 7,
      reminderEnabled: true,
      reminderMinutes: 10,
      status: ScheduleStatus.active,
      createdAt: clock.now(),
      updatedAt: clock.now(),
    );
    final occurrence = TaskOccurrence(
      id: 'occ_save_regression',
      scheduleId: schedule.id,
      occurrenceDate: date,
      scheduledStartMinutes: schedule.startTimeMinutes,
      scheduledEndMinutes: schedule.endTimeMinutes,
      status: OccurrenceStatus.pending,
      scheduleTitleSnapshot: schedule.title,
      categorySnapshotId: schedule.categoryId,
      createdAt: clock.now(),
      updatedAt: clock.now(),
    );

    await container
        .read(scheduleProvider.notifier)
        .createSchedule(schedule, [occurrence]);

    expect(database.schedules[schedule.id], schedule);
    expect(database.occurrences[occurrence.id], occurrence);
    final current = container.read(scheduleProvider).valueOrNull;
    expect(current?.allSchedules.map((item) => item.id), contains(schedule.id));
    expect(
      current?.occurrencesForDate.map((item) => item.id),
      contains(occurrence.id),
    );
  });
}
