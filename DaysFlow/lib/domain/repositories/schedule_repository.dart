import 'package:daysflow/domain/entities/schedule.dart';
import 'package:daysflow/domain/entities/task_occurrence.dart';

enum EditScope {
  thisAndFuture,
  allFutureFromToday,
}

enum DeleteScope {
  keepHistory,
  deleteHistory,
}

abstract interface class ScheduleRepository {
  Future<List<Schedule>> getAllSchedules({bool includeDeleted = false});

  Future<Schedule?> getScheduleById(String id);

  Future<List<TaskOccurrence>> getOccurrencesForSchedule(String scheduleId);

  Future<void> createSchedule(
    Schedule schedule,
    List<TaskOccurrence> occurrences,
  );

  Future<void> updateSchedule(
    Schedule schedule, {
    required EditScope scope,
    List<TaskOccurrence> replacementFutureOccurrences = const [],
  });

  Future<void> pauseSchedule(String scheduleId, DateTime pausedAt);

  Future<void> resumeSchedule(
    String scheduleId,
    List<TaskOccurrence> resumedOccurrences,
  );

  Future<void> endSchedule(String scheduleId, String endedDateIso);

  Future<void> deleteSchedule(
    String scheduleId, {
    required DeleteScope scope,
    required DateTime deletedAt,
  });
}
