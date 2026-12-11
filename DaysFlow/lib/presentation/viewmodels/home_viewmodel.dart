import 'dart:async';

import 'package:daysflow/core/time/date_time_utils.dart';
import 'package:daysflow/domain/entities/task_occurrence.dart';
import 'package:daysflow/presentation/providers/app_providers.dart';
import 'package:daysflow/presentation/viewmodels/monitoring_viewmodel.dart';
import 'package:daysflow/presentation/viewmodels/reports_viewmodel.dart';
import 'package:daysflow/presentation/viewmodels/schedule_viewmodel.dart';
import 'package:daysflow/presentation/viewmodels/settings_viewmodel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class HomeDashboardState {
  const HomeDashboardState({
    required this.todayIso,
    required this.todayOccurrences,
    required this.upcomingPending,
    required this.completedCount,
    required this.remainingCount,
    required this.totalScheduledExcludingSkipped,
    required this.progressRatio,
    this.clockMovedBackwards = false,
  });

  final String todayIso;
  final List<TaskOccurrence> todayOccurrences;
  final List<TaskOccurrence> upcomingPending;
  final int completedCount;
  final int remainingCount;
  final int totalScheduledExcludingSkipped;
  final double progressRatio;
  final bool clockMovedBackwards;

  bool get isEmpty => todayOccurrences.isEmpty;
}

class HomeNotifier extends AsyncNotifier<HomeDashboardState> {
  @override
  Future<HomeDashboardState> build() async {
    final clock = ref.watch(clockProvider);
    final occRepo = ref.watch(occurrenceRepositoryProvider);
    final settingsRepo = ref.watch(profileSettingsRepositoryProvider);
    final settingsState = await ref.watch(profileSettingsProvider.future);

    final todayIso = DateTimeUtils.toIsoDate(clock.now());
    final pendingUpToToday = await occRepo.getPendingOccurrencesUpTo(todayIso);
    final evalResult = ref
        .read(evaluateMissedTasksUseCaseProvider)
        .evaluate(
          occurrences: pendingUpToToday,
          gracePeriodMinutes: settingsState.settings.gracePeriodMinutes,
          lastEvaluatedAt: settingsState.settings.lastEvaluatedAt,
        );

    if (!evalResult.clockMovedBackwards) {
      if (evalResult.newlyMissedIds.isNotEmpty) {
        await occRepo.markMissedBatch(evalResult.newlyMissedIds);
      }
      await settingsRepo.saveSettings(
        settingsState.settings.copyWith(
          lastEvaluatedAt: evalResult.evaluatedAt,
        ),
      );
    }

    final occurrences = await occRepo.getOccurrencesForDate(todayIso);
    final completed = occurrences
        .where((o) => o.status == OccurrenceStatus.completed)
        .length;
    final pending = occurrences
        .where((o) => o.status == OccurrenceStatus.pending)
        .toList();
    final missed = occurrences
        .where((o) => o.status == OccurrenceStatus.missed)
        .length;

    final totalExclSkipped = completed + pending.length + missed;
    final remaining = pending.length + missed;
    final ratio = totalExclSkipped == 0 ? 0.0 : completed / totalExclSkipped;

    return HomeDashboardState(
      todayIso: todayIso,
      todayOccurrences: occurrences,
      upcomingPending: pending.take(3).toList(),
      completedCount: completed,
      remainingCount: remaining,
      totalScheduledExcludingSkipped: totalExclSkipped,
      progressRatio: ratio,
      clockMovedBackwards: evalResult.clockMovedBackwards,
    );
  }

  Future<void> markCompleted(
    TaskOccurrence occurrence, {
    bool allowLockedPastEdit = false,
  }) async {
    final statusUseCase = ref.read(occurrenceStatusUseCaseProvider);
    final validated = statusUseCase.validateCompletion(
      occurrence,
      allowLockedPastEdit: allowLockedPastEdit,
    );
    await ref
        .read(occurrenceRepositoryProvider)
        .markCompleted(
          occurrence.id,
          completedAt: validated.completedAt,
          isLate: validated.isLate,
        );
    unawaited(ref.read(reminderReschedulerProvider)());
    _invalidateAllViews();
  }

  Future<void> markSkipped(
    TaskOccurrence occurrence, {
    String? reason,
    bool allowLockedPastEdit = false,
  }) async {
    ref
        .read(occurrenceStatusUseCaseProvider)
        .validateSkip(occurrence, allowLockedPastEdit: allowLockedPastEdit);
    await ref
        .read(occurrenceRepositoryProvider)
        .markSkipped(occurrence.id, reason: reason);
    unawaited(ref.read(reminderReschedulerProvider)());
    _invalidateAllViews();
  }

  Future<void> revertToPending(TaskOccurrence occurrence) async {
    await ref.read(occurrenceRepositoryProvider).revertToPending(occurrence.id);
    unawaited(ref.read(reminderReschedulerProvider)());
    _invalidateAllViews();
  }

  void _invalidateAllViews() {
    ref.invalidateSelf();
    ref.invalidate(scheduleProvider);
    ref.invalidate(monitoringProvider);
    ref.invalidate(reportsProvider);
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
  }
}

final homeDashboardProvider =
    AsyncNotifierProvider<HomeNotifier, HomeDashboardState>(HomeNotifier.new);
