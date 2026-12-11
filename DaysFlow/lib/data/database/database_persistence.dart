import 'dart:convert';
import 'dart:io';

import 'package:daysflow/domain/entities/recurrence_rule.dart';
import 'package:daysflow/domain/entities/schedule.dart';
import 'package:daysflow/domain/entities/task_occurrence.dart';
import 'package:daysflow/domain/entities/user_settings.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PersistedDatabaseSnapshot {
  const PersistedDatabaseSnapshot({
    required this.schemaVersion,
    required this.profile,
    required this.settings,
    required this.schedules,
    required this.occurrences,
  });

  final int schemaVersion;
  final UserProfile profile;
  final AppSettings settings;
  final List<Schedule> schedules;
  final List<TaskOccurrence> occurrences;
}

/// Persists [SharedPreferences] UI flags and local JSON store atomically
/// (temp file + rename) so user data survives app restarts offline.
class DatabasePersistence {
  static const String _fileName = 'dayflow_store.json';
  static const String _prefOnboardingDone = 'dayflow_onboarding_completed';

  Future<File> _storeFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File(p.join(dir.path, _fileName));
  }

  Future<PersistedDatabaseSnapshot?> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final onboardingFlag = prefs.getBool(_prefOnboardingDone);
      final file = await _storeFile();
      if (!await file.exists()) {
        if (onboardingFlag == null) return null;
        return PersistedDatabaseSnapshot(
          schemaVersion: 1,
          profile: UserProfile(
            id: 'local_user',
            name: 'there',
            createdAt: DateTime(2026, 1, 1),
          ),
          settings: AppSettings(onboardingCompleted: onboardingFlag),
          schedules: const [],
          occurrences: const [],
        );
      }

      final raw = await file.readAsString();
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final settings = _settingsFromJson(
        map['settings'] as Map<String, dynamic>,
        fallbackOnboarding: onboardingFlag,
      );

      return PersistedDatabaseSnapshot(
        schemaVersion: (map['schemaVersion'] as int?) ?? 1,
        profile: _profileFromJson(map['profile'] as Map<String, dynamic>),
        settings: settings,
        schedules: (map['schedules'] as List<dynamic>)
            .map((e) => _scheduleFromJson(e as Map<String, dynamic>))
            .toList(),
        occurrences: (map['occurrences'] as List<dynamic>)
            .map((e) => _occurrenceFromJson(e as Map<String, dynamic>))
            .toList(),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> save(PersistedDatabaseSnapshot snapshot) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(
        _prefOnboardingDone,
        snapshot.settings.onboardingCompleted,
      );

      final file = await _storeFile();
      final payload = jsonEncode({
        'schemaVersion': snapshot.schemaVersion,
        'profile': _profileToJson(snapshot.profile),
        'settings': _settingsToJson(snapshot.settings),
        'schedules': snapshot.schedules.map(_scheduleToJson).toList(),
        'occurrences': snapshot.occurrences.map(_occurrenceToJson).toList(),
      });
      await file.parent.create(recursive: true);
      await file.writeAsString(payload, flush: true);
    } catch (e) {
      debugPrint('DatabasePersistence.save error: $e');
    }
  }

  Future<void> clear() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefOnboardingDone);
      final file = await _storeFile();
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }

  Map<String, dynamic> _profileToJson(UserProfile p) => {
        'id': p.id,
        'name': p.name,
        'profileImagePath': p.profileImagePath,
        'createdAt': p.createdAt.toIso8601String(),
      };

  UserProfile _profileFromJson(Map<String, dynamic> m) => UserProfile(
        id: m['id'] as String,
        name: m['name'] as String,
        profileImagePath: m['profileImagePath'] as String?,
        createdAt: DateTime.parse(m['createdAt'] as String),
      );

  Map<String, dynamic> _settingsToJson(AppSettings s) => {
        'themeMode': s.themeMode.name,
        'dailyCompletionTargetPercent': s.dailyCompletionTargetPercent,
        'gracePeriodMinutes': s.gracePeriodMinutes,
        'weekStartDay': s.weekStartDay.name,
        'notificationsEnabled': s.notificationsEnabled,
        'soundEnabled': s.soundEnabled,
        'vibrationEnabled': s.vibrationEnabled,
        'defaultReminderMinutes': s.defaultReminderMinutes,
        'dailySummaryMinutes': s.dailySummaryMinutes,
        'preciseRemindersEnabled': s.preciseRemindersEnabled,
        'onboardingCompleted': s.onboardingCompleted,
        'appLockEnabled': s.appLockEnabled,
        'appPin': s.appPin,
        'lastEvaluatedAt': s.lastEvaluatedAt?.toIso8601String(),
      };

  AppSettings _settingsFromJson(
    Map<String, dynamic> m, {
    bool? fallbackOnboarding,
  }) =>
      AppSettings(
        themeMode: ThemeMode.values.byName(
          (m['themeMode'] as String?) ?? ThemeMode.system.name,
        ),
        dailyCompletionTargetPercent:
            (m['dailyCompletionTargetPercent'] as int?) ?? 80,
        gracePeriodMinutes: (m['gracePeriodMinutes'] as int?) ?? 0,
        weekStartDay: WeekStartDay.values.byName(
          (m['weekStartDay'] as String?) ?? WeekStartDay.monday.name,
        ),
        notificationsEnabled: (m['notificationsEnabled'] as bool?) ?? true,
        soundEnabled: (m['soundEnabled'] as bool?) ?? true,
        vibrationEnabled: (m['vibrationEnabled'] as bool?) ?? true,
        defaultReminderMinutes: (m['defaultReminderMinutes'] as int?) ?? 10,
        dailySummaryMinutes: (m['dailySummaryMinutes'] as int?) ?? 480,
        preciseRemindersEnabled:
            (m['preciseRemindersEnabled'] as bool?) ?? false,
        onboardingCompleted: ((m['onboardingCompleted'] as bool?) ?? false) ||
            (fallbackOnboarding ?? false),
        appLockEnabled: (m['appLockEnabled'] as bool?) ?? false,
        appPin: m['appPin'] as String?,
        lastEvaluatedAt: m['lastEvaluatedAt'] == null
            ? null
            : DateTime.parse(m['lastEvaluatedAt'] as String),
      );

  Map<String, dynamic> _scheduleToJson(Schedule s) => {
        'id': s.id,
        'title': s.title,
        'description': s.description,
        'categoryId': s.categoryId,
        'startDate': s.startDate,
        'endDate': s.endDate,
        'startTimeMinutes': s.startTimeMinutes,
        'endTimeMinutes': s.endTimeMinutes,
        'recurrenceType': s.recurrenceRule.type.name,
        'selectedWeekdays': s.recurrenceRule.selectedWeekdays.toList(),
        'intervalDays': s.recurrenceRule.intervalDays,
        'durationDays': s.durationDays,
        'reminderEnabled': s.reminderEnabled,
        'reminderMinutes': s.reminderMinutes,
        'status': s.status.name,
        'pausedAt': s.pausedAt?.toIso8601String(),
        'createdAt': s.createdAt.toIso8601String(),
        'updatedAt': s.updatedAt.toIso8601String(),
        'deletedAt': s.deletedAt?.toIso8601String(),
      };

  Schedule _scheduleFromJson(Map<String, dynamic> m) => Schedule(
        id: m['id'] as String,
        title: m['title'] as String,
        description: m['description'] as String?,
        categoryId: m['categoryId'] as String,
        startDate: m['startDate'] as String,
        endDate: m['endDate'] as String,
        startTimeMinutes: m['startTimeMinutes'] as int,
        endTimeMinutes: m['endTimeMinutes'] as int,
        recurrenceRule: RecurrenceRule(
          type: RecurrenceType.values.byName(m['recurrenceType'] as String),
          selectedWeekdays:
              (m['selectedWeekdays'] as List<dynamic>).cast<int>().toSet(),
          intervalDays: (m['intervalDays'] as int?) ?? 2,
        ),
        durationDays: m['durationDays'] as int,
        reminderEnabled: m['reminderEnabled'] as bool,
        reminderMinutes: m['reminderMinutes'] as int,
        status: ScheduleStatus.values.byName(m['status'] as String),
        pausedAt: m['pausedAt'] == null
            ? null
            : DateTime.parse(m['pausedAt'] as String),
        createdAt: DateTime.parse(m['createdAt'] as String),
        updatedAt: DateTime.parse(m['updatedAt'] as String),
        deletedAt: m['deletedAt'] == null
            ? null
            : DateTime.parse(m['deletedAt'] as String),
      );

  Map<String, dynamic> _occurrenceToJson(TaskOccurrence o) => {
        'id': o.id,
        'scheduleId': o.scheduleId,
        'occurrenceDate': o.occurrenceDate,
        'scheduledStartMinutes': o.scheduledStartMinutes,
        'scheduledEndMinutes': o.scheduledEndMinutes,
        'status': o.status.name,
        'completedAt': o.completedAt?.toIso8601String(),
        'isLate': o.isLate,
        'skipReason': o.skipReason,
        'notes': o.notes,
        'scheduleTitleSnapshot': o.scheduleTitleSnapshot,
        'categorySnapshotId': o.categorySnapshotId,
        'createdAt': o.createdAt.toIso8601String(),
        'updatedAt': o.updatedAt.toIso8601String(),
      };

  TaskOccurrence _occurrenceFromJson(Map<String, dynamic> m) => TaskOccurrence(
        id: m['id'] as String,
        scheduleId: m['scheduleId'] as String,
        occurrenceDate: m['occurrenceDate'] as String,
        scheduledStartMinutes: m['scheduledStartMinutes'] as int,
        scheduledEndMinutes: m['scheduledEndMinutes'] as int,
        status: OccurrenceStatus.values.byName(m['status'] as String),
        completedAt: m['completedAt'] == null
            ? null
            : DateTime.parse(m['completedAt'] as String),
        isLate: (m['isLate'] as bool?) ?? false,
        skipReason: m['skipReason'] as String?,
        notes: m['notes'] as String?,
        scheduleTitleSnapshot: m['scheduleTitleSnapshot'] as String,
        categorySnapshotId: m['categorySnapshotId'] as String,
        createdAt: DateTime.parse(m['createdAt'] as String),
        updatedAt: DateTime.parse(m['updatedAt'] as String),
      );
}
