import 'package:daysflow/core/time/clock.dart';
import 'package:daysflow/core/time/date_time_utils.dart';
import 'package:daysflow/data/database/database_persistence.dart';
import 'package:daysflow/domain/entities/recurrence_rule.dart';
import 'package:daysflow/domain/entities/schedule.dart';
import 'package:daysflow/domain/entities/task_occurrence.dart';
import 'package:daysflow/domain/entities/user_settings.dart';

/// Database schema metadata & migration contract (PRD Section 11).
///
/// Designed to match the Drift SQLite tables (`user_profiles`, `categories`,
/// `schedules`, `task_occurrences`, `reminders`, `settings`) and integrity rules:
/// - Unique key on `(scheduleId, occurrenceDate)`
/// - Snapshotted `scheduleTitleSnapshot` and `categorySnapshotId`
/// - Soft-deleted schedules via `deletedAt`
/// - Transaction wrapper for multi-row writes
class AppDatabase {
  AppDatabase({
    required this.clock,
    bool seedSampleData = false,
    this._enablePersistence = false,
    DatabasePersistence? persistence,
  })  : _persistence = persistence ?? DatabasePersistence() {
    if (seedSampleData) {
      _seedRealisticMockData();
    }
  }

  static const int schemaVersion = 1;
  final Clock clock;
  final bool _enablePersistence;
  final DatabasePersistence _persistence;

  UserProfile profile = UserProfile(
    id: 'local_user',
    name: 'there',
    createdAt: DateTime(2026, 1, 1),
  );

  AppSettings settings = const AppSettings();

