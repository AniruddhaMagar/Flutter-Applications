enum DayCompletionLevel {
  high,
  partial,
  lowOrMissed,
  noneOrFuture,
}

class DailyProgressSummary {
  const DailyProgressSummary({
    required this.isoDate,
    required this.completedCount,
    required this.pendingCount,
    required this.skippedCount,
    required this.missedCount,
    required this.completionPercent,
  });

  final String isoDate;
  final int completedCount;
  final int pendingCount;
  final int skippedCount;
  final int missedCount;

  /// Null when eligible denominator is 0 ("No eligible tasks", PRD 10.3).
  final double? completionPercent;

  int get totalScheduledExcludingSkipped =>
      completedCount + pendingCount + missedCount;

  int get eligibleDenominator => completedCount + missedCount;
}

class CategoryPerformanceItem {
  const CategoryPerformanceItem({
    required this.categoryId,
    required this.completedCount,
    required this.missedCount,
    required this.skippedCount,
  });

  final String categoryId;
  final int completedCount;
  final int missedCount;
  final int skippedCount;

  double? get completionPercent {
    final denom = completedCount + missedCount;
    if (denom == 0) return null;
    return (completedCount / denom) * 100;
  }
}

class MissedTaskSummary {
  const MissedTaskSummary({
    required this.title,
    required this.categoryId,
    required this.missedCount,
  });

  final String title;
  final String categoryId;
  final int missedCount;
}

class ReportMetrics {
  const ReportMetrics({
    required this.completionRatePercent,
    required this.totalCompleted,
    required this.totalMissed,
    required this.totalSkipped,
    required this.weeklyAveragePercent,
    required this.monthlyAveragePercent,
    required this.consistencyRatePercent,
    required this.currentStreakDays,
    required this.longestStreakDays,
    required this.eligibleDaysCount,
    this.mostProductiveWeekday,
    required this.categoryPerformance,
    required this.mostMissedTasks,
    required this.missedByWeekday,
  });

  final double? completionRatePercent;
  final int totalCompleted;
  final int totalMissed;
  final int totalSkipped;
  final double? weeklyAveragePercent;
  final double? monthlyAveragePercent;
  final double? consistencyRatePercent;
  final int currentStreakDays;
  final int longestStreakDays;
  final int eligibleDaysCount;

  /// 1 = Monday .. 7 = Sunday; only populated when [eligibleDaysCount] >= 14.
  final int? mostProductiveWeekday;
  final List<CategoryPerformanceItem> categoryPerformance;
  final List<MissedTaskSummary> mostMissedTasks;

  /// Weekday (1..7) -> missed count.
  final Map<int, int> missedByWeekday;
}

abstract interface class ReportsRepository {
  Future<ReportMetrics> getReportMetrics({
    required String startIsoDate,
    required String endIsoDate,
    required int completionTargetPercent,
  });
}
