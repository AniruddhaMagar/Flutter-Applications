import 'package:daysflow/domain/entities/recurrence_rule.dart';

enum ScheduleStatus {
  active,
  paused,
  ended,
}

/// Schedule template entity (PRD Section 11.1).
/// Templates and occurrences are stored separately so edits never rewrite history.
class Schedule {
  const Schedule({
    required this.id,
    required this.title,
    this.description,
    required this.categoryId,
    required this.startDate,
    required this.endDate,
    required this.startTimeMinutes,
    required this.endTimeMinutes,
    required this.recurrenceRule,
    required this.durationDays,
    required this.reminderEnabled,
    required this.reminderMinutes,
    required this.status,
    this.pausedAt,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  final String id;
  final String title;
  final String? description;
  final String categoryId;

  /// ISO 8601 local calendar date `yyyy-MM-dd`.
  final String startDate;
  final String endDate;

  /// Minutes from local midnight (0..1439).
  final int startTimeMinutes;
  final int endTimeMinutes;

  final RecurrenceRule recurrenceRule;
  final int durationDays;
  final bool reminderEnabled;
  final int reminderMinutes;
  final ScheduleStatus status;
  final DateTime? pausedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;

  Schedule copyWith({
    String? id,
    String? title,
    String? description,
    String? categoryId,
    String? startDate,
    String? endDate,
    int? startTimeMinutes,
    int? endTimeMinutes,
    RecurrenceRule? recurrenceRule,
    int? durationDays,
    bool? reminderEnabled,
    int? reminderMinutes,
    ScheduleStatus? status,
    DateTime? pausedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? deletedAt,
  }) {
    return Schedule(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      categoryId: categoryId ?? this.categoryId,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      startTimeMinutes: startTimeMinutes ?? this.startTimeMinutes,
      endTimeMinutes: endTimeMinutes ?? this.endTimeMinutes,
      recurrenceRule: recurrenceRule ?? this.recurrenceRule,
      durationDays: durationDays ?? this.durationDays,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      reminderMinutes: reminderMinutes ?? this.reminderMinutes,
      status: status ?? this.status,
      pausedAt: pausedAt ?? this.pausedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }
}