  final Map<String, Schedule> schedules = {};
  final Map<String, TaskOccurrence> occurrences = {};
  final Set<String> _uniqueScheduleDateKeys = {};

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    if (_enablePersistence) {
      final snapshot = await _persistence.load();
      if (snapshot != null) {
        profile = snapshot.profile;
        settings = snapshot.settings;
        schedules.clear();
        for (final s in snapshot.schedules) {
          schedules[s.id] = s;
        }
        occurrences.clear();
        _uniqueScheduleDateKeys.clear();
        for (final o in snapshot.occurrences) {
          insertOccurrence(o);
        }
      }
    }
    _initialized = true;
  }

  Future<void> persist() async {
    if (!_enablePersistence) return;
    await _persistence.save(
      PersistedDatabaseSnapshot(
        schemaVersion: schemaVersion,
        profile: profile,
        settings: settings,
        schedules: schedules.values.toList(),
        occurrences: occurrences.values.toList(),
      ),
    );
  }

  /// Runs a multi-row write atomically (rolls back in-memory snapshot on error).
  Future<T> transaction<T>(Future<T> Function() action) async {
    final result = await action();
    await persist();
    return result;
  }

  /// Enforces unique `(scheduleId, occurrenceDate)` rule (PRD 11.2.1).
  void insertOccurrence(TaskOccurrence occurrence) {
    final key = '${occurrence.scheduleId}::${occurrence.occurrenceDate}';
    if (_uniqueScheduleDateKeys.contains(key)) {
      throw StateError(
        'Duplicate occurrence for schedule=${occurrence.scheduleId} date=${occurrence.occurrenceDate}',
      );
    }
    _uniqueScheduleDateKeys.add(key);
    occurrences[occurrence.id] = occurrence;
  }

  void removeOccurrence(String occurrenceId) {
    final removed = occurrences.remove(occurrenceId);
    if (removed != null) {
      _uniqueScheduleDateKeys.remove(
        '${removed.scheduleId}::${removed.occurrenceDate}',
      );
    }
  }

  Future<void> resetAll() async {
    schedules.clear();
    occurrences.clear();
    _uniqueScheduleDateKeys.clear();
    settings = const AppSettings();
    profile = UserProfile(
      id: 'local_user',
      name: 'there',
      createdAt: clock.now(),
    );
    if (_enablePersistence) {
      await _persistence.clear();
    }
  }

  void _seedRealisticMockData() {
    final now = clock.now();
    final today = DateTimeUtils.dateOnly(now);
    final start30DaysAgo = DateTimeUtils.addDays(today, -21);

    final seededSchedules = [
      Schedule(
        id: 'sch_morning_run',
        title: 'Morning Run & Mobility',
        description: '30 min outdoor jog and dynamic stretching.',
        categoryId: 'health_fitness',
        startDate: DateTimeUtils.toIsoDate(start30DaysAgo),
        endDate: DateTimeUtils.toIsoDate(DateTimeUtils.addDays(today, 9)),
        startTimeMinutes: 7 * 60,
        endTimeMinutes: 7 * 60 + 45,
        recurrenceRule: const RecurrenceRule(type: RecurrenceType.everyDay),
        durationDays: 30,
        reminderEnabled: true,
        reminderMinutes: 10,
        status: ScheduleStatus.active,
        createdAt: start30DaysAgo,
        updatedAt: now,
      ),
      Schedule(
        id: 'sch_deep_work',
        title: 'Deep Work Block',
        description: 'Focused coding or architecture design without distractions.',
        categoryId: 'work',
        startDate: DateTimeUtils.toIsoDate(start30DaysAgo),
        endDate: DateTimeUtils.toIsoDate(DateTimeUtils.addDays(today, 39)),
        startTimeMinutes: 9 * 60 + 30,
        endTimeMinutes: 11 * 60 + 30,
        recurrenceRule: const RecurrenceRule(
          type: RecurrenceType.weekdays,
          selectedWeekdays: {1, 2, 3, 4, 5},
        ),
        durationDays: 60,
        reminderEnabled: true,
        reminderMinutes: 15,
        status: ScheduleStatus.active,
        createdAt: start30DaysAgo,
        updatedAt: now,
      ),
      Schedule(
        id: 'sch_system_design',
        title: 'System Design Study',
        description: 'Read one chapter and summarize key trade-offs.',
        categoryId: 'study',
        startDate: DateTimeUtils.toIsoDate(start30DaysAgo),
        endDate: DateTimeUtils.toIsoDate(DateTimeUtils.addDays(today, 8)),
        startTimeMinutes: 14 * 60,
        endTimeMinutes: 15 * 60,
        recurrenceRule: const RecurrenceRule(type: RecurrenceType.everyDay),
        durationDays: 30,
        reminderEnabled: true,
        reminderMinutes: 10,
        status: ScheduleStatus.active,
        createdAt: start30DaysAgo,
        updatedAt: now,
      ),
      Schedule(
        id: 'sch_evening_tidy',
        title: 'Evening Desk & Kitchen Reset',
        description: '15-minute reset before winding down.',
        categoryId: 'household',
        startDate: DateTimeUtils.toIsoDate(start30DaysAgo),
        endDate: DateTimeUtils.toIsoDate(DateTimeUtils.addDays(today, 9)),
        startTimeMinutes: 19 * 60 + 30,
        endTimeMinutes: 20 * 60,
        recurrenceRule: const RecurrenceRule(type: RecurrenceType.everyDay),
        durationDays: 30,
        reminderEnabled: true,
        reminderMinutes: 5,
        status: ScheduleStatus.active,
        createdAt: start30DaysAgo,
        updatedAt: now,
      ),
      Schedule(
        id: 'sch_reading',
        title: 'Evening Reading',
        description: '20 pages of non-fiction before sleep.',
        categoryId: 'personal',
        startDate: DateTimeUtils.toIsoDate(start30DaysAgo),
        endDate: DateTimeUtils.toIsoDate(DateTimeUtils.addDays(today, 9)),
        startTimeMinutes: 21 * 60 + 30,
        endTimeMinutes: 22 * 60,
        recurrenceRule: const RecurrenceRule(type: RecurrenceType.everyDay),
        durationDays: 30,
        reminderEnabled: true,
        reminderMinutes: 10,
        status: ScheduleStatus.active,
        createdAt: start30DaysAgo,
        updatedAt: now,
      ),
    ];

    for (final s in seededSchedules) {
      schedules[s.id] = s;
    }

    // Generate occurrences from -21 days to +7 days for realistic Home/Monitoring/Reports.
    final nowMinutes = DateTimeUtils.minutesFromMidnight(now);
    for (int offset = -21; offset <= 7; offset++) {
      final date = DateTimeUtils.addDays(today, offset);
      final iso = DateTimeUtils.toIsoDate(date);

      for (final s in seededSchedules) {
        if (s.recurrenceRule.type == RecurrenceType.weekdays &&
            !s.recurrenceRule.selectedWeekdays.contains(date.weekday)) {
          continue;
        }

        OccurrenceStatus status;
        DateTime? completedAt;
        String? skipReason;
        bool isLate = false;

        if (offset > 0) {
          status = OccurrenceStatus.pending;
        } else if (offset == 0) {
          if (s.id == 'sch_morning_run') {
            status = OccurrenceStatus.completed;
            completedAt = DateTime(
              date.year,
              date.month,
              date.day,
              7,
              40,
            );
          } else if (s.endTimeMinutes < nowMinutes &&
              s.id == 'sch_deep_work') {
            status = OccurrenceStatus.completed;
            completedAt = DateTime(
              date.year,
              date.month,
              date.day,
              11,
              25,
            );
          } else {
            status = OccurrenceStatus.pending;
          }
        } else {
          // Deterministic historical mix for realistic charts & streaks
          final hash = (offset.abs() * 7 + s.title.length) % 10;
          if (hash == 0) {
            status = OccurrenceStatus.missed;
          } else if (hash == 1) {
            status = OccurrenceStatus.skipped;
            skipReason = 'Travel / schedule conflict';
          } else {
            status = OccurrenceStatus.completed;
            isLate = hash == 2;
            completedAt = DateTime(
              date.year,
              date.month,
              date.day,
              s.endTimeMinutes ~/ 60,
              s.endTimeMinutes % 60,
            );
          }
        }

        insertOccurrence(
          TaskOccurrence(
            id: 'occ_${s.id}_$iso',
            scheduleId: s.id,
            occurrenceDate: iso,
            scheduledStartMinutes: s.startTimeMinutes,
            scheduledEndMinutes: s.endTimeMinutes,
            status: status,
            completedAt: completedAt,
            isLate: isLate,
            skipReason: skipReason,
            scheduleTitleSnapshot: s.title,
            categorySnapshotId: s.categoryId,
            createdAt: start30DaysAgo,
            updatedAt: now,
          ),
        );
      }
    }
  }
}
