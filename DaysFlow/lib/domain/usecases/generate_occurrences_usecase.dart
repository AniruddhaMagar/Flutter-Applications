import 'package:daysflow/core/constants/app_constants.dart';
import 'package:daysflow/core/time/clock.dart';
import 'package:daysflow/core/time/date_time_utils.dart';
import 'package:daysflow/domain/entities/recurrence_rule.dart';
import 'package:daysflow/domain/entities/schedule.dart';
import 'package:daysflow/domain/entities/task_occurrence.dart';

class ScheduleDraft {
  const ScheduleDraft({
    required this.title,
    this.description,
    required this.categoryId,
    required this.startDate,
    required this.startTimeMinutes,
    required this.endTimeMinutes,
    required this.durationDays,
    required this.recurrenceRule,
    required this.reminderEnabled,
    required this.reminderMinutes,
    this.notes,
    this.isEditing = false,
  });

  final String title;
  final String? description;
  final String categoryId;
  final DateTime startDate;
  final int startTimeMinutes;
  final int endTimeMinutes;
  final int durationDays;
  final RecurrenceRule recurrenceRule;
  final bool reminderEnabled;
  final int reminderMinutes;
  final String? notes;
  final bool isEditing;
}

class ScheduleValidationResult {
  const ScheduleValidationResult({
    this.titleError,
    this.descriptionError,
    this.timeError,
    this.startDateError,
    this.durationError,
    this.recurrenceError,
    this.notesError,
  });

  final String? titleError;
  final String? descriptionError;
  final String? timeError;
  final String? startDateError;
  final String? durationError;
  final String? recurrenceError;
  final String? notesError;

  bool get isValid =>
      titleError == null &&
      descriptionError == null &&
      timeError == null &&
      startDateError == null &&
      durationError == null &&
      recurrenceError == null &&
      notesError == null;
}

class SchedulePreview {
  const SchedulePreview({
    required this.endDate,
    required this.occurrenceDates,
  });

  final DateTime endDate;
  final List<DateTime> occurrenceDates;

  int get occurrenceCount => occurrenceDates.length;
}

/// Pure Dart use case for validating schedules, computing previews, and
/// generating non-duplicate [TaskOccurrence] records (PRD 8.4, 10.6).
class GenerateOccurrencesUseCase {
  const GenerateOccurrencesUseCase(this._clock);

  final Clock _clock;

  ScheduleValidationResult validate(ScheduleDraft draft) {
    final trimmedTitle = draft.title.trim();
    String? titleError;
    if (trimmedTitle.isEmpty) {
      titleError = 'Task title is required.';
    } else if (trimmedTitle.length > AppConstants.maxTitleLength) {
      titleError = 'Max ${AppConstants.maxTitleLength} characters.';
    }

    String? descriptionError;
    if (draft.description != null &&
        draft.description!.trim().length > AppConstants.maxDescriptionLength) {
      descriptionError =
          'Max ${AppConstants.maxDescriptionLength} characters.';
    }

    String? timeError;
    if (draft.startTimeMinutes < 0 ||
        draft.startTimeMinutes >= 1440 ||
        draft.endTimeMinutes <= draft.startTimeMinutes ||
        draft.endTimeMinutes > 1440) {
      timeError = 'End time must be after start time (same day).';
    }

    String? startDateError;
    final today = DateTimeUtils.dateOnly(_clock.now());
    final start = DateTimeUtils.dateOnly(draft.startDate);
    if (!draft.isEditing && start.isBefore(today)) {
      startDateError = 'Start date cannot be earlier than today.';
    }

    String? durationError;
    if (draft.durationDays < AppConstants.minCustomDurationDays ||
        draft.durationDays > AppConstants.maxCustomDurationDays) {
      durationError =
          'Duration must be between ${AppConstants.minCustomDurationDays} and ${AppConstants.maxCustomDurationDays} days.';
    }

    String? notesError;
    if (draft.notes != null &&
        draft.notes!.trim().length > AppConstants.maxNotesLength) {
      notesError = 'Max ${AppConstants.maxNotesLength} characters.';
    }

    String? recurrenceError;
    if (draft.recurrenceRule.type == RecurrenceType.weekdays &&
        draft.recurrenceRule.selectedWeekdays.isEmpty) {
      recurrenceError = 'Select at least one weekday.';
    } else if (draft.recurrenceRule.type == RecurrenceType.customInterval &&
        (draft.recurrenceRule.intervalDays <
                AppConstants.minCustomIntervalDays ||
            draft.recurrenceRule.intervalDays >
                AppConstants.maxCustomIntervalDays)) {
      recurrenceError =
          'Interval must be between ${AppConstants.minCustomIntervalDays} and ${AppConstants.maxCustomIntervalDays} days.';
    } else if (durationError == null) {
      final preview = computePreview(
        startDate: start,
        durationDays: draft.durationDays,
        rule: draft.recurrenceRule,
      );
      if (preview.occurrenceCount == 0) {
        recurrenceError = 'No tasks would be created.';
      }
    }

    return ScheduleValidationResult(
      titleError: titleError,
      descriptionError: descriptionError,
      timeError: timeError,
      startDateError: startDateError,
      durationError: durationError,
      recurrenceError: recurrenceError,
      notesError: notesError,
    );
  }

