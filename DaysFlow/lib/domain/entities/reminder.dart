enum ReminderType {
  beforeStart,
  atStart,
  overdue,
  dailySummary,
  expiry,
}

class Reminder {
  const Reminder({
    required this.id,
    required this.occurrenceId,
    required this.notificationId,
    required this.scheduledAt,
    required this.type,
    required this.isEnabled,
  });

  final String id;
  final String occurrenceId;
  final int notificationId;
  final DateTime scheduledAt;
  final ReminderType type;
  final bool isEnabled;
}
