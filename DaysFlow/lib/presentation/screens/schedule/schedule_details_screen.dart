import 'package:daysflow/core/l10n/app_strings.dart';
import 'package:daysflow/core/theme/app_colors.dart';
import 'package:daysflow/core/time/date_time_utils.dart';
import 'package:daysflow/core/widgets/dayflow_button.dart';
import 'package:daysflow/core/widgets/dayflow_card.dart';
import 'package:daysflow/core/widgets/state_views.dart';
import 'package:daysflow/core/widgets/status_chip.dart';
import 'package:daysflow/domain/entities/schedule.dart';
import 'package:daysflow/domain/entities/task_category.dart';
import 'package:daysflow/domain/entities/task_occurrence.dart';
import 'package:daysflow/domain/repositories/schedule_repository.dart';
import 'package:daysflow/presentation/providers/app_providers.dart';
import 'package:daysflow/presentation/viewmodels/schedule_viewmodel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class ScheduleDetailsScreen extends ConsumerWidget {
  const ScheduleDetailsScreen({
    super.key,
    required this.scheduleId,
  });

  final String scheduleId;

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    var selectedScope = DeleteScope.keepHistory;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text(AppStrings.deleteSchedule),
          content: RadioGroup<DeleteScope>(
            groupValue: selectedScope,
            onChanged: (v) {
              if (v != null) setState(() => selectedScope = v);
            },
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RadioListTile<DeleteScope>(
                  value: DeleteScope.keepHistory,
                  title: Text(AppStrings.deleteKeepHistory),
                ),
                RadioListTile<DeleteScope>(
                  value: DeleteScope.deleteHistory,
                  title: Text(AppStrings.deleteAllHistory),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text(AppStrings.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text(AppStrings.delete),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !context.mounted) return;

    if (selectedScope == DeleteScope.deleteHistory) {
      final secondConfirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Permanently delete history?'),
          content: const Text(
            'This will remove all past and future occurrences for this schedule and cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text(AppStrings.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Delete Everything'),
            ),
          ],
        ),
      );
      if (secondConfirm != true || !context.mounted) return;
    }

    await ref
        .read(scheduleProvider.notifier)
        .deleteSchedule(scheduleId, scope: selectedScope);
    if (context.mounted) context.pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.dayFlowColors;
    final schRepo = ref.watch(scheduleRepositoryProvider);

    return FutureBuilder<(Schedule?, List<TaskOccurrence>)>(
      future: Future.wait([
        schRepo.getScheduleById(scheduleId),
        schRepo.getOccurrencesForSchedule(scheduleId),
      ]).then((res) => (res[0] as Schedule?, res[1] as List<TaskOccurrence>)),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: DayFlowLoadingView());
        }
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text(AppStrings.scheduleDetails)),
            body: DayFlowErrorView(
              message: snapshot.error.toString(),
              onRetry: () => ref.invalidate(scheduleProvider),
            ),
          );
        }

        final schedule = snapshot.data?.$1;
        final occurrences = snapshot.data?.$2 ?? const [];
        if (schedule == null) {
          return Scaffold(
            appBar: AppBar(title: const Text(AppStrings.scheduleDetails)),
            body: const DayFlowEmptyState(
              icon: Icons.search_off_rounded,
              title: 'Schedule not found',
              subtitle: 'This schedule may have been deleted.',
            ),
          );
        }

        final cat = TaskCategory.byId(schedule.categoryId);
        final completed = occurrences
            .where((o) => o.status == OccurrenceStatus.completed)
            .length;
        final skipped = occurrences
            .where((o) => o.status == OccurrenceStatus.skipped)
            .length;
        final missed = occurrences
            .where((o) => o.status == OccurrenceStatus.missed)
            .length;
        final pending = occurrences
            .where((o) => o.status == OccurrenceStatus.pending)
            .length;
        final denom = completed + missed;
        final rateText = denom == 0
            ? AppStrings.noEligibleTasks
            : '${((completed / denom) * 100).round()}%';

        final todayIso =
            DateTimeUtils.toIsoDate(ref.read(clockProvider).now());
        final upcoming = occurrences
            .where(
              (o) =>
                  o.occurrenceDate.compareTo(todayIso) >= 0 &&
                  o.status == OccurrenceStatus.pending,
            )
            .toList()
          ..sort((a, b) => a.occurrenceDate.compareTo(b.occurrenceDate));

        return Scaffold(
          appBar: AppBar(
            title: const Text(AppStrings.scheduleDetails),
            actions: [
              if (schedule.status != ScheduleStatus.ended)
                IconButton(
                  tooltip: AppStrings.editSchedule,
                  onPressed: () =>
                      context.push('/schedule/edit/${schedule.id}'),
                  icon: const Icon(Icons.edit_outlined),
                ),
            ],
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                DayFlowCard(
                  isFeature: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: cat.color.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(cat.icon, color: cat.color),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  schedule.title,
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                                Text(
                                  cat.name,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                          Chip(
                            label: Text(
                              schedule.status.name.toUpperCase(),
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ),
                        ],
                      ),
                      if (schedule.description != null &&
                          schedule.description!.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(
                          schedule.description!,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                      const SizedBox(height: 12),
                      Text(
                        '${schedule.startDate} → ${schedule.endDate} (${schedule.durationDays} days)',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${DateTimeUtils.formatTimeRange(schedule.startTimeMinutes, schedule.endTimeMinutes)} • ${schedule.recurrenceRule.displayLabel}',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                DayFlowCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Completion Statistics ($rateText)',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _CountCol('Completed', completed, colors.completed),
                          _CountCol('Pending', pending, colors.pending),
                          _CountCol('Skipped', skipped, colors.skipped),
                          _CountCol('Missed', missed, colors.missed),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (schedule.status == ScheduleStatus.active) ...[
                  Row(
                    children: [
                      Expanded(
                        child: DayFlowSecondaryButton(
                          label: AppStrings.pauseSchedule,
                          icon: Icons.pause_rounded,
                          onPressed: () async {
                            await ref
                                .read(scheduleProvider.notifier)
                                .pauseSchedule(schedule.id);
                            if (context.mounted) context.pop();
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DayFlowSecondaryButton(
                          label: AppStrings.endSchedule,
                          icon: Icons.stop_rounded,
                          onPressed: () async {
                            await ref
                                .read(scheduleProvider.notifier)
                                .endSchedule(schedule.id);
                            if (context.mounted) context.pop();
                          },
                        ),
                      ),
                    ],
                  ),
                ] else if (schedule.status == ScheduleStatus.paused) ...[
                  DayFlowPrimaryButton(
                    label: AppStrings.resumeSchedule,
                    icon: Icons.play_arrow_rounded,
                    onPressed: () async {
                      await ref
                          .read(scheduleProvider.notifier)
                          .resumeSchedule(schedule.id);
                      if (context.mounted) context.pop();
                    },
                  ),
                ],
                const SizedBox(height: 10),
                DayFlowSecondaryButton(
                  label: AppStrings.deleteSchedule,
                  icon: Icons.delete_outline_rounded,
                  onPressed: () => _confirmDelete(context, ref),
                ),
                const SizedBox(height: 20),
                Text(
                  'Upcoming Occurrences (${upcoming.length})',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                if (upcoming.isEmpty)
                  Text(
                    'No upcoming pending occurrences.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  )
                else
                  ...upcoming.take(5).map(
                        (o) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: DayFlowCard(
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    o.occurrenceDate,
                                    style:
                                        Theme.of(context).textTheme.titleSmall,
                                  ),
                                ),
                                StatusChip(status: o.status, compact: true),
                              ],
                            ),
                          ),
                        ),
                      ),
                const SizedBox(height: 20),
                Text(
                  'Recent History',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                ...occurrences.take(10).map(
                      (o) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: DayFlowCard(
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  o.occurrenceDate,
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                              ),
                              StatusChip(
                                status: o.status,
                                isLate: o.isLate,
                                compact: true,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CountCol extends StatelessWidget {
  const _CountCol(this.label, this.value, this.color);

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '$value',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(color: color),
        ),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}
