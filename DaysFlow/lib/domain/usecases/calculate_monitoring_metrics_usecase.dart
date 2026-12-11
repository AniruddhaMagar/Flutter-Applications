import 'package:daysflow/core/time/clock.dart';
import 'package:daysflow/core/time/date_time_utils.dart';
import 'package:daysflow/domain/entities/task_occurrence.dart';
import 'package:daysflow/domain/entities/user_settings.dart';
import 'package:daysflow/domain/repositories/reports_repository.dart';

/// Pure Dart calculation of Daily, Weekly, and Monthly monitoring metrics
/// following PRD Sections 10.2 and 10.3.
class CalculateMonitoringMetricsUseCase {
  const CalculateMonitoringMetricsUseCase(this._clock);

  final Clock _clock;

  DailyProgressSummary summarizeDay(
    String isoDate,
    List<TaskOccurrence> occurrences,
  ) {
    final c =
        occurrences.where((o) => o.status == OccurrenceStatus.completed).length;
    final p =
        occurrences.where((o) => o.status == OccurrenceStatus.pending).length;
    final s =
        occurrences.where((o) => o.status == OccurrenceStatus.skipped).length;
    final m =
        occurrences.where((o) => o.status == OccurrenceStatus.missed).length;
    final denom = c + m;
    return DailyProgressSummary(
      isoDate: isoDate,
      completedCount: c,
      pendingCount: p,
      skippedCount: s,
      missedCount: m,
      completionPercent: denom == 0 ? null : (c / denom) * 100,
    );
  }

  /// Computes the 7-day start date for [selectedDate] respecting [weekStartDay].
  DateTime weekStartFor(DateTime selectedDate, WeekStartDay weekStartDay) {
    final date = DateTimeUtils.dateOnly(selectedDate);
    final targetWeekday =
        weekStartDay == WeekStartDay.monday ? DateTime.monday : DateTime.sunday;
    final diff = (date.weekday - targetWeekday + 7) % 7;
    return DateTimeUtils.addDays(date, -diff);
  }

  /// Pooled completion percentage: total Completed / total (Completed + Missed) * 100.
  double? pooledCompletionPercent(List<DailyProgressSummary> summaries) {
    final c = summaries.fold<int>(0, (sum, s) => sum + s.completedCount);
    final m = summaries.fold<int>(0, (sum, s) => sum + s.missedCount);
    final denom = c + m;
    return denom == 0 ? null : (c / denom) * 100;
  }

  DayCompletionLevel dayCompletionLevel(
    DailyProgressSummary summary,
    int completionTargetPercent,
  ) {
    final todayIso = DateTimeUtils.toIsoDate(_clock.now());
    if (summary.isoDate.compareTo(todayIso) > 0 ||
        summary.eligibleDenominator == 0) {
      return DayCompletionLevel.noneOrFuture;
    }
    final pct = summary.completionPercent ?? 0;
    if (pct >= completionTargetPercent) return DayCompletionLevel.high;
    if (pct >= 40) return DayCompletionLevel.partial;
    return DayCompletionLevel.lowOrMissed;
  }
}
