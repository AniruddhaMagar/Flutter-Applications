import 'package:daysflow/core/time/clock.dart';
import 'package:daysflow/data/database/app_database.dart';
import 'package:daysflow/data/repositories/mock_occurrence_repository.dart';
import 'package:daysflow/data/repositories/mock_profile_settings_repository.dart';
import 'package:daysflow/data/repositories/mock_reports_repository.dart';
import 'package:daysflow/data/repositories/mock_schedule_repository.dart';
import 'package:daysflow/data/services/notification_service.dart';
import 'package:daysflow/domain/repositories/occurrence_repository.dart';
import 'package:daysflow/domain/repositories/profile_settings_repository.dart';
import 'package:daysflow/domain/repositories/reports_repository.dart';
import 'package:daysflow/domain/repositories/schedule_repository.dart';
import 'package:daysflow/domain/usecases/build_reminder_plan_usecase.dart';
import 'package:daysflow/domain/usecases/calculate_monitoring_metrics_usecase.dart';
import 'package:daysflow/domain/usecases/detect_schedule_conflicts_usecase.dart';
import 'package:daysflow/domain/usecases/evaluate_missed_tasks_usecase.dart';
import 'package:daysflow/domain/usecases/generate_occurrences_usecase.dart';
import 'package:daysflow/domain/usecases/manage_schedule_lifecycle_usecase.dart';
import 'package:daysflow/domain/usecases/occurrence_status_usecase.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final clockProvider = Provider<Clock>((ref) => const SystemClock());

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final clock = ref.watch(clockProvider);
  return AppDatabase(clock: clock, enablePersistence: true);
});

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

final buildReminderPlanUseCaseProvider =
    Provider<BuildReminderPlanUseCase>((ref) {
  return BuildReminderPlanUseCase(ref.watch(clockProvider));
});

final generateOccurrencesUseCaseProvider =
    Provider<GenerateOccurrencesUseCase>((ref) {
  return GenerateOccurrencesUseCase(ref.watch(clockProvider));
});

final detectScheduleConflictsUseCaseProvider =
    Provider<DetectScheduleConflictsUseCase>((ref) {
  return const DetectScheduleConflictsUseCase();
});

final manageScheduleLifecycleUseCaseProvider =
    Provider<ManageScheduleLifecycleUseCase>((ref) {
  return ManageScheduleLifecycleUseCase(
    ref.watch(clockProvider),
    ref.watch(generateOccurrencesUseCaseProvider),
  );
});

final evaluateMissedTasksUseCaseProvider =
    Provider<EvaluateMissedTasksUseCase>((ref) {
  return EvaluateMissedTasksUseCase(ref.watch(clockProvider));
});

final occurrenceStatusUseCaseProvider =
    Provider<OccurrenceStatusUseCase>((ref) {
  return OccurrenceStatusUseCase(ref.watch(clockProvider));
});

final calculateMonitoringMetricsUseCaseProvider =
    Provider<CalculateMonitoringMetricsUseCase>((ref) {
  return CalculateMonitoringMetricsUseCase(ref.watch(clockProvider));
});

final scheduleRepositoryProvider = Provider<ScheduleRepository>((ref) {
  return MockScheduleRepository(ref.watch(appDatabaseProvider));
});

final occurrenceRepositoryProvider = Provider<OccurrenceRepository>((ref) {
  return MockOccurrenceRepository(ref.watch(appDatabaseProvider));
});

final profileSettingsRepositoryProvider =
    Provider<ProfileSettingsRepository>((ref) {
  return MockProfileSettingsRepository(ref.watch(appDatabaseProvider));
});

final reportsRepositoryProvider = Provider<ReportsRepository>((ref) {
  return MockReportsRepository(ref.watch(appDatabaseProvider));
});

final reminderReschedulerProvider = Provider<Future<void> Function()>((ref) {
  return () async {
    final db = ref.read(appDatabaseProvider);
    final planner = ref.read(buildReminderPlanUseCaseProvider);
    final service = ref.read(notificationServiceProvider);
    final plan = planner.buildPlan(
      schedules: db.schedules.values.toList(),
      occurrences: db.occurrences.values.toList(),
      settings: db.settings,
    );
    await service.applyPlan(plan: plan, settings: db.settings);
  };
});
