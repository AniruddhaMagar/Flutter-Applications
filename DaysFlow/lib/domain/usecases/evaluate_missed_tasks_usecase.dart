import 'package:daysflow/core/time/clock.dart';
import 'package:daysflow/core/time/date_time_utils.dart';
import 'package:daysflow/domain/entities/task_occurrence.dart';

class MissedEvaluationResult {
  const MissedEvaluationResult({
    required this.newlyMissedIds,
    required this.evaluatedAt,
    required this.clockMovedBackwards,
  });

  final List<String> newlyMissedIds;
  final DateTime evaluatedAt;
  final bool clockMovedBackwards;
}

/// Pure Dart use case that evaluates Pending -> Missed transitions when
/// `scheduledEndTime + gracePeriodMinutes` has passed (FR-ST-3, FR-ST-8, PRD 10.5 & 10.6).
class EvaluateMissedTasksUseCase {
  const EvaluateMissedTasksUseCase(this._clock);

  final Clock _clock;

  /// Evaluates [occurrences] against `clock.now()` and [gracePeriodMinutes].
  /// If `clock.now()` is earlier than [lastEvaluatedAt], returns
  /// `clockMovedBackwards: true` with zero status changes (PRD 10.5).
  MissedEvaluationResult evaluate({
    required List<TaskOccurrence> occurrences,
    required int gracePeriodMinutes,
    required DateTime? lastEvaluatedAt,
  }) {
    final now = _clock.now();
    if (lastEvaluatedAt != null && now.isBefore(lastEvaluatedAt)) {
      return MissedEvaluationResult(
        newlyMissedIds: const [],
        evaluatedAt: lastEvaluatedAt,
        clockMovedBackwards: true,
      );
    }

    final newlyMissed = <String>[];
    for (final occ in occurrences) {
      if (occ.status != OccurrenceStatus.pending) continue;
      final endPlusGrace = _occurrenceEndWithGrace(occ, gracePeriodMinutes);
      if (!now.isBefore(endPlusGrace)) {
        newlyMissed.add(occ.id);
      }
    }

    return MissedEvaluationResult(
      newlyMissedIds: newlyMissed,
      evaluatedAt: now,
      clockMovedBackwards: false,
    );
  }

  DateTime _occurrenceEndWithGrace(
    TaskOccurrence occ,
    int gracePeriodMinutes,
  ) {
    final date = DateTimeUtils.parseIsoDate(occ.occurrenceDate);
    return DateTime(
      date.year,
      date.month,
      date.day,
      occ.scheduledEndMinutes ~/ 60,
      occ.scheduledEndMinutes % 60,
    ).add(Duration(minutes: gracePeriodMinutes));
  }
}
