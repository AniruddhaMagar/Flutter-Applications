import 'package:daysflow/data/database/app_database.dart';
import 'package:daysflow/domain/entities/schedule.dart';
import 'package:daysflow/domain/entities/task_occurrence.dart';
import 'package:daysflow/domain/repositories/schedule_repository.dart';

class MockScheduleRepository implements ScheduleRepository {
  MockScheduleRepository(this._db);

  final AppDatabase _db;

  @override
  Future<List<Schedule>> getAllSchedules({bool includeDeleted = false}) async {
    _autoEndExpired();
    return _db.schedules.values
        .where((s) => includeDeleted || !s.isDeleted)
        .toList()
      ..sort((a, b) => a.startTimeMinutes.compareTo(b.startTimeMinutes));
  }

  @override
  Future<Schedule?> getScheduleById(String id) async {
    _autoEndExpired();
    final s = _db.schedules[id];
    if (s == null || s.isDeleted) return null;
    return s;
  }

  void _autoEndExpired() {
    final now = _db.clock.now();
    final todayIso =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    for (final entry in _db.schedules.entries.toList()) {
      final s = entry.value;
      if (!s.isDeleted &&
          s.status != ScheduleStatus.ended &&
          s.endDate.compareTo(todayIso) < 0) {
        _db.schedules[entry.key] = s.copyWith(
          status: ScheduleStatus.ended,
          updatedAt: now,
        );
      }
    }
  }

  @override
  Future<List<TaskOccurrence>> getOccurrencesForSchedule(
    String scheduleId,
  ) async {
    return _db.occurrences.values
        .where((o) => o.scheduleId == scheduleId)
        .toList()
      ..sort((a, b) => b.occurrenceDate.compareTo(a.occurrenceDate));
  }

  @override
  Future<void> createSchedule(
    Schedule schedule,
    List<TaskOccurrence> occurrences,
  ) async {
    await _db.transaction(() async {
      _db.schedules[schedule.id] = schedule;
      for (final occ in occurrences) {
        _db.insertOccurrence(occ);
      }
    });
  }

  @override
  Future<void> updateSchedule(
    Schedule schedule, {
    required EditScope scope,
    List<TaskOccurrence> replacementFutureOccurrences = const [],
  }) async {
    await _db.transaction(() async {
      _db.schedules[schedule.id] = schedule;
      final now = _db.clock.now();
      final todayIso =
          '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      final boundaryIso = scope == EditScope.allFutureFromToday
          ? todayIso
          : (schedule.startDate.compareTo(todayIso) > 0
              ? schedule.startDate
              : todayIso);

      final toRemove = _db.occurrences.values
          .where(
            (o) =>
                o.scheduleId == schedule.id &&
                o.status == OccurrenceStatus.pending &&
                o.occurrenceDate.compareTo(boundaryIso) >= 0,
          )
          .map((o) => o.id)
          .toList();
      for (final id in toRemove) {
        _db.removeOccurrence(id);
      }
      for (final occ in replacementFutureOccurrences) {
        _db.insertOccurrence(occ);
      }
    });
  }

  @override
  Future<void> pauseSchedule(String scheduleId, DateTime pausedAt) async {
    final existing = _db.schedules[scheduleId];
    if (existing == null) return;
    await _db.transaction(() async {
      _db.schedules[scheduleId] = existing.copyWith(
        status: ScheduleStatus.paused,
        pausedAt: pausedAt,
        updatedAt: pausedAt,
      );
      final futurePending = _db.occurrences.values
          .where(
            (o) =>
                o.scheduleId == scheduleId &&
                o.status == OccurrenceStatus.pending,
          )
          .map((o) => o.id)
          .toList();
      for (final id in futurePending) {
        _db.removeOccurrence(id);
      }
    });
  }

  @override
  Future<void> resumeSchedule(
    String scheduleId,
    List<TaskOccurrence> resumedOccurrences,
  ) async {
    final existing = _db.schedules[scheduleId];
    if (existing == null) return;
    await _db.transaction(() async {
      _db.schedules[scheduleId] = existing.copyWith(
        status: ScheduleStatus.active,
        updatedAt: _db.clock.now(),
      );
      for (final occ in resumedOccurrences) {
        _db.insertOccurrence(occ);
      }
    });
  }

  @override
  Future<void> endSchedule(String scheduleId, String endedDateIso) async {
    final existing = _db.schedules[scheduleId];
    if (existing == null) return;
    await _db.transaction(() async {
      _db.schedules[scheduleId] = existing.copyWith(
        status: ScheduleStatus.ended,
        endDate: endedDateIso,
        updatedAt: _db.clock.now(),
      );
      final futureIds = _db.occurrences.values
          .where(
            (o) =>
                o.scheduleId == scheduleId &&
                o.occurrenceDate.compareTo(endedDateIso) > 0 &&
                o.status == OccurrenceStatus.pending,
          )
          .map((o) => o.id)
          .toList();
      for (final id in futureIds) {
        _db.removeOccurrence(id);
      }
    });
  }

  @override
  Future<void> deleteSchedule(
    String scheduleId, {
    required DeleteScope scope,
    required DateTime deletedAt,
  }) async {
    final existing = _db.schedules[scheduleId];
    if (existing == null) return;
    await _db.transaction(() async {
      _db.schedules[scheduleId] = existing.copyWith(
        deletedAt: deletedAt,
        updatedAt: deletedAt,
      );
      final idsToRemove = _db.occurrences.values
          .where((o) {
            if (o.scheduleId != scheduleId) return false;
            if (scope == DeleteScope.deleteHistory) return true;
            return o.status == OccurrenceStatus.pending;
          })
          .map((o) => o.id)
          .toList();
      for (final id in idsToRemove) {
        _db.removeOccurrence(id);
      }
    });
  }
}
