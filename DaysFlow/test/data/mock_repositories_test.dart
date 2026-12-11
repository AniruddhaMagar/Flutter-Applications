import 'package:daysflow/core/time/clock.dart';
import 'package:daysflow/core/time/date_time_utils.dart';
import 'package:daysflow/data/database/app_database.dart';
import 'package:daysflow/data/repositories/mock_occurrence_repository.dart';
import 'package:daysflow/data/repositories/mock_reports_repository.dart';
import 'package:daysflow/domain/entities/task_occurrence.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late FixedClock clock;
  late AppDatabase db;
  late MockOccurrenceRepository occRepo;
  late MockReportsRepository reportsRepo;

  setUp(() {
    clock = FixedClock(DateTime(2026, 4, 10, 14, 0));
    db = AppDatabase(clock: clock, seedSampleData: true);
    occRepo = MockOccurrenceRepository(db);
    reportsRepo = MockReportsRepository(db);
  });

  test('AppDatabase enforces unique (scheduleId, occurrenceDate)', () {
    final todayIso = DateTimeUtils.toIsoDate(clock.now());
    final duplicate = TaskOccurrence(
      id: 'dup_1',
      scheduleId: 'sch_morning_run',
      occurrenceDate: todayIso,
      scheduledStartMinutes: 420,
      scheduledEndMinutes: 465,
      status: OccurrenceStatus.pending,
      scheduleTitleSnapshot: 'Morning Run',
      categorySnapshotId: 'health_fitness',
      createdAt: clock.now(),
      updatedAt: clock.now(),
    );

    expect(() => db.insertOccurrence(duplicate), throwsStateError);
  });

  test('MockOccurrenceRepository completes, skips, and reverts to pending',
      () async {
    final todayIso = DateTimeUtils.toIsoDate(clock.now());
    final todayList = await occRepo.getOccurrencesForDate(todayIso);
    final pending =
        todayList.firstWhere((o) => o.status == OccurrenceStatus.pending);

    await occRepo.markCompleted(
      pending.id,
      completedAt: clock.now(),
      isLate: false,
    );
    var updated = await occRepo.getOccurrenceById(pending.id);
    expect(updated?.status, OccurrenceStatus.completed);

    await occRepo.revertToPending(pending.id);
    updated = await occRepo.getOccurrenceById(pending.id);
    expect(updated?.status, OccurrenceStatus.pending);

    await occRepo.markSkipped(pending.id, reason: 'Rest day');
    updated = await occRepo.getOccurrenceById(pending.id);
    expect(updated?.status, OccurrenceStatus.skipped);
    expect(updated?.skipReason, 'Rest day');
  });

  test('MockReportsRepository excludes skipped from completion denominator',
      () async {
    final todayIso = DateTimeUtils.toIsoDate(clock.now());
    final startIso =
        DateTimeUtils.toIsoDate(DateTimeUtils.addDays(clock.now(), -20));

    final metrics = await reportsRepo.getReportMetrics(
      startIsoDate: startIso,
      endIsoDate: todayIso,
      completionTargetPercent: 80,
    );

    expect(metrics.totalCompleted, greaterThan(0));
    expect(metrics.completionRatePercent, isNotNull);
    final expected =
        (metrics.totalCompleted / (metrics.totalCompleted + metrics.totalMissed)) *
            100;
    expect(metrics.completionRatePercent, closeTo(expected, 0.001));
  });
}
