import 'package:daysflow/core/constants/app_constants.dart';
import 'package:daysflow/core/l10n/app_strings.dart';
import 'package:daysflow/core/theme/app_colors.dart';
import 'package:daysflow/core/time/date_time_utils.dart';
import 'package:daysflow/core/widgets/dayflow_button.dart';
import 'package:daysflow/core/widgets/dayflow_card.dart';
import 'package:daysflow/core/widgets/dayflow_text_field.dart';
import 'package:daysflow/domain/entities/recurrence_rule.dart';
import 'package:daysflow/domain/entities/schedule.dart';
import 'package:daysflow/domain/entities/task_category.dart';
import 'package:daysflow/domain/repositories/schedule_repository.dart';
import 'package:daysflow/domain/usecases/generate_occurrences_usecase.dart';
import 'package:daysflow/presentation/providers/app_providers.dart';
import 'package:daysflow/presentation/viewmodels/schedule_viewmodel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class CreateEditScheduleScreen extends ConsumerStatefulWidget {
  const CreateEditScheduleScreen({super.key, this.scheduleId});

  final String? scheduleId;

  bool get isEditing => scheduleId != null;

  @override
  ConsumerState<CreateEditScheduleScreen> createState() =>
      _CreateEditScheduleScreenState();
}

class _CreateEditScheduleScreenState
    extends ConsumerState<CreateEditScheduleScreen> {
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _notesController = TextEditingController();
  final _customDurationController = TextEditingController(text: '45');

  String _categoryId = TaskCategory.personal.id;
  TimeOfDay _startTime = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 9, minute: 0);
  late DateTime _startDate;
  int _durationDays = 30;
  bool _isCustomDuration = false;
  RecurrenceType _recurrenceType = RecurrenceType.everyDay;
  Set<int> _selectedWeekdays = {1, 2, 3, 4, 5};
  int _customIntervalDays = 2;
  bool _reminderEnabled = true;
  int _reminderMinutes = AppConstants.defaultReminderMinutes;

  bool _isDirty = false;
  bool _isSaving = false;
  bool _loadedExisting = false;
  Schedule? _existingSchedule;
  ScheduleValidationResult _validation = const ScheduleValidationResult();

  @override
  void initState() {
    super.initState();
    _startDate = DateTimeUtils.dateOnly(ref.read(clockProvider).now());
    if (widget.isEditing) {
      _loadExisting();
    }
  }

  Future<void> _loadExisting() async {
    final s = await ref
        .read(scheduleRepositoryProvider)
        .getScheduleById(widget.scheduleId!);
    if (s == null || !mounted) return;
    setState(() {
      _existingSchedule = s;
      _titleController.text = s.title;
      _descController.text = s.description ?? '';
      _categoryId = s.categoryId;
      _startTime = TimeOfDay(
        hour: s.startTimeMinutes ~/ 60,
        minute: s.startTimeMinutes % 60,
      );
      _endTime = TimeOfDay(
        hour: s.endTimeMinutes ~/ 60,
        minute: s.endTimeMinutes % 60,
      );
      _startDate = DateTimeUtils.parseIsoDate(s.startDate);
      _durationDays = s.durationDays;
      _isCustomDuration = !AppConstants.durationPresetsDays.contains(
        s.durationDays,
      );
      if (_isCustomDuration) {
        _customDurationController.text = '${s.durationDays}';
      }
      _recurrenceType = s.recurrenceRule.type;
      if (s.recurrenceRule.selectedWeekdays.isNotEmpty) {
        _selectedWeekdays = Set<int>.from(s.recurrenceRule.selectedWeekdays);
      }
      _customIntervalDays = s.recurrenceRule.intervalDays;
      _reminderEnabled = s.reminderEnabled;
      _reminderMinutes = s.reminderMinutes;
      _loadedExisting = true;
      _isDirty = false;
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _notesController.dispose();
    _customDurationController.dispose();
    super.dispose();
  }

  int get _effectiveDurationDays {
    if (!_isCustomDuration) return _durationDays;
    return int.tryParse(_customDurationController.text.trim()) ?? 0;
  }

  int _toMinutes(TimeOfDay t) => t.hour * 60 + t.minute;

  RecurrenceRule get _currentRule => RecurrenceRule(
    type: _recurrenceType,
    selectedWeekdays: _selectedWeekdays,
    intervalDays: _customIntervalDays,
  );

  ScheduleDraft _buildDraft() {
    return ScheduleDraft(
      title: _titleController.text,
      description: _descController.text,
      categoryId: _categoryId,
      startDate: _startDate,
      startTimeMinutes: _toMinutes(_startTime),
      endTimeMinutes: _toMinutes(_endTime),
      durationDays: _effectiveDurationDays,
      recurrenceRule: _currentRule,
      reminderEnabled: _reminderEnabled,
      reminderMinutes: _reminderMinutes,
      notes: _notesController.text,
      isEditing: widget.isEditing,
    );
  }

  bool _validate() {
    final result = ref
        .read(generateOccurrencesUseCaseProvider)
        .validate(_buildDraft());
    setState(() => _validation = result);
    return result.isValid;
  }

  Future<void> _save() async {
    if (_isSaving) return;
    if (!_validate()) return;

    EditScope scope = EditScope.thisAndFuture;
    if (widget.isEditing) {
      final chosen = await showDialog<EditScope>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Apply changes to'),
          content: const Text(
            'Past occurrences are never altered. Choose how future occurrences should be updated:',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text(AppStrings.cancel),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.of(ctx).pop(EditScope.allFutureFromToday),
              child: const Text('All future from today'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(EditScope.thisAndFuture),
              child: const Text('This and future'),
            ),
          ],
        ),
      );
      if (chosen == null || !mounted) return;
      scope = chosen;
    }

    setState(() => _isSaving = true);
    try {
      final now = ref.read(clockProvider).now();
      final generator = ref.read(generateOccurrencesUseCaseProvider);
      final preview = generator.computePreview(
        startDate: _startDate,
        durationDays: _effectiveDurationDays,
        rule: _currentRule,
      );

      final id = _existingSchedule?.id ?? 'sch_${now.microsecondsSinceEpoch}';
      final title = _titleController.text.trim();
      final desc = _descController.text.trim();

      final schedule = Schedule(
        id: id,
        title: title,
        description: desc.isEmpty ? null : desc,
        categoryId: _categoryId,
        startDate: DateTimeUtils.toIsoDate(_startDate),
        endDate: DateTimeUtils.toIsoDate(preview.endDate),
        startTimeMinutes: _toMinutes(_startTime),
        endTimeMinutes: _toMinutes(_endTime),
        recurrenceRule: _currentRule,
        durationDays: _effectiveDurationDays,
        reminderEnabled: _reminderEnabled,
        reminderMinutes: _reminderMinutes,
        status: _existingSchedule?.status ?? ScheduleStatus.active,
        createdAt: _existingSchedule?.createdAt ?? now,
        updatedAt: now,
      );

      final notes = _notesController.text.trim();
      if (widget.isEditing) {
        final existingOccs = await ref
            .read(scheduleRepositoryProvider)
            .getOccurrencesForSchedule(id);
        final replacements = ref
            .read(manageScheduleLifecycleUseCaseProvider)
            .buildReplacementOccurrencesForEdit(
              updatedSchedule: schedule,
              scope: scope,
              existingOccurrences: existingOccs,
            );
        await ref
            .read(scheduleProvider.notifier)
            .updateSchedule(
              schedule,
              scope: scope,
              replacementFutureOccurrences: replacements,
            );
      } else {
        final occurrences = generator.generateOccurrences(
          schedule: schedule,
          initialNotes: notes.isEmpty ? null : notes,
        );
        await ref
            .read(scheduleProvider.notifier)
            .createSchedule(schedule, occurrences);
        // Make a future-dated task visible immediately after returning to the
        // timeline instead of leaving the user on today's empty list.
        await ref.read(scheduleProvider.notifier).selectDate(_startDate);
      }

      if (mounted) context.pop();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save the schedule. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<bool> _confirmDiscard() async {
    if (!_isDirty) return true;
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(AppStrings.discardChangesTitle),
        content: const Text(AppStrings.discardChangesBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(AppStrings.discard),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.dayFlowColors;
    final allSchedules =
        ref.watch(scheduleProvider).valueOrNull?.allSchedules ?? const [];
    final generator = ref.watch(generateOccurrencesUseCaseProvider);
    final preview = generator.computePreview(
      startDate: _startDate,
      durationDays: _effectiveDurationDays,
      rule: _currentRule,
    );
    final conflicts = ref
        .watch(detectScheduleConflictsUseCaseProvider)
        .detect(
          title: _titleController.text,
          startTimeMinutes: _toMinutes(_startTime),
          endTimeMinutes: _toMinutes(_endTime),
          startDate: _startDate,
          endDate: preview.endDate,
          recurrenceRule: _currentRule,
          existingSchedules: allSchedules,
          excludingScheduleId: _existingSchedule?.id,
        );

    return PopScope(
      canPop: !_isDirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final discard = await _confirmDiscard();
        if (discard && context.mounted) {
          context.pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.isEditing
                ? AppStrings.editSchedule
                : AppStrings.createSchedule,
          ),
        ),
        body: SafeArea(
          child: widget.isEditing && !_loadedExisting
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                  children: [
                    if (conflicts.hasExactDuplicate)
                      _WarningBanner(
                        color: colors.pending,
                        text: 'A schedule with the same title, time, and repeat pattern already exists.',
                      )
                    else if (conflicts.hasOverlap)
                      _WarningBanner(
                        color: colors.pending,
                        text: 'This time window overlaps with another active schedule.',
                      ),
                    DayFlowTextField(
                      controller: _titleController,
                      label: AppStrings.taskTitleLabel,
                      hint: AppStrings.taskTitleHint,
                      maxLength: AppConstants.maxTitleLength,
                      errorText: _validation.titleError,
                      onChanged: (_) => setState(() => _isDirty = true),
                    ),
                    const SizedBox(height: 14),
                    DayFlowTextField(
                      controller: _descController,
                      label: AppStrings.descriptionLabel,
                      hint: AppStrings.descriptionHint,
                      maxLength: AppConstants.maxDescriptionLength,
                      maxLines: 2,
                      errorText: _validation.descriptionError,
                      onChanged: (_) => setState(() => _isDirty = true),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      AppStrings.categoryLabel,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: TaskCategory.builtIn.map((cat) {
                        return ChoiceChip(
                          label: Text(cat.name),
                          selected: _categoryId == cat.id,
                          onSelected: (_) => setState(() {
                            _categoryId = cat.id;
                            _isDirty = true;
                          }),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _PickerTile(
                            label: AppStrings.startTimeLabel,
                            value: _startTime.format(context),
                            onTap: () async {
                              final picked = await showTimePicker(
                                context: context,
                                initialTime: _startTime,
                              );
                              if (picked != null) {
                                setState(() {
                                  _startTime = picked;
                                  _isDirty = true;
                                });
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _PickerTile(
                            label: AppStrings.endTimeLabel,
                            value: _endTime.format(context),
                            onTap: () async {
                              final picked = await showTimePicker(
                                context: context,
                                initialTime: _endTime,
                              );
                              if (picked != null) {
                                setState(() {
                                  _endTime = picked;
                                  _isDirty = true;
                                });
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    if (_validation.timeError != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        _validation.timeError!,
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(color: colors.missed),
                      ),
                    ],
                    const SizedBox(height: 16),
                    _PickerTile(
                      label: AppStrings.startDateLabel,
                      value: DateTimeUtils.toIsoDate(_startDate),
                      onTap: () async {
                        final today = DateTimeUtils.dateOnly(
                          ref.read(clockProvider).now(),
                        );
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _startDate,
                          firstDate: widget.isEditing
                              ? DateTime(2020, 1, 1)
                              : today,
                          lastDate: DateTime(2030, 12, 31),
                        );
                        if (picked != null) {
                          setState(() {
                            _startDate = picked;
                            _isDirty = true;
                          });
                        }
                      },
                    ),
                    if (_validation.startDateError != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        _validation.startDateError!,
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(color: colors.missed),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Text(
                      AppStrings.durationLabel,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ...AppConstants.durationPresetsDays.map(
                          (days) => ChoiceChip(
                            label: Text('$days days'),
                            selected:
                                !_isCustomDuration && _durationDays == days,
                            onSelected: (_) => setState(() {
                              _isCustomDuration = false;
                              _durationDays = days;
                              _isDirty = true;
                            }),
                          ),
                        ),
                        ChoiceChip(
                          label: const Text('Custom'),
                          selected: _isCustomDuration,
                          onSelected: (_) => setState(() {
                            _isCustomDuration = true;
                            _isDirty = true;
                          }),
                        ),
                      ],
                    ),
                    if (_isCustomDuration) ...[
                      const SizedBox(height: 10),
                      DayFlowTextField(
                        controller: _customDurationController,
                        label: 'Custom days (1 to 365)',
                        errorText: _validation.durationError,
                        onChanged: (_) => setState(() => _isDirty = true),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Text(
                      AppStrings.repeatLabel,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('Every day'),
                          selected: _recurrenceType == RecurrenceType.everyDay,
                          onSelected: (_) => setState(() {
                            _recurrenceType = RecurrenceType.everyDay;
                            _isDirty = true;
                          }),
                        ),
                        ChoiceChip(
                          label: const Text('Weekdays'),
                          selected: _recurrenceType == RecurrenceType.weekdays,
                          onSelected: (_) => setState(() {
                            _recurrenceType = RecurrenceType.weekdays;
                            _isDirty = true;
                          }),
                        ),
                        ChoiceChip(
                          label: const Text('Weekends'),
                          selected: _recurrenceType == RecurrenceType.weekends,
                          onSelected: (_) => setState(() {
                            _recurrenceType = RecurrenceType.weekends;
                            _isDirty = true;
                          }),
                        ),
                        ChoiceChip(
                          label: const Text('Every N days'),
                          selected:
                              _recurrenceType == RecurrenceType.customInterval,
                          onSelected: (_) => setState(() {
                            _recurrenceType = RecurrenceType.customInterval;
                            _isDirty = true;
                          }),
                        ),
                      ],
                    ),
                    if (_recurrenceType == RecurrenceType.weekdays) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        children:
                            const [
                              (1, 'M'),
                              (2, 'T'),
                              (3, 'W'),
                              (4, 'T'),
                              (5, 'F'),
                              (6, 'S'),
                              (7, 'S'),
                            ].map((pair) {
                              final selected = _selectedWeekdays.contains(
                                pair.$1,
                              );
                              return FilterChip(
                                label: Text(pair.$2),
                                selected: selected,
                                onSelected: (v) => setState(() {
                                  if (v) {
                                    _selectedWeekdays.add(pair.$1);
                                  } else {
                                    _selectedWeekdays.remove(pair.$1);
                                  }
                                  _isDirty = true;
                                }),
                              );
                            }).toList(),
                      ),
                    ],
                    if (_recurrenceType == RecurrenceType.customInterval) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Text('Every $_customIntervalDays days'),
                          Expanded(
                            child: Slider(
                              min: AppConstants.minCustomIntervalDays
                                  .toDouble(),
                              max: AppConstants.maxCustomIntervalDays
                                  .toDouble(),
                              divisions: 28,
                              value: _customIntervalDays.toDouble(),
                              onChanged: (v) => setState(() {
                                _customIntervalDays = v.round();
                                _isDirty = true;
                              }),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (_validation.recurrenceError != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        _validation.recurrenceError!,
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(color: colors.missed),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Text(
                      AppStrings.reminderLabel,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('Off'),
                          selected: !_reminderEnabled,
                          onSelected: (_) => setState(() {
                            _reminderEnabled = false;
                            _isDirty = true;
                          }),
                        ),
                        ...AppConstants.reminderMinuteOptions.map((mins) {
                          final label = mins == 0
                              ? 'At start'
                              : '$mins min before';
                          return ChoiceChip(
                            label: Text(label),
                            selected:
                                _reminderEnabled && _reminderMinutes == mins,
                            onSelected: (_) => setState(() {
                              _reminderEnabled = true;
                              _reminderMinutes = mins;
                              _isDirty = true;
                            }),
                          );
                        }),
                      ],
                    ),
                    const SizedBox(height: 16),
                    DayFlowTextField(
                      controller: _notesController,
                      label: AppStrings.notesLabel,
                      maxLength: AppConstants.maxNotesLength,
                      maxLines: 2,
                      errorText: _validation.notesError,
                      onChanged: (_) => setState(() => _isDirty = true),
                    ),
                    const SizedBox(height: 18),
                    DayFlowCard(
                      isFeature: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppStrings.previewLabel,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Ends on ${DateTimeUtils.toIsoDate(preview.endDate)} • ${preview.occurrenceCount} occurrences will be generated',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    DayFlowPrimaryButton(
                      label: AppStrings.save,
                      onPressed: _isSaving ? null : _save,
                      isLoading: _isSaving,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return DayFlowCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.labelSmall),
                const SizedBox(height: 4),
                Text(value, style: Theme.of(context).textTheme.titleSmall),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    );
  }
}

class _WarningBanner extends StatelessWidget {
  const _WarningBanner({required this.color, required this.text});

  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: context.dayFlowColors.primaryText),
            ),
          ),
        ],
      ),
    );
  }
}
