import 'package:daysflow/core/time/date_time_utils.dart';
import 'package:daysflow/domain/entities/task_occurrence.dart';
import 'package:daysflow/domain/repositories/reports_repository.dart';
import 'package:daysflow/presentation/providers/app_providers.dart';
import 'package:daysflow/presentation/viewmodels/settings_viewmodel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum MonitoringPeriod {
  daily,
  weekly,
  monthly,
}

class MonitoringState {
  const MonitoringState({
    required this.period,
    required this.selectedDate,
    required this.dailySummary,
    required this.dailyOccurrences,
    required this.weeklySummaries,
    required this.weeklyCompletionPercent,
    required this.monthlySummaries,
    required this.monthlyCompletionPercent,
    required this.monthlyActiveDays,
    required this.monthlyCompleted,
    required this.monthlyMissed,
    required this.completionTargetPercent,
    required this.levelForSummary,
  });

  final MonitoringPeriod period;
  final DateTime selectedDate;
  final DailyProgressSummary dailySummary;
  final List<TaskOccurrence> dailyOccurrences;
  final List<DailyProgressSummary> weeklySummaries;
  final double? weeklyCompletionPercent;
  final List<DailyProgressSummary> monthlySummaries;
  final double? monthlyCompletionPercent;
  final int monthlyActiveDays;
  final int monthlyCompleted;
  final int monthlyMissed;
  final int completionTargetPercent;
  final DayCompletionLevel Function(DailyProgressSummary, String) levelForSummary;
}

class MonitoringNotifier extends AsyncNotifier<MonitoringState> {
  MonitoringPeriod _period = MonitoringPeriod.daily;
  DateTime? _selectedDate;

  @override
  Future<MonitoringState> build() async {
    final clock = ref.watch(clockProvider);
    final occRepo = ref.watch(occurrenceRepositoryProvider);
    final calc = ref.watch(calculateMonitoringMetricsUseCaseProvider);
    final settingsState = await ref.watch(profileSettingsProvider.future);
    final target = settingsState.settings.dailyCompletionTargetPercent;
    final weekStartPref = settingsState.settings.weekStartDay;

    final today = DateTimeUtils.dateOnly(clock.now());
    final todayIso = DateTimeUtils.toIsoDate(today);

    // Evaluate missed tasks up to today before computing monitoring stats
    final pendingUpToToday = await occRepo.getPendingOccurrencesUpTo(todayIso);
    final evalResult = ref.read(evaluateMissedTasksUseCaseProvider).evaluate(
          occurrences: pendingUpToToday,
          gracePeriodMinutes: settingsState.settings.gracePeriodMinutes,
          lastEvaluatedAt: settingsState.settings.lastEvaluatedAt,
        );
    if (!evalResult.clockMovedBackwards && evalResult.newlyMissedIds.isNotEmpty) {
      await occRepo.markMissedBatch(evalResult.newlyMissedIds);
    }

    final selected = _selectedDate ?? today;
    _selectedDate = selected;

    // Daily
    final selectedIso = DateTimeUtils.toIsoDate(selected);
    final dailyOccs = await occRepo.getOccurrencesForDate(selectedIso);
    final dailySummary = calc.summarizeDay(selectedIso, dailyOccs);

    // Weekly (respects Monday or Sunday start preference)
    final weekStart = calc.weekStartFor(selected, weekStartPref);
    final weekEnd = DateTimeUtils.addDays(weekStart, 6);
    final weekOccs = await occRepo.getOccurrencesInRange(
      DateTimeUtils.toIsoDate(weekStart),
      DateTimeUtils.toIsoDate(weekEnd),
    );
    final weeklySummaries = List.generate(7, (i) {
      final d = DateTimeUtils.toIsoDate(DateTimeUtils.addDays(weekStart, i));
      return calc.summarizeDay(
        d,
        weekOccs.where((o) => o.occurrenceDate == d).toList(),
      );
    });
    final weeklyPct = calc.pooledCompletionPercent(weeklySummaries);

    // Monthly
    final monthStart = DateTime(selected.year, selected.month, 1);
    final daysInMonth = DateTime(selected.year, selected.month + 1, 0).day;
    final monthEnd = DateTime(selected.year, selected.month, daysInMonth);
    final monthOccs = await occRepo.getOccurrencesInRange(
      DateTimeUtils.toIsoDate(monthStart),
      DateTimeUtils.toIsoDate(monthEnd),
    );
    final monthlySummaries = List.generate(daysInMonth, (i) {
      final d = DateTimeUtils.toIsoDate(
        DateTime(selected.year, selected.month, i + 1),
      );
      return calc.summarizeDay(
        d,
        monthOccs.where((o) => o.occurrenceDate == d).toList(),
      );
    });

    final monthlyPct = calc.pooledCompletionPercent(monthlySummaries);
    final mComp = monthlySummaries.fold(0, (a, b) => a + b.completedCount);
    final mMissed = monthlySummaries.fold(0, (a, b) => a + b.missedCount);
    final activeDays =
        monthlySummaries.where((s) => s.eligibleDenominator > 0).length;

    return MonitoringState(
      period: _period,
      selectedDate: selected,
      dailySummary: dailySummary,
      dailyOccurrences: dailyOccs,
      weeklySummaries: weeklySummaries,
      weeklyCompletionPercent: weeklyPct,
      monthlySummaries: monthlySummaries,
      monthlyCompletionPercent: monthlyPct,
      monthlyActiveDays: activeDays,
      monthlyCompleted: mComp,
      monthlyMissed: mMissed,
      completionTargetPercent: target,
      levelForSummary: (summary, _) => calc.dayCompletionLevel(summary, target),
    );
  }

  void setPeriod(MonitoringPeriod period) {
    _period = period;
    final current = state.valueOrNull;
    if (current != null) {
      state = AsyncData(
        MonitoringState(
          period: period,
          selectedDate: current.selectedDate,
          dailySummary: current.dailySummary,
          dailyOccurrences: current.dailyOccurrences,
          weeklySummaries: current.weeklySummaries,
          weeklyCompletionPercent: current.weeklyCompletionPercent,
          monthlySummaries: current.monthlySummaries,
          monthlyCompletionPercent: current.monthlyCompletionPercent,
          monthlyActiveDays: current.monthlyActiveDays,
          monthlyCompleted: current.monthlyCompleted,
          monthlyMissed: current.monthlyMissed,
          completionTargetPercent: current.completionTargetPercent,
          levelForSummary: current.levelForSummary,
        ),
      );
    }
  }

  Future<void> selectDate(DateTime date) async {
    _selectedDate = DateTimeUtils.dateOnly(date);
    ref.invalidateSelf();
  }
}

final monitoringProvider =
    AsyncNotifierProvider<MonitoringNotifier, MonitoringState>(
  MonitoringNotifier.new,
);
