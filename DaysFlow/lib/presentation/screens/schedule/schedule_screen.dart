import 'package:daysflow/core/constants/app_constants.dart';
import 'package:daysflow/core/l10n/app_strings.dart';
import 'package:daysflow/core/theme/app_colors.dart';
import 'package:daysflow/core/time/date_time_utils.dart';
import 'package:daysflow/core/widgets/dayflow_card.dart';
import 'package:daysflow/core/widgets/state_views.dart';
import 'package:daysflow/domain/entities/schedule.dart';
import 'package:daysflow/domain/entities/task_category.dart';
import 'package:daysflow/domain/entities/task_occurrence.dart';
import 'package:daysflow/presentation/providers/app_providers.dart';
import 'package:daysflow/presentation/viewmodels/home_viewmodel.dart';
import 'package:daysflow/presentation/viewmodels/schedule_viewmodel.dart';
import 'package:daysflow/presentation/widgets/occurrence_card.dart';
import 'package:daysflow/presentation/widgets/occurrence_detail_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class ScheduleScreen extends ConsumerStatefulWidget {
  const ScheduleScreen({super.key});

  @override
  ConsumerState<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends ConsumerState<ScheduleScreen> {
  bool _showTemplates = false;

  Future<void> _pickDate(DateTime current) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime(2030, 12, 31),
    );
    if (picked != null) {
      await ref.read(scheduleProvider.notifier).selectDate(picked);
    }
  }

  Future<void> _completeOccurrence(
    TaskOccurrence occ, {
    bool allowPastEdit = false,
  }) async {
    await ref.read(homeDashboardProvider.notifier).markCompleted(
          occ,
          allowLockedPastEdit: allowPastEdit,
        );
    ref.invalidate(scheduleProvider);
  }

  Future<void> _skipOccurrence(
    TaskOccurrence occ,
    String? reason, {
    bool allowPastEdit = false,
  }) async {
    await ref.read(homeDashboardProvider.notifier).markSkipped(
          occ,
          reason: reason,
          allowLockedPastEdit: allowPastEdit,
        );
    ref.invalidate(scheduleProvider);
  }

  @override
  Widget build(BuildContext context) {
    final scheduleAsync = ref.watch(scheduleProvider);
    final clock = ref.watch(clockProvider);
    final todayIso = DateTimeUtils.toIsoDate(clock.now());
    final colors = context.dayFlowColors;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.scheduleTitle),
        actions: [
          TextButton.icon(
            onPressed: () => setState(() => _showTemplates = !_showTemplates),
            icon: Icon(
              _showTemplates ? Icons.view_day_rounded : Icons.list_alt_rounded,
            ),
            label: Text(_showTemplates ? 'Timeline' : 'Routines'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/schedule/create'),
        icon: const Icon(Icons.add_rounded),
        label: const Text(AppStrings.createSchedule),
      ),
      body: SafeArea(
        child: scheduleAsync.when(
          loading: () => const DayFlowLoadingView(),
          error: (err, _) => DayFlowErrorView(
            message: err.toString(),
            onRetry: () => ref.invalidate(scheduleProvider),
          ),
          data: (state) {
            return AnimatedSwitcher(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 220),
              child: _showTemplates
                  ? _TemplatesListView(
                      key: const ValueKey('templates'),
                      schedules: state.allSchedules,
                    )
                  : _TimelineBody(
                      key: const ValueKey('timeline'),
                      state: state,
                      todayIso: todayIso,
                      colors: colors,
                      onSelectDate: (d) =>
                          ref.read(scheduleProvider.notifier).selectDate(d),
                      onPickDate: () => _pickDate(state.selectedDate),
                      onSelectCategory: (id) => ref
                          .read(scheduleProvider.notifier)
                          .selectCategory(id),
                      onComplete: _completeOccurrence,
                      onSkip: _skipOccurrence,
                    ),
            );
          },
        ),
      ),
    );
  }
}

class _DateStrip extends StatelessWidget {
  const _DateStrip({
    required this.selectedDate,
    required this.onSelectDate,
    required this.onPickDate,
  });

  final DateTime selectedDate;
  final ValueChanged<DateTime> onSelectDate;
  final VoidCallback onPickDate;

