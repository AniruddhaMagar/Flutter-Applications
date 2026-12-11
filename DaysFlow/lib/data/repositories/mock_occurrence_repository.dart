import 'package:daysflow/data/database/app_database.dart';
import 'package:daysflow/domain/entities/task_occurrence.dart';
import 'package:daysflow/domain/repositories/occurrence_repository.dart';

class MockOccurrenceRepository implements OccurrenceRepository {
  MockOccurrenceRepository(this._db);

  final AppDatabase _db;

  @override
  Future<List<TaskOccurrence>> getOccurrencesForDate(String isoDate) async {
    return _db.occurrences.values
        .where((o) => o.occurrenceDate == isoDate)
        .toList()
      ..sort(
        (a, b) => a.scheduledStartMinutes.compareTo(b.scheduledStartMinutes),
      );
  }

  @override
  Future<List<TaskOccurrence>> getOccurrencesInRange(
    String startIsoDate,
    String endIsoDate,
  ) async {
    return _db.occurrences.values
        .where(
          (o) =>
              o.occurrenceDate.compareTo(startIsoDate) >= 0 &&
              o.occurrenceDate.compareTo(endIsoDate) <= 0,
        )
        .toList()
      ..sort((a, b) {
        final dateCmp = a.occurrenceDate.compareTo(b.occurrenceDate);
        if (dateCmp != 0) return dateCmp;
        return a.scheduledStartMinutes.compareTo(b.scheduledStartMinutes);
      });
  }

  @override
  Future<List<TaskOccurrence>> getPendingOccurrencesUpTo(
    String maxIsoDate,
  ) async {
    return _db.occurrences.values
        .where(
          (o) =>
              o.status == OccurrenceStatus.pending &&
              o.occurrenceDate.compareTo(maxIsoDate) <= 0,
        )
        .toList();
  }

  @override
  Future<TaskOccurrence?> getOccurrenceById(String id) async {
    return _db.occurrences[id];
  }

  @override
  Future<void> markMissedBatch(List<String> occurrenceIds) async {
    if (occurrenceIds.isEmpty) return;
    await _db.transaction(() async {
      final now = _db.clock.now();
      for (final id in occurrenceIds) {
        final existing = _db.occurrences[id];
        if (existing != null && existing.status == OccurrenceStatus.pending) {
          _db.occurrences[id] = existing.copyWith(
            status: OccurrenceStatus.missed,
            updatedAt: now,
          );
        }
      }
    });
  }

  @override
  Future<void> markCompleted(
    String occurrenceId, {
    required DateTime completedAt,
    required bool isLate,
  }) async {
    final existing = _db.occurrences[occurrenceId];
    if (existing == null) return;
    _db.occurrences[occurrenceId] = existing.copyWith(
      status: OccurrenceStatus.completed,
      completedAt: completedAt,
      isLate: isLate,
      clearSkipReason: true,
      updatedAt: _db.clock.now(),
    );
    await _db.persist();
  }

  @override
  Future<void> markSkipped(String occurrenceId, {String? reason}) async {
    final existing = _db.occurrences[occurrenceId];
    if (existing == null) return;
    _db.occurrences[occurrenceId] = existing.copyWith(
      status: OccurrenceStatus.skipped,
      skipReason: reason,
      clearCompletedAt: true,
      isLate: false,
      updatedAt: _db.clock.now(),
    );
    await _db.persist();
  }

  @override
  Future<void> revertToPending(String occurrenceId) async {
    final existing = _db.occurrences[occurrenceId];
    if (existing == null) return;
    _db.occurrences[occurrenceId] = existing.copyWith(
      status: OccurrenceStatus.pending,
      clearCompletedAt: true,
      clearSkipReason: true,
      isLate: false,
      updatedAt: _db.clock.now(),
    );
    await _db.persist();
  }

  @override
  Future<void> updateNotes(String occurrenceId, String? notes) async {
    final existing = _db.occurrences[occurrenceId];
    if (existing == null) return;
    _db.occurrences[occurrenceId] = existing.copyWith(
      notes: notes,
      updatedAt: _db.clock.now(),
    );
    await _db.persist();
  }
}