  /// Computes end date and matching occurrence dates using pure calendar arithmetic
  /// (safe across month ends, leap days, and DST transitions).
  SchedulePreview computePreview({
    required DateTime startDate,
    required int durationDays,
    required RecurrenceRule rule,
  }) {
    final start = DateTimeUtils.dateOnly(startDate);
    final safeDuration = durationDays.clamp(
      AppConstants.minCustomDurationDays,
      AppConstants.maxCustomDurationDays,
    );
    final endDate = DateTimeUtils.addDays(start, safeDuration - 1);
    final dates = <DateTime>[];

    for (int offset = 0; offset < safeDuration; offset++) {
      final candidate = DateTimeUtils.addDays(start, offset);
      if (_matchesRule(candidate, offset, rule)) {
        dates.add(candidate);
      }
    }

    return SchedulePreview(endDate: endDate, occurrenceDates: dates);
  }

  /// Generates occurrences for a [schedule] from [fromDate] (inclusive) up to
  /// [schedule.endDate] (inclusive), skipping any date already present in [existingIsoDates].
  List<TaskOccurrence> generateOccurrences({
    required Schedule schedule,
    DateTime? fromDate,
    Set<String> existingIsoDates = const {},
    String? initialNotes,
  }) {
    final now = _clock.now();
    final scheduleStart = DateTimeUtils.parseIsoDate(schedule.startDate);
    final scheduleEnd = DateTimeUtils.parseIsoDate(schedule.endDate);
    final effectiveFrom = fromDate == null
        ? scheduleStart
        : (DateTimeUtils.dateOnly(fromDate).isBefore(scheduleStart)
            ? scheduleStart
            : DateTimeUtils.dateOnly(fromDate));

    if (effectiveFrom.isAfter(scheduleEnd)) {
      return const [];
    }

    final totalDays = DateTimeUtils.daysBetween(scheduleStart, scheduleEnd) + 1;
    final result = <TaskOccurrence>[];

    for (int offset = 0; offset < totalDays; offset++) {
      final candidate = DateTimeUtils.addDays(scheduleStart, offset);
      if (candidate.isBefore(effectiveFrom)) continue;
      if (!_matchesRule(candidate, offset, schedule.recurrenceRule)) continue;

      final iso = DateTimeUtils.toIsoDate(candidate);
      if (existingIsoDates.contains(iso)) continue;

      result.add(
        TaskOccurrence(
          id: 'occ_${schedule.id}_$iso',
          scheduleId: schedule.id,
          occurrenceDate: iso,
          scheduledStartMinutes: schedule.startTimeMinutes,
          scheduledEndMinutes: schedule.endTimeMinutes,
          status: OccurrenceStatus.pending,
          notes: initialNotes,
          scheduleTitleSnapshot: schedule.title,
          categorySnapshotId: schedule.categoryId,
          createdAt: now,
          updatedAt: now,
        ),
      );
    }

    return result;
  }

  bool _matchesRule(DateTime date, int offsetFromStart, RecurrenceRule rule) {
    return switch (rule.type) {
      RecurrenceType.everyDay => true,
      RecurrenceType.weekdays => rule.selectedWeekdays.contains(date.weekday),
      RecurrenceType.weekends =>
        date.weekday == DateTime.saturday || date.weekday == DateTime.sunday,
      RecurrenceType.customInterval =>
        rule.intervalDays > 0 && offsetFromStart % rule.intervalDays == 0,
    };
  }
}
