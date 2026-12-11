import 'dart:async';

import 'package:daysflow/core/time/date_time_utils.dart';
import 'package:daysflow/domain/entities/schedule.dart';
import 'package:daysflow/domain/entities/task_occurrence.dart';
import 'package:daysflow/domain/repositories/schedule_repository.dart';
import 'package:daysflow/presentation/providers/app_providers.dart';
import 'package:daysflow/presentation/viewmodels/home_viewmodel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ScheduleState {
  const ScheduleState({
    required this.selectedDate,
    required this.selectedCategoryId,
    required this.occurrencesForDate,
    required this.allSchedules,
  });

  final DateTime selectedDate;
  final String? selectedCategoryId;
  final List<TaskOccurrence> occurrencesForDate;
  final List<Schedule> allSchedules;

  List<TaskOccurrence> get filteredOccurrences {
    if (selectedCategoryId == null) return occurrencesForDate;
    return occurrencesForDate
        .where((o) => o.categorySnapshotId == selectedCategoryId)
        .toList();
  }

  ScheduleState copyWith({
    DateTime? selectedDate,
    String? selectedCategoryId,
    bool clearCategoryFilter = false,
    List<TaskOccurrence>? occurrencesForDate,
    List<Schedule>? allSchedules,
  }) {
    return ScheduleState(
      selectedDate: selectedDate ?? this.selectedDate,
      selectedCategoryId: clearCategoryFilter
          ? null
          : (selectedCategoryId ?? this.selectedCategoryId),
      occurrencesForDate: occurrencesForDate ?? this.occurrencesForDate,
      allSchedules: allSchedules ?? this.allSchedules,
    );
  }
}

class ScheduleNotifier extends AsyncNotifier<ScheduleState> {
  DateTime? _selectedDate;
  String? _selectedCategoryId;

  @override
  Future<ScheduleState> build() async {
    return _loadCurrentState();
  }

  Future<ScheduleState> _loadCurrentState() async {
    final clock = ref.watch(clockProvider);
    final date = _selectedDate ?? DateTimeUtils.dateOnly(clock.now());
    _selectedDate = date;

    final occRepo = ref.watch(occurrenceRepositoryProvider);
    final schRepo = ref.watch(scheduleRepositoryProvider);

    final iso = DateTimeUtils.toIsoDate(date);
    final occurrences = await occRepo.getOccurrencesForDate(iso);
    final schedules = await schRepo.getAllSchedules();

    return ScheduleState(
      selectedDate: date,
      selectedCategoryId: _selectedCategoryId,
      occurrencesForDate: occurrences,
      allSchedules: schedules,
    );
  }

  Future<void> selectDate(DateTime date) async {
    _selectedDate = DateTimeUtils.dateOnly(date);
    state = AsyncData(await _loadCurrentState());
  }

  void selectCategory(String? categoryId) {
    _selectedCategoryId = categoryId;
    final current = state.valueOrNull;
    if (current != null) {
      state = AsyncData(
        current.copyWith(
          selectedCategoryId: categoryId,
          clearCategoryFilter: categoryId == null,
        ),
      );
    }
  }

  Future<void> createSchedule(
    Schedule schedule,
    List<TaskOccurrence> occurrences,
  ) async {
    await ref
        .read(scheduleRepositoryProvider)
        .createSchedule(schedule, occurrences);
    await _reloadAfterWrite();
    ref.invalidate(homeDashboardProvider);
    unawaited(_refreshRemindersInBackground());
  }

  Future<void> updateSchedule(
    Schedule schedule, {
    required EditScope scope,
    List<TaskOccurrence> replacementFutureOccurrences = const [],
  }) async {
    await ref
        .read(scheduleRepositoryProvider)
        .updateSchedule(
          schedule,
          scope: scope,
          replacementFutureOccurrences: replacementFutureOccurrences,
        );
    await _reloadAfterWrite();
    ref.invalidate(homeDashboardProvider);
    unawaited(_refreshRemindersInBackground());
  }

  Future<void> pauseSchedule(String scheduleId) async {
    final now = ref.read(clockProvider).now();
    await ref.read(scheduleRepositoryProvider).pauseSchedule(scheduleId, now);
    await _reloadAfterWrite();
    ref.invalidate(homeDashboardProvider);
    unawaited(_refreshRemindersInBackground());
  }

  Future<void> resumeSchedule(String scheduleId) async {
    final repo = ref.read(scheduleRepositoryProvider);
    final schedule = await repo.getScheduleById(scheduleId);
    if (schedule == null) return;
    final existing = await repo.getOccurrencesForSchedule(scheduleId);
    final resumedOccurrences = ref
        .read(manageScheduleLifecycleUseCaseProvider)
        .buildOccurrencesForResume(
          schedule: schedule,
          existingOccurrences: existing,
        );
    await repo.resumeSchedule(scheduleId, resumedOccurrences);
    await _reloadAfterWrite();
    ref.invalidate(homeDashboardProvider);
    unawaited(_refreshRemindersInBackground());
  }

  Future<void> endSchedule(String scheduleId) async {
    final todayIso = DateTimeUtils.toIsoDate(ref.read(clockProvider).now());
    await ref
        .read(scheduleRepositoryProvider)
        .endSchedule(scheduleId, todayIso);
    await _reloadAfterWrite();
    ref.invalidate(homeDashboardProvider);
    unawaited(_refreshRemindersInBackground());
  }

  Future<void> deleteSchedule(
    String scheduleId, {
    required DeleteScope scope,
  }) async {
    final now = ref.read(clockProvider).now();
    await ref
        .read(scheduleRepositoryProvider)
        .deleteSchedule(scheduleId, scope: scope, deletedAt: now);
    await _reloadAfterWrite();
    ref.invalidate(homeDashboardProvider);
    unawaited(_refreshRemindersInBackground());
  }

  /// Keeps the current Schedule screen responsive after a write. Notification
  /// rescheduling can involve many Android platform calls and must not block the
  /// visible schedule mutation.
  Future<void> _reloadAfterWrite() async {
    state = AsyncData(await _loadCurrentState());
  }

  Future<void> _refreshRemindersInBackground() async {
    try {
      await ref.read(reminderReschedulerProvider)();
    } catch (_) {
      // The schedule transaction has already succeeded. A later app launch or
      // lifecycle event retries the rolling reminder window.
    }
  }
}

final scheduleProvider = AsyncNotifierProvider<ScheduleNotifier, ScheduleState>(
  ScheduleNotifier.new,
);
