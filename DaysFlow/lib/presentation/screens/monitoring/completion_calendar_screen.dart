import 'package:daysflow/core/l10n/app_strings.dart';
import 'package:daysflow/core/time/date_time_utils.dart';
import 'package:daysflow/core/widgets/dayflow_card.dart';
import 'package:daysflow/core/widgets/state_views.dart';
import 'package:daysflow/presentation/providers/app_providers.dart';
import 'package:daysflow/presentation/screens/monitoring/monitoring_screen.dart';
import 'package:daysflow/presentation/viewmodels/monitoring_viewmodel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class CompletionCalendarScreen extends ConsumerWidget {
  const CompletionCalendarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final monitoringAsync = ref.watch(monitoringProvider);
    final todayIso = DateTimeUtils.toIsoDate(ref.watch(clockProvider).now());

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.completionCalendar)),
      body: SafeArea(
        child: monitoringAsync.when(
          loading: () => const DayFlowLoadingView(),
          error: (err, _) => DayFlowErrorView(
            message: err.toString(),
            onRetry: () => ref.invalidate(monitoringProvider),
          ),
          data: (state) {
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  DateFormat('MMMM yyyy').format(state.selectedDate),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                DayFlowCard(
                  child: Column(
                    children: [
                      CompletionHeatmapGrid(
                        summaries: state.monthlySummaries,
                        todayIso: todayIso,
                        levelForSummary: state.levelForSummary,
                        onTapDay: (summary) {
                          ref.read(monitoringProvider.notifier).selectDate(
                                DateTimeUtils.parseIsoDate(summary.isoDate),
                              );
                          ref
                              .read(monitoringProvider.notifier)
                              .setPeriod(MonitoringPeriod.daily);
                          context.pop();
                        },
                      ),
                      const SizedBox(height: 14),
                      const CompletionLegend(),
                    ],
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