  @override
  Widget build(BuildContext context) {
    final colors = context.dayFlowColors;
    final startOfStrip = DateTimeUtils.addDays(selectedDate, -3);
    final days = List.generate(7, (i) => DateTimeUtils.addDays(startOfStrip, i));

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                DateFormat('MMMM yyyy').format(selectedDate),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const Spacer(),
              IconButton(
                onPressed: onPickDate,
                tooltip: 'Choose date',
                icon: const Icon(Icons.calendar_month_rounded),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: days.map((d) {
              final isSelected =
                  DateTimeUtils.toIsoDate(d) ==
                  DateTimeUtils.toIsoDate(selectedDate);
              return Expanded(
                child: Semantics(
                  label: DateFormat('EEEE, MMM d').format(d),
                  selected: isSelected,
                  button: true,
                  child: InkWell(
                    onTap: () => onSelectDate(d),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      constraints: const BoxConstraints(
                        minHeight: AppConstants.minTouchTargetSize,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected ? colors.accent : colors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected ? colors.accent : colors.border,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            DateFormat('E').format(d).substring(0, 2),
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: isSelected
                                      ? Colors.white
                                      : colors.secondaryText,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${d.day}',
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(
                                  color: isSelected
                                      ? Colors.white
                                      : colors.primaryText,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _TimelineBody extends StatelessWidget {
  const _TimelineBody({
    super.key,
    required this.state,
    required this.todayIso,
    required this.colors,
    required this.onSelectDate,
    required this.onPickDate,
    required this.onSelectCategory,
    required this.onComplete,
    required this.onSkip,
  });

  final ScheduleState state;
  final String todayIso;
  final DayFlowColors colors;
  final ValueChanged<DateTime> onSelectDate;
  final VoidCallback onPickDate;
  final ValueChanged<String?> onSelectCategory;
  final Future<void> Function(TaskOccurrence occ, {bool allowPastEdit})
      onComplete;
  final Future<void> Function(
    TaskOccurrence occ,
    String? reason, {
    bool allowPastEdit,
  }) onSkip;

  @override
  Widget build(BuildContext context) {
    final selectedIso = DateTimeUtils.toIsoDate(state.selectedDate);
    final isFutureDate = selectedIso.compareTo(todayIso) > 0;
    final filtered = state.filteredOccurrences;

    return Column(
      children: [
        _DateStrip(
          selectedDate: state.selectedDate,
          onSelectDate: onSelectDate,
          onPickDate: onPickDate,
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  label: const Text(AppStrings.allCategories),
                  selected: state.selectedCategoryId == null,
                  onSelected: (_) => onSelectCategory(null),
                ),
              ),
              ...TaskCategory.builtIn.map(
                (cat) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(cat.name),
                    selected: state.selectedCategoryId == cat.id,
                    onSelected: (_) => onSelectCategory(cat.id),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: filtered.isEmpty
              ? DayFlowEmptyState(
                  icon: Icons.event_busy_rounded,
                  title: AppStrings.scheduleEmptyTitle,
                  subtitle: AppStrings.scheduleEmptySubtitle,
                  actionLabel: AppStrings.createSchedule,
                  onAction: () => context.push('/schedule/create'),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final occ = filtered[index];
                    return OccurrenceCard(
                      occurrence: occ,
                      isFutureDate: isFutureDate,
                      onTap: () => showOccurrenceDetailSheet(
                        context: context,
                        occurrence: occ,
                        isFutureDate: isFutureDate,
                        onMarkCompleted: (allow) =>
                            onComplete(occ, allowPastEdit: allow),
                        onMarkSkipped: (r, allow) =>
                            onSkip(occ, r, allowPastEdit: allow),
                        onViewScheduleDetails: () => context.push(
                          '/schedule/details/${occ.scheduleId}',
                        ),
                      ),
                      onLongPress: () => context.push(
                        '/schedule/details/${occ.scheduleId}',
                      ),
                      onQuickComplete: () => onComplete(occ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _TemplatesListView extends StatelessWidget {
  const _TemplatesListView({super.key, required this.schedules});

  final List<Schedule> schedules;

  @override
  Widget build(BuildContext context) {
    if (schedules.isEmpty) {
      return DayFlowEmptyState(
        icon: Icons.event_note_rounded,
        title: 'No schedules yet',
        subtitle: 'Create a routine to see it listed here.',
        actionLabel: AppStrings.createSchedule,
        onAction: () => context.push('/schedule/create'),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      itemCount: schedules.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final s = schedules[index];
        final cat = TaskCategory.byId(s.categoryId);
        return DayFlowCard(
          onTap: () => context.push('/schedule/details/${s.id}'),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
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
                      s.title,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${DateTimeUtils.formatTimeRange(s.startTimeMinutes, s.endTimeMinutes)} • ${s.durationDays}d • ${s.recurrenceRule.displayLabel}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              Chip(label: Text(s.status.name.toUpperCase())),
            ],
          ),
        );
      },
    );
  }
}
