import 'package:daysflow/core/constants/app_constants.dart';
import 'package:daysflow/core/time/date_time_utils.dart';
import 'package:daysflow/data/database/app_database.dart';
import 'package:daysflow/domain/entities/task_category.dart';
import 'package:daysflow/domain/entities/task_occurrence.dart';
import 'package:daysflow/domain/repositories/reports_repository.dart';

class MockReportsRepository implements ReportsRepository {
  MockReportsRepository(this._db);

  final AppDatabase _db;

  @override
  Future<ReportMetrics> getReportMetrics({
    required String startIsoDate,
    required String endIsoDate,
    required int completionTargetPercent,
  }) async {
    final todayIso = DateTimeUtils.toIsoDate(_db.clock.now());
    final effectiveEnd =
        endIsoDate.compareTo(todayIso) > 0 ? todayIso : endIsoDate;

    final inRange = _db.occurrences.values
        .where(
          (o) =>
              o.occurrenceDate.compareTo(startIsoDate) >= 0 &&
              o.occurrenceDate.compareTo(effectiveEnd) <= 0,
        )
        .toList();

    int totalCompleted = 0;
    int totalMissed = 0;
    int totalSkipped = 0;

    final Map<String, List<TaskOccurrence>> byDate = {};
    final Map<String, List<TaskOccurrence>> byCategory = {
      for (final c in TaskCategory.builtIn) c.id: [],
    };
    final Map<String, MissedTaskSummary> missedByTitle = {};
    final Map<int, int> missedByWeekday = {
      for (int d = 1; d <= 7; d++) d: 0,
    };

    for (final occ in inRange) {
      byDate.putIfAbsent(occ.occurrenceDate, () => []).add(occ);
      byCategory.putIfAbsent(occ.categorySnapshotId, () => []).add(occ);

      switch (occ.status) {
        case OccurrenceStatus.completed:
          totalCompleted++;
        case OccurrenceStatus.missed:
          totalMissed++;
          final weekday = DateTimeUtils.parseIsoDate(occ.occurrenceDate).weekday;
          missedByWeekday[weekday] = (missedByWeekday[weekday] ?? 0) + 1;
          final existing = missedByTitle[occ.scheduleTitleSnapshot];
          missedByTitle[occ.scheduleTitleSnapshot] = MissedTaskSummary(
            title: occ.scheduleTitleSnapshot,
            categoryId: occ.categorySnapshotId,
            missedCount: (existing?.missedCount ?? 0) + 1,
          );
        case OccurrenceStatus.skipped:
          totalSkipped++;
        case OccurrenceStatus.pending:
          break;
      }
    }

    final denom = totalCompleted + totalMissed;
    final completionRate = denom == 0 ? null : (totalCompleted / denom) * 100;

    // Eligible days and daily percentages (PRD 10.2 & 10.3)
    int eligibleDays = 0;
    int successfulDays = 0;
    double sumDailyRates = 0;
    final Map<int, List<double>> weekdayRates = {};

    final sortedDates = byDate.keys.toList()..sort();
    int currentRun = 0;
    int longestStreak = 0;

    for (final iso in sortedDates) {
      final list = byDate[iso]!;
      final c = list.where((o) => o.status == OccurrenceStatus.completed).length;
      final m = list.where((o) => o.status == OccurrenceStatus.missed).length;
      final d = c + m;
      if (d == 0) continue;

      eligibleDays++;
      final pct = (c / d) * 100;
      sumDailyRates += pct;

      final weekday = DateTimeUtils.parseIsoDate(iso).weekday;
      weekdayRates.putIfAbsent(weekday, () => []).add(pct);

      if (pct >= completionTargetPercent) {
        successfulDays++;
        currentRun++;
        if (currentRun > longestStreak) longestStreak = currentRun;
      } else {
        if (iso != todayIso) {
          currentRun = 0;
        }
      }
    }

    final consistencyRate =
        eligibleDays == 0 ? null : (successfulDays / eligibleDays) * 100;
    final avgRate = eligibleDays == 0 ? null : sumDailyRates / eligibleDays;

    int? mostProductiveWeekday;
    if (eligibleDays >= AppConstants.minEligibleDaysForProductiveWeekday &&
        weekdayRates.isNotEmpty) {
      double bestAvg = -1;
      for (final entry in weekdayRates.entries) {
        final avg =
            entry.value.reduce((a, b) => a + b) / entry.value.length;
        if (avg > bestAvg) {
          bestAvg = avg;
          mostProductiveWeekday = entry.key;
        }
      }
    }

    final categoryPerformance = TaskCategory.builtIn.map((cat) {
      final list = byCategory[cat.id] ?? const [];
      return CategoryPerformanceItem(
        categoryId: cat.id,
        completedCount:
            list.where((o) => o.status == OccurrenceStatus.completed).length,
        missedCount:
            list.where((o) => o.status == OccurrenceStatus.missed).length,
        skippedCount:
            list.where((o) => o.status == OccurrenceStatus.skipped).length,
      );
    }).toList();

    final missedList = missedByTitle.values.toList()
      ..sort((a, b) => b.missedCount.compareTo(a.missedCount));

    return ReportMetrics(
      completionRatePercent: completionRate,
      totalCompleted: totalCompleted,
      totalMissed: totalMissed,
      totalSkipped: totalSkipped,
      weeklyAveragePercent: avgRate,
      monthlyAveragePercent: avgRate,
      consistencyRatePercent: consistencyRate,
      currentStreakDays: currentRun,
      longestStreakDays: longestStreak,
      eligibleDaysCount: eligibleDays,
      mostProductiveWeekday: mostProductiveWeekday,
      categoryPerformance: categoryPerformance,
      mostMissedTasks: missedList.take(5).toList(),
      missedByWeekday: missedByWeekday,
    );
  }
}
