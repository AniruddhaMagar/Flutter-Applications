/// Externalized English strings for DayFlow v1.0 (PRD Section 12).
/// Organized by domain/screen so future ARB/intl localization drops in cleanly.
class AppStrings {
  const AppStrings._();

  // App identity
  static const String appName = 'DayFlow';
  static const String tagline =
      'Plan Your Day. Track Your Progress. Build Consistency.';

  // Navigation tabs
  static const String navHome = 'Home';
  static const String navSchedule = 'Schedule';
  static const String navMonitoring = 'Monitoring';
  static const String navReports = 'Reports';
  static const String navProfile = 'Profile';

  // Common actions & states
  static const String loading = 'Loading...';
  static const String retry = 'Retry';
  static const String cancel = 'Cancel';
  static const String save = 'Save';
  static const String edit = 'Edit';
  static const String delete = 'Delete';
  static const String confirm = 'Confirm';
  static const String close = 'Close';
  static const String skip = 'Skip';
  static const String next = 'Next';
  static const String getStarted = 'Get Started';
  static const String back = 'Back';
  static const String undo = 'Undo';
  static const String errorGenericTitle = 'Something went wrong';
  static const String errorGenericMessage =
      'We could not load this data right now. Please try again.';

  // Status labels (PRD 13.2 - never conveyed by colour alone)
  static const String statusCompleted = 'Completed';
  static const String statusCompletedLate = 'Completed late';
  static const String statusPending = 'Pending';
  static const String statusSkipped = 'Skipped';
  static const String statusMissed = 'Missed';

  // Schedule states
  static const String scheduleActive = 'Active';
  static const String schedulePaused = 'Paused';
  static const String scheduleEnded = 'Ended';

  // Onboarding (FR-ON)
  static const String onboardingSlide1Title = 'Plan Your Day';
  static const String onboardingSlide1Body =
      'Build focused daily routines with clear time windows and fixed durations from 7 to 90 days or custom.';
  static const String onboardingSlide2Title = 'Stay Consistent';
  static const String onboardingSlide2Body =
      'Receive reliable local reminders and mark each occurrence completed or skipped—never losing your history.';
  static const String onboardingSlide3Title = 'Track Your Progress';
  static const String onboardingSlide3Body =
      'See honest daily, weekly, and monthly consistency metrics computed directly from your stored records.';
  static const String onboardingNameLabel = 'What should we call you? (Optional)';
  static const String onboardingNameHint = 'Enter your name';
  static const String defaultDisplayName = 'there';
  static const String notificationRationaleTitle = 'Stay on track with reminders';
  static const String notificationRationaleBody =
      'DayFlow sends local reminders before your scheduled tasks start. You can change this anytime in Profile > Notification Settings.';
  static const String allowNotifications = 'Allow Notifications';
  static const String notNow = 'Not Now';

  // Home (FR-HM)
  static const String dailyProgress = 'Daily Progress';
  static const String todaysSchedule = "Today's Schedule";
  static const String upcomingActivities = 'Upcoming Activities';
  static const String quickActions = 'Quick Actions';
  static const String addTask = 'Add Task';
  static const String viewFullSchedule = 'View Full Schedule';
  static const String viewMonitoring = 'View Monitoring';
  static const String homeEmptyTitle = 'Your day is waiting to be planned.';
  static const String homeEmptySubtitle =
      'Create a duration-based routine to start building consistency.';
  static const String createFirstSchedule = 'Create Your First Schedule';
  static const String markComplete = 'Mark complete';
  static const String noUpcomingActivities = 'No more pending tasks today.';

  // Schedule (FR-SC, FR-CR, FR-SD)
  static const String scheduleTitle = 'Schedule';
  static const String allCategories = 'All';
  static const String scheduleEmptyTitle = 'No tasks scheduled for this date';
  static const String scheduleEmptySubtitle =
      'Tap + to create a schedule or choose another date.';
  static const String createSchedule = 'Create Schedule';
  static const String editSchedule = 'Edit Schedule';
  static const String scheduleDetails = 'Schedule Details';
  static const String taskTitleLabel = 'Task Title';
  static const String taskTitleHint = 'e.g. Morning Deep Work';
  static const String descriptionLabel = 'Description (optional)';
  static const String descriptionHint = 'Add context or goals for this routine';
  static const String categoryLabel = 'Category';
  static const String startTimeLabel = 'Start Time';
  static const String endTimeLabel = 'End Time';
  static const String startDateLabel = 'Start Date';
  static const String durationLabel = 'Duration';
  static const String repeatLabel = 'Repeat';
  static const String reminderLabel = 'Reminder';
  static const String notesLabel = 'Notes (optional)';
  static const String previewLabel = 'Schedule Preview';
  static const String discardChangesTitle = 'Discard changes?';
  static const String discardChangesBody =
      'You have unsaved edits. Are you sure you want to leave?';
  static const String discard = 'Discard';
  static const String pauseSchedule = 'Pause Schedule';
  static const String resumeSchedule = 'Resume Schedule';
  static const String endSchedule = 'End Schedule';
  static const String deleteSchedule = 'Delete Schedule';
  static const String deleteKeepHistory = 'Delete schedule, keep history';
  static const String deleteAllHistory = 'Delete schedule and history';

  // Monitoring (FR-MO, FR-ST)
  static const String monitoringTitle = 'Monitoring';
  static const String daily = 'Daily';
  static const String weekly = 'Weekly';
  static const String monthly = 'Monthly';
  static const String completionCalendar = 'Completion Calendar';
  static const String noEligibleTasks = 'No eligible tasks';
  static const String legendHigh = 'High (≥ target)';
  static const String legendPartial = 'Partial';
  static const String legendLow = 'Low / Missed';
  static const String legendNone = 'None / Future';

  // Reports (FR-RP)
  static const String reportsTitle = 'Reports';
  static const String rangeLast7Days = 'Last 7 days';
  static const String rangeLast30Days = 'Last 30 days';
  static const String rangeThisMonth = 'This month';
  static const String rangeAllTime = 'All time';
  static const String rangeCustom = 'Custom';
  static const String completionRate = 'Completion Rate';
  static const String consistencyRate = 'Consistency Rate';
  static const String currentStreak = 'Current Streak';
  static const String longestStreak = 'Longest Streak';
  static const String weeklyAverage = 'Weekly Average';
  static const String monthlyAverage = 'Monthly Average';
  static const String mostProductiveDay = 'Most Productive Day';
  static const String categoryPerformance = 'Category Performance';
  static const String missedTaskAnalysis = 'Missed Task Analysis';
  static const String howCalculated = 'How is this calculated?';

  // Profile & Settings (FR-PR)
  static const String profileTitle = 'Profile';
  static const String editProfile = 'Edit Profile';
  static const String notificationSettings = 'Notification Settings';
  static const String appearance = 'Appearance';
  static const String planningPreferences = 'Planning Preferences';
  static const String dataManagement = 'Data Management';
  static const String about = 'About DayFlow';
  static const String privacyPolicy = 'Privacy Policy';
  static const String termsOfUse = 'Terms of Use';
  static const String contactSupport = 'Contact Support';
  static const String exportJson = 'Export as JSON';
  static const String exportCsv = 'Export as CSV';
  static const String backupData = 'Backup to File';
  static const String restoreData = 'Restore from Backup';
  static const String clearAllData = 'Clear All Data';
}
