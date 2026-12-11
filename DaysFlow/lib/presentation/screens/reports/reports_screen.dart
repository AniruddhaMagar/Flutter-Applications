import 'package:daysflow/core/constants/app_constants.dart';
import 'package:daysflow/core/l10n/app_strings.dart';
import 'package:daysflow/core/theme/app_colors.dart';
import 'package:daysflow/core/widgets/dayflow_card.dart';
import 'package:daysflow/core/widgets/state_views.dart';
import 'package:daysflow/domain/entities/task_category.dart';
import 'package:daysflow/presentation/screens/reports/metric_explanation_sheet.dart';
import 'package:daysflow/presentation/viewmodels/reports_viewmodel.dart';
import 'package:daysflow/presentation/widgets/charts/dayflow_charts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  String _weekdayName(int weekday) {
    const names = {
      1: 'Monday',
      2: 'Tuesday',
      3: 'Wednesday',
      4: 'Thursday',
      5: 'Friday',
      6: 'Saturday',
      7: 'Sunday',
    };
    return names[weekday] ?? '';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reportsAsync = ref.watch(reportsProvider);
    final colors = context.dayFlowColors;

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.reportsTitle)),
      body: SafeArea(
        child: reportsAsync.when(
          loading: () => const DayFlowLoadingView(),
          error: (err, _) => DayFlowErrorView(
            message: err.toString(),
            onRetry: () => ref.invalidate(reportsProvider),
          ),
          data: (state) {
            final m = state.metrics;
            final hasAny =
                m.totalCompleted + m.totalMissed + m.totalSkipped > 0;

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: [
                SizedBox(
                  height: 44,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: ReportDateFilter.values.map((f) {
                      final label = switch (f) {
                        ReportDateFilter.last7Days => AppStrings.rangeLast7Days,
                        ReportDateFilter.last30Days =>
                          AppStrings.rangeLast30Days,
                        ReportDateFilter.thisMonth => AppStrings.rangeThisMonth,
                        ReportDateFilter.allTime => AppStrings.rangeAllTime,
                        ReportDateFilter.custom => AppStrings.rangeCustom,
                      };
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(label),
                          selected: state.filter == f,
                          onSelected: (_) async {
                            if (f == ReportDateFilter.custom) {
                              final range = await showDateRangePicker(
                                context: context,
                                firstDate: DateTime(2020, 1, 1),
                                lastDate: DateTime(2030, 12, 31),
                                initialDateRange: DateTimeRange(
                                  start: state.startDate,
                                  end: state.endDate,
                                ),
                              );
                              if (range != null) {
                                ref.read(reportsProvider.notifier).setFilter(
                                      f,
                                      customRange: range,
                                    );
                              }
                            } else {
                              ref.read(reportsProvider.notifier).setFilter(f);
                            }
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 16),
                if (!hasAny)
                  const DayFlowEmptyState(
                    icon: Icons.bar_chart_rounded,
                    title: 'No report data in this range',
                    subtitle:
                        'Complete or review scheduled tasks to see your honest performance metrics.',
                  )
                else ...[
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 1.45,
                    children: [
                      _MetricCard(
                        title: AppStrings.completionRate,
                        value: m.completionRatePercent == null
                            ? AppStrings.noEligibleTasks
                            : '${m.completionRatePercent!.round()}%',
                        subtitle: 'Skipped: ${m.totalSkipped}',
                        onInfo: () => showMetricExplanationSheet(
                          context: context,
                          title: AppStrings.completionRate,
                          formula: 'Completed ÷ (Completed + Missed) × 100',
                          details:
                              'Skipped occurrences are excluded from the denominator and shown separately so intentional skips never penalise your rate.',
                        ),
                      ),
                      _MetricCard(
                        title: AppStrings.consistencyRate,
                        value: m.consistencyRatePercent == null
                            ? AppStrings.noEligibleTasks
                            : '${m.consistencyRatePercent!.round()}%',
                        subtitle: '${m.eligibleDaysCount} eligible days',
                        onInfo: () => showMetricExplanationSheet(
                          context: context,
                          title: AppStrings.consistencyRate,
                          formula: 'Successful days ÷ Eligible days × 100',
                          details:
                              'A successful day is any eligible day whose completion percentage meets or exceeds your daily completion target.',
                        ),
                      ),
                      _MetricCard(
                        title: AppStrings.currentStreak,
                        value: '${m.currentStreakDays} days',
                        subtitle: 'Longest: ${m.longestStreakDays} days',
                        onInfo: () => showMetricExplanationSheet(
                          context: context,
                          title: AppStrings.currentStreak,
                          formula: 'Consecutive successful eligible days',
                          details:
                              'Days with no eligible tasks or only skipped tasks neither extend nor break your streak. Today does not break the streak until the day ends.',
                        ),
                      ),
                      _MetricCard(
                        title: 'Totals',
                        value: '${m.totalCompleted} done',
                        subtitle:
                            '${m.totalMissed} missed • ${m.totalSkipped} skipped',
                        onInfo: () => showMetricExplanationSheet(
                          context: context,
                          title: 'Occurrence Totals',
                          formula: 'Direct counts from stored occurrences',
                          details:
                              'Counts are computed strictly from persisted task occurrences in the selected date range.',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  DayFlowCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Averages & Productive Day',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            IconButton(
                              tooltip: AppStrings.howCalculated,
                              onPressed: () => showMetricExplanationSheet(
                                context: context,
                                title: 'Averages & Productive Day',
                                formula:
                                    'Mean of daily completion % across eligible days',
                                details:
                                    'Most Productive Day requires at least ${AppConstants.minEligibleDaysForProductiveWeekday} eligible days of data.',
                              ),
                              icon: const Icon(Icons.info_outline_rounded),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${AppStrings.weeklyAverage}: ${m.weeklyAveragePercent == null ? "—" : "${m.weeklyAveragePercent!.round()}%"}  •  ${AppStrings.monthlyAverage}: ${m.monthlyAveragePercent == null ? "—" : "${m.monthlyAveragePercent!.round()}%"}',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        if (m.mostProductiveWeekday != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            '${AppStrings.mostProductiveDay}: ${_weekdayName(m.mostProductiveWeekday!)}',
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(color: colors.completed),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  DayFlowCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                AppStrings.categoryPerformance,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            IconButton(
                              tooltip: AppStrings.howCalculated,
                              onPressed: () => showMetricExplanationSheet(
                                context: context,
                                title: AppStrings.categoryPerformance,
                                formula:
                                    'Category Completed ÷ (Completed + Missed) × 100',
                                details:
                                    'Uses the category snapshotted on each occurrence.',
                              ),
                              icon: const Icon(Icons.info_outline_rounded),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        CategoryPerformanceChart(items: m.categoryPerformance),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  DayFlowCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                AppStrings.missedTaskAnalysis,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            IconButton(
                              tooltip: AppStrings.howCalculated,
                              onPressed: () => showMetricExplanationSheet(
                                context: context,
                                title: AppStrings.missedTaskAnalysis,
                                formula: 'Occurrences with status = Missed',
                                details:
                                    'Shows which routines and weekdays account for missed occurrences.',
                              ),
                              icon: const Icon(Icons.info_outline_rounded),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (m.mostMissedTasks.isEmpty)
                          Text(
                            'No missed tasks in this period.',
                            style: Theme.of(context).textTheme.bodyMedium,
                          )
                        else
                          ...m.mostMissedTasks.map((item) {
                            final cat = TaskCategory.byId(item.categoryId);
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(cat.icon, color: cat.color),
                              title: Text(item.title),
                              trailing: Text(
                                '${item.missedCount} missed',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelLarge
                                    ?.copyWith(color: colors.missed),
                              ),
                            );
                          }),
                      ],
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.onInfo,
  });

  final String title;
  final String value;
  final String subtitle;
  final VoidCallback onInfo;

  @override
  Widget build(BuildContext context) {
    return DayFlowCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.labelMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              SizedBox(
                width: 28,
                height: 28,
                child: IconButton(
                  padding: EdgeInsets.zero,
                  iconSize: 18,
                  tooltip: AppStrings.howCalculated,
                  onPressed: onInfo,
                  icon: const Icon(Icons.info_outline_rounded),
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.labelSmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
