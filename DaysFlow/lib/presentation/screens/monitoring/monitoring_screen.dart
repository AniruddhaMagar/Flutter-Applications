import 'package:daysflow/core/l10n/app_strings.dart';
import 'package:daysflow/core/theme/app_colors.dart';
import 'package:daysflow/core/time/date_time_utils.dart';
import 'package:daysflow/core/widgets/dayflow_card.dart';
import 'package:daysflow/core/widgets/progress_ring.dart';
import 'package:daysflow/core/widgets/state_views.dart';
import 'package:daysflow/domain/repositories/reports_repository.dart';
import 'package:daysflow/presentation/providers/app_providers.dart';
import 'package:daysflow/presentation/viewmodels/home_viewmodel.dart';
import 'package:daysflow/presentation/viewmodels/monitoring_viewmodel.dart';
import 'package:daysflow/presentation/widgets/charts/dayflow_charts.dart';
import 'package:daysflow/presentation/widgets/occurrence_card.dart';
import 'package:daysflow/presentation/widgets/occurrence_detail_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class MonitoringScreen extends ConsumerWidget {
  const MonitoringScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final monitoringAsync = ref.watch(monitoringProvider);
    final todayIso = DateTimeUtils.toIsoDate(ref.watch(clockProvider).now());

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.monitoringTitle),
        actions: [
          IconButton(
            tooltip: AppStrings.completionCalendar,
            onPressed: () => context.push('/monitoring/calendar'),
            icon: const Icon(Icons.calendar_view_month_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: monitoringAsync.when(
          loading: () => const DayFlowLoadingView(),
          error: (err, _) => DayFlowErrorView(
            message: err.toString(),
            onRetry: () => ref.invalidate(monitoringProvider),
          ),
          data: (state) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: [
                SegmentedButton<MonitoringPeriod>(
                  segments: const [
                    ButtonSegment(
                      value: MonitoringPeriod.daily,
                      label: Text(AppStrings.daily),
                    ),
                    ButtonSegment(
                      value: MonitoringPeriod.weekly,
                      label: Text(AppStrings.weekly),
                    ),
                    ButtonSegment(
                      value: MonitoringPeriod.monthly,
                      label: Text(AppStrings.monthly),
                    ),
                  ],
                  selected: {state.period},
                  onSelectionChanged: (set) {
                    ref.read(monitoringProvider.notifier).setPeriod(set.first);
                  },
                ),
                const SizedBox(height: 16),
                AnimatedSwitcher(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 220),
                  child: KeyedSubtree(
                    key: ValueKey(state.period),
                    child: switch (state.period) {
                      MonitoringPeriod.daily => _DailySection(
                          state: state,
                          todayIso: todayIso,
                        ),
                      MonitoringPeriod.weekly => _WeeklySection(state: state),
                      MonitoringPeriod.monthly => _MonthlySection(
                          state: state,
                          todayIso: todayIso,
                        ),
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _DailySection extends ConsumerWidget {
  const _DailySection({
    required this.state,
    required this.todayIso,
  });

  final MonitoringState state;
  final String todayIso;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.dayFlowColors;
    final summary = state.dailySummary;
    final pct = summary.completionPercent;
    final isFuture = summary.isoDate.compareTo(todayIso) > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DayFlowCard(
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: state.selectedDate,
              firstDate: DateTime(2020, 1, 1),
              lastDate: DateTime(2030, 12, 31),
            );
            if (picked != null) {
              await ref.read(monitoringProvider.notifier).selectDate(picked);
            }
          },
          child: Row(
            children: [
              const Icon(Icons.calendar_today_rounded),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  DateFormat('EEEE, d MMMM yyyy').format(state.selectedDate),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
        const SizedBox(height: 14),
        DayFlowCard(
          isFeature: true,
          child: Row(
            children: [
              ProgressRing(
                progress: pct == null ? 0 : pct / 100,
                centerText: pct == null ? '—' : '${pct.round()}%',
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pct == null
                          ? AppStrings.noEligibleTasks
                          : '${pct.round()}% Completed',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 12,
                      runSpacing: 6,
                      children: [
                        Text(
                          'Completed: ${summary.completedCount}',
                          style: Theme.of(context)
                              .textTheme
                              .labelMedium
                              ?.copyWith(color: colors.completed),
                        ),
                        Text(
                          'Pending: ${summary.pendingCount}',
                          style: Theme.of(context)
                              .textTheme
                              .labelMedium
                              ?.copyWith(color: colors.pending),
                        ),
                        Text(
                          'Skipped: ${summary.skippedCount}',
                          style: Theme.of(context)
                              .textTheme
                              .labelMedium
                              ?.copyWith(color: colors.skipped),
                        ),
                        Text(
                          'Missed: ${summary.missedCount}',
                          style: Theme.of(context)
                              .textTheme
                              .labelMedium
                              ?.copyWith(color: colors.missed),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Tasks on ${summary.isoDate}',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 10),
        if (state.dailyOccurrences.isEmpty)
          const DayFlowEmptyState(
            icon: Icons.event_available_rounded,
            title: 'No occurrences on this day',
            subtitle: 'Select another date or create a schedule.',
          )
        else
          ...state.dailyOccurrences.map(
            (occ) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: OccurrenceCard(
                occurrence: occ,
                isFutureDate: isFuture,
                onTap: () => showOccurrenceDetailSheet(
                  context: context,
                  occurrence: occ,
                  isFutureDate: isFuture,
                  onMarkCompleted: (allow) async {
                    await ref
                        .read(homeDashboardProvider.notifier)
                        .markCompleted(occ, allowLockedPastEdit: allow);
                    ref.invalidate(monitoringProvider);
                  },
                  onMarkSkipped: (r, allow) async {
                    await ref.read(homeDashboardProvider.notifier).markSkipped(
                          occ,
                          reason: r,
                          allowLockedPastEdit: allow,
                        );
                    ref.invalidate(monitoringProvider);
                  },
                  onViewScheduleDetails: () =>
                      context.push('/schedule/details/${occ.scheduleId}'),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _WeeklySection extends ConsumerWidget {
  const _WeeklySection({required this.state});

  final MonitoringState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pct = state.weeklyCompletionPercent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DayFlowCard(
          isFeature: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Weekly Completion',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                pct == null
                    ? AppStrings.noEligibleTasks
                    : '${pct.round()}% pooled completion rate',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              WeeklyBarChart(
                summaries: state.weeklySummaries,
                onTapDay: (summary) {
                  ref
                      .read(monitoringProvider.notifier)
                      .selectDate(DateTimeUtils.parseIsoDate(summary.isoDate));
                  ref
                      .read(monitoringProvider.notifier)
                      .setPeriod(MonitoringPeriod.daily);
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MonthlySection extends ConsumerWidget {
  const _MonthlySection({
    required this.state,
    required this.todayIso,
  });

  final MonitoringState state;
  final String todayIso;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pct = state.monthlyCompletionPercent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DayFlowCard(
          isFeature: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                DateFormat('MMMM yyyy').format(state.selectedDate),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 18,
                runSpacing: 8,
                children: [
                  Text(
                    'Completion: ${pct == null ? AppStrings.noEligibleTasks : "${pct.round()}%"}',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  Text(
                    'Active days: ${state.monthlyActiveDays}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  Text(
                    'Completed: ${state.monthlyCompleted}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  Text(
                    'Missed: ${state.monthlyMissed}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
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
                      AppStrings.completionCalendar,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.push('/monitoring/calendar'),
                    child: const Text('Expand'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              CompletionHeatmapGrid(
                summaries: state.monthlySummaries,
                todayIso: todayIso,
                levelForSummary: state.levelForSummary,
                onTapDay: (summary) {
                  ref
                      .read(monitoringProvider.notifier)
                      .selectDate(DateTimeUtils.parseIsoDate(summary.isoDate));
                  ref
                      .read(monitoringProvider.notifier)
                      .setPeriod(MonitoringPeriod.daily);
                },
              ),
              const SizedBox(height: 12),
              const CompletionLegend(),
            ],
          ),
        ),
        const SizedBox(height: 16),
        DayFlowCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Daily Trend',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              MonthlyTrendLineChart(summaries: state.monthlySummaries),
            ],
          ),
        ),
      ],
    );
  }
}

class CompletionHeatmapGrid extends StatelessWidget {
  const CompletionHeatmapGrid({
    super.key,
    required this.summaries,
    required this.todayIso,
    required this.levelForSummary,
    required this.onTapDay,
  });

  final List<DailyProgressSummary> summaries;
  final String todayIso;
  final DayCompletionLevel Function(DailyProgressSummary, String) levelForSummary;
  final ValueChanged<DailyProgressSummary> onTapDay;

  @override
  Widget build(BuildContext context) {
    final colors = context.dayFlowColors;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        mainAxisSpacing: 6,
        crossAxisSpacing: 6,
        childAspectRatio: 1,
      ),
      itemCount: summaries.length,
      itemBuilder: (context, index) {
        final s = summaries[index];
        final dayNum = index + 1;
        final level = levelForSummary(s, todayIso);
        final (Color bg, IconData icon) = switch (level) {
          DayCompletionLevel.high => (colors.completed, Icons.check_rounded),
          DayCompletionLevel.partial => (colors.accent, Icons.remove_rounded),
          DayCompletionLevel.lowOrMissed => (
              colors.missed,
              Icons.close_rounded,
            ),
          DayCompletionLevel.noneOrFuture => (
              colors.border,
              Icons.horizontal_rule_rounded,
            ),
        };

        return Semantics(
          label: '${s.isoDate}, ${level.name}',
          button: true,
          child: InkWell(
            onTap: () => onTapDay(s),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              decoration: BoxDecoration(
                color: bg.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: bg),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '$dayNum',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: colors.primaryText,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  Icon(icon, size: 12, color: bg),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class CompletionLegend extends StatelessWidget {
  const CompletionLegend({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.dayFlowColors;
    return Wrap(
      spacing: 12,
      runSpacing: 6,
      children: [
        _LegendItem(
          color: colors.completed,
          icon: Icons.check_rounded,
          label: AppStrings.legendHigh,
        ),
        _LegendItem(
          color: colors.accent,
          icon: Icons.remove_rounded,
          label: AppStrings.legendPartial,
        ),
        _LegendItem(
          color: colors.missed,
          icon: Icons.close_rounded,
          label: AppStrings.legendLow,
        ),
        _LegendItem(
          color: colors.border,
          icon: Icons.horizontal_rule_rounded,
          label: AppStrings.legendNone,
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.color,
    required this.icon,
    required this.label,
  });

  final Color color;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}
