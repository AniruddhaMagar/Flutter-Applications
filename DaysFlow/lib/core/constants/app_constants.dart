/// App-wide constants aligned with PRD Sections 8, 10, 12, and 13.
class AppConstants {
  const AppConstants._();

  static const String appName = 'DayFlow';
  static const String tagline =
      'Plan Your Day. Track Your Progress. Build Consistency.';
  static const String appVersion = '1.0.0';

  // Planning defaults (PRD 7, 8.4, 8.10)
  static const int defaultCompletionTargetPercent = 80;
  static const int minCompletionTargetPercent = 50;
  static const int maxCompletionTargetPercent = 100;
  static const int defaultGracePeriodMinutes = 0;
  static const List<int> gracePeriodOptions = [0, 5, 10, 15, 30];
  static const int lateCompletionWindowHours = 48;
  static const int undoWindowSeconds = 5;

  // Schedule form rules (PRD 8.4)
  static const int maxTitleLength = 60;
  static const int maxDescriptionLength = 300;
  static const int maxNotesLength = 500;
  static const List<int> durationPresetsDays = [7, 14, 21, 30, 60, 90];
  static const int minCustomDurationDays = 1;
  static const int maxCustomDurationDays = 365;
  static const int minCustomIntervalDays = 2;
  static const int maxCustomIntervalDays = 30;
  static const List<int> reminderMinuteOptions = [0, 5, 10, 15, 30, 60];
  static const int defaultReminderMinutes = 10;

  // Notification limits (PRD 8.9)
  static const int rollingAlarmWindowDays = 7;
  static const int maxPendingAlarms = 400;

  // Analytics thresholds (PRD 8.8, 10.3)
  static const int minEligibleDaysForProductiveWeekday = 14;

  // Layout & accessibility tokens (PRD 12, 13.3)
  static const double minTouchTargetSize = 48.0;
  static const double cardRadius = 16.0;
  static const double featureCardRadius = 20.0;
  static const double inputRadius = 12.0;
  static const double cardPadding = 16.0;
  static const double primaryButtonHeight = 50.0;
}
