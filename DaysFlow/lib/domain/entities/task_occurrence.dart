/// Occurrence status state machine (PRD Section 10.1).
enum OccurrenceStatus {
  pending,
  completed,
  skipped,
  missed,
}

/// A single dated instance of a [Schedule] (PRD Section 11.1).
class TaskOccurrence {
  const TaskOccurrence({
    required this.id,
    required this.scheduleId,
    required this.occurrenceDate,
    required this.scheduledStartMinutes,
    required this.scheduledEndMinutes,
    required this.status,
    this.completedAt,
    this.isLate = false,
    this.skipReason,
    this.notes,
    required this.scheduleTitleSnapshot,
    required this.categorySnapshotId,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String scheduleId;

  /// Local calendar date (`yyyy-MM-dd`).
  final String occurrenceDate;

  /// Minutes from local midnight (0..1439).
  final int scheduledStartMinutes;
  final int scheduledEndMinutes;

  final OccurrenceStatus status;
  final DateTime? completedAt;
  final bool isLate;
  final String? skipReason;
  final String? notes;

  /// Snapshotted from template so history survives edits and soft deletes.
  final String scheduleTitleSnapshot;
  final String categorySnapshotId;

  final DateTime createdAt;
  final DateTime updatedAt;

  TaskOccurrence copyWith({
    String? id,
    String? scheduleId,
    String? occurrenceDate,
    int? scheduledStartMinutes,
    int? scheduledEndMinutes,
    OccurrenceStatus? status,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    bool? isLate,
    String? skipReason,
    bool clearSkipReason = false,
    String? notes,
    String? scheduleTitleSnapshot,
    String? categorySnapshotId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return TaskOccurrence(
      id: id ?? this.id,
      scheduleId: scheduleId ?? this.scheduleId,
      occurrenceDate: occurrenceDate ?? this.occurrenceDate,
      scheduledStartMinutes:
          scheduledStartMinutes ?? this.scheduledStartMinutes,
      scheduledEndMinutes: scheduledEndMinutes ?? this.scheduledEndMinutes,
      status: status ?? this.status,
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
      isLate: isLate ?? this.isLate,
      skipReason: clearSkipReason ? null : (skipReason ?? this.skipReason),
      notes: notes ?? this.notes,
      scheduleTitleSnapshot:
          scheduleTitleSnapshot ?? this.scheduleTitleSnapshot,
      categorySnapshotId: categorySnapshotId ?? this.categorySnapshotId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
