import 'package:daysflow/core/constants/app_constants.dart';
import 'package:daysflow/core/errors/app_failure.dart';
import 'package:daysflow/core/time/clock.dart';
import 'package:daysflow/core/time/date_time_utils.dart';
import 'package:daysflow/domain/entities/task_occurrence.dart';

class OccurrenceActionEligibility {
  const OccurrenceActionEligibility({
    required this.isFuture,
    required this.isLockedOlderThan48h,
    required this.canComplete,
    required this.canSkip,
    required this.isLateIfCompletedNow,
    required this.canEditPastRecord,
  });

  final bool isFuture;
  final bool isLockedOlderThan48h;
  final bool canComplete;
  final bool canSkip;
  final bool isLateIfCompletedNow;
  final bool canEditPastRecord;
}

/// Pure Dart state-machine & 48-hour lock rules (PRD 10.1, FR-ST-1..6).
class OccurrenceStatusUseCase {
  const OccurrenceStatusUseCase(this._clock);

  final Clock _clock;

  DateTime _scheduledEnd(TaskOccurrence occ) {
    final date = DateTimeUtils.parseIsoDate(occ.occurrenceDate);
    return DateTime(
      date.year,
      date.month,
      date.day,
      occ.scheduledEndMinutes ~/ 60,
      occ.scheduledEndMinutes % 60,
    );
  }

  OccurrenceActionEligibility checkEligibility(TaskOccurrence occ) {
    final now = _clock.now();
    final todayIso = DateTimeUtils.toIsoDate(now);
    final isFuture = occ.occurrenceDate.compareTo(todayIso) > 0;
    if (isFuture) {
      return const OccurrenceActionEligibility(
        isFuture: true,
        isLockedOlderThan48h: false,
        canComplete: false,
        canSkip: false,
        isLateIfCompletedNow: false,
        canEditPastRecord: false,
      );
    }

    final end = _scheduledEnd(occ);
    final hoursSinceEnd = now.difference(end).inMinutes / 60.0;
    final isLocked = hoursSinceEnd > AppConstants.lateCompletionWindowHours;

    final canComplete = !isLocked &&
        (occ.status == OccurrenceStatus.pending ||
            occ.status == OccurrenceStatus.missed);
    final canSkip = !isLocked && occ.status == OccurrenceStatus.pending;
    final isLate = occ.status == OccurrenceStatus.missed;

    return OccurrenceActionEligibility(
      isFuture: false,
      isLockedOlderThan48h: isLocked,
      canComplete: canComplete,
      canSkip: canSkip,
      isLateIfCompletedNow: isLate,
      canEditPastRecord: isLocked,
    );
  }

  /// Validates a completion transition and returns `(completedAt, isLate)`.
  /// Throws [ValidationFailure] if future or locked without [allowLockedPastEdit].
  ({DateTime completedAt, bool isLate}) validateCompletion(
    TaskOccurrence occ, {
    bool allowLockedPastEdit = false,
  }) {
    final eligibility = checkEligibility(occ);
    if (eligibility.isFuture) {
      throw const ValidationFailure(
        'Future occurrences cannot be completed.',
      );
    }
    if (eligibility.isLockedOlderThan48h && !allowLockedPastEdit) {
      throw const ValidationFailure(
        'Records older than 48 hours require explicit Edit past record confirmation.',
      );
    }
    if (occ.status == OccurrenceStatus.completed) {
      throw const ValidationFailure('Occurrence is already completed.');
    }
    return (
      completedAt: _clock.now(),
      isLate: occ.status == OccurrenceStatus.missed,
    );
  }

  /// Validates a skip transition.
  void validateSkip(
    TaskOccurrence occ, {
    bool allowLockedPastEdit = false,
  }) {
    final eligibility = checkEligibility(occ);
    if (eligibility.isFuture) {
      throw const ValidationFailure(
        'Future occurrences cannot be skipped.',
      );
    }
    if (eligibility.isLockedOlderThan48h && !allowLockedPastEdit) {
      throw const ValidationFailure(
        'Records older than 48 hours require explicit Edit past record confirmation.',
      );
    }
    if (occ.status != OccurrenceStatus.pending && !allowLockedPastEdit) {
      throw const ValidationFailure('Only pending occurrences can be skipped.');
    }
  }
}
