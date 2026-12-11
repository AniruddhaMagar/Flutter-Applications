import 'package:daysflow/domain/entities/task_occurrence.dart';

abstract interface class OccurrenceRepository {
  Future<List<TaskOccurrence>> getOccurrencesForDate(String isoDate);

  Future<List<TaskOccurrence>> getOccurrencesInRange(
    String startIsoDate,
    String endIsoDate,
  );

  Future<List<TaskOccurrence>> getPendingOccurrencesUpTo(String maxIsoDate);

  Future<TaskOccurrence?> getOccurrenceById(String id);

  Future<void> markMissedBatch(List<String> occurrenceIds);

  Future<void> markCompleted(
    String occurrenceId, {
    required DateTime completedAt,
    required bool isLate,
  });

  Future<void> markSkipped(
    String occurrenceId, {
    String? reason,
  });

  Future<void> revertToPending(String occurrenceId);

  Future<void> updateNotes(String occurrenceId, String? notes);
}
