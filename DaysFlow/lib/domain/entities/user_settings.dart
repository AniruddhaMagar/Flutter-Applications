import 'package:material_ui/material_ui.dart';

enum WeekStartDay {
  monday,
  sunday,
}

class UserProfile {
  const UserProfile({
    required this.id,
    required this.name,
    this.profileImagePath,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String? profileImagePath;
  final DateTime createdAt;

  UserProfile copyWith({
    String? id,
    String? name,
    String? profileImagePath,
    bool clearProfileImagePath = false,
    DateTime? createdAt,
  }) {
    return UserProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      profileImagePath: clearProfileImagePath
          ? null
          : (profileImagePath ?? this.profileImagePath),
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.dailyCompletionTargetPercent = 80,
    this.gracePeriodMinutes = 0,
    this.weekStartDay = WeekStartDay.monday,
    this.notificationsEnabled = true,
    this.soundEnabled = true,
    this.vibrationEnabled = true,
    this.defaultReminderMinutes = 10,
    this.dailySummaryMinutes = 480, // 8:00 AM
    this.preciseRemindersEnabled = false,
    this.onboardingCompleted = false,
    this.appLockEnabled = false,
    this.appPin,
    this.lastEvaluatedAt,
  });

  final ThemeMode themeMode;
  final int dailyCompletionTargetPercent;
  final int gracePeriodMinutes;
  final WeekStartDay weekStartDay;
  final bool notificationsEnabled;
  final bool soundEnabled;
  final bool vibrationEnabled;
  final int defaultReminderMinutes;
  final int dailySummaryMinutes;
  final bool preciseRemindersEnabled;
  final bool onboardingCompleted;
  final bool appLockEnabled;
  final String? appPin;
  final DateTime? lastEvaluatedAt;

  AppSettings copyWith({
    ThemeMode? themeMode,
    int? dailyCompletionTargetPercent,
    int? gracePeriodMinutes,
    WeekStartDay? weekStartDay,
    bool? notificationsEnabled,
    bool? soundEnabled,
    bool? vibrationEnabled,
    int? defaultReminderMinutes,
    int? dailySummaryMinutes,
    bool? preciseRemindersEnabled,
    bool? onboardingCompleted,
    bool? appLockEnabled,
    String? appPin,
    bool clearAppPin = false,
    DateTime? lastEvaluatedAt,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      dailyCompletionTargetPercent:
          dailyCompletionTargetPercent ?? this.dailyCompletionTargetPercent,
      gracePeriodMinutes: gracePeriodMinutes ?? this.gracePeriodMinutes,
      weekStartDay: weekStartDay ?? this.weekStartDay,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      defaultReminderMinutes:
          defaultReminderMinutes ?? this.defaultReminderMinutes,
      dailySummaryMinutes: dailySummaryMinutes ?? this.dailySummaryMinutes,
      preciseRemindersEnabled:
          preciseRemindersEnabled ?? this.preciseRemindersEnabled,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      appLockEnabled: appLockEnabled ?? this.appLockEnabled,
      appPin: clearAppPin ? null : (appPin ?? this.appPin),
      lastEvaluatedAt: lastEvaluatedAt ?? this.lastEvaluatedAt,
    );
  }
}
