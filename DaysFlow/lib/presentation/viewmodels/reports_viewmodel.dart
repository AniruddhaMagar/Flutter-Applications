import 'package:daysflow/core/time/date_time_utils.dart';
import 'package:daysflow/domain/repositories/reports_repository.dart';
import 'package:daysflow/presentation/providers/app_providers.dart';
import 'package:daysflow/presentation/viewmodels/settings_viewmodel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum ReportDateFilter {
  last7Days,
  last30Days,
  thisMonth,
  allTime,
  custom,
}

class ReportsState {
  const ReportsState({
    required this.filter,
    required this.startDate,
    required this.endDate,
    required this.metrics,
  });

  final ReportDateFilter filter;
  final DateTime startDate;
  final DateTime endDate;
  final ReportMetrics metrics;
}

class ReportsNotifier extends AsyncNotifier<ReportsState> {
  ReportDateFilter _filter = ReportDateFilter.last30Days;
  DateTimeRange? _customRange;

  @override
  Future<ReportsState> build() async {
    final clock = ref.watch(clockProvider);
    final repo = ref.watch(reportsRepositoryProvider);
    final settings = await ref.watch(profileSettingsProvider.future);
    final today = DateTimeUtils.dateOnly(clock.now());

    final (start, end) = switch (_filter) {
      ReportDateFilter.last7Days => (
          DateTimeUtils.addDays(today, -6),
          today,
        ),
      ReportDateFilter.last30Days => (
          DateTimeUtils.addDays(today, -29),
          today,
        ),
      ReportDateFilter.thisMonth => (
          DateTime(today.year, today.month, 1),
          today,
        ),
      ReportDateFilter.allTime => (
          DateTime(2020, 1, 1),
          today,
        ),
      ReportDateFilter.custom => (
          _customRange?.start ?? DateTimeUtils.addDays(today, -13),
          _customRange?.end ?? today,
        ),
    };

    final metrics = await repo.getReportMetrics(
      startIsoDate: DateTimeUtils.toIsoDate(start),
      endIsoDate: DateTimeUtils.toIsoDate(end),
      completionTargetPercent: settings.settings.dailyCompletionTargetPercent,
    );

    return ReportsState(
      filter: _filter,
      startDate: start,
      endDate: end,
      metrics: metrics,
    );
  }

  void setFilter(ReportDateFilter filter, {DateTimeRange? customRange}) {
    _filter = filter;
    if (customRange != null) {
      _customRange = customRange;
    }
    ref.invalidateSelf();
  }
}

final reportsProvider =
    AsyncNotifierProvider<ReportsNotifier, ReportsState>(ReportsNotifier.new);
