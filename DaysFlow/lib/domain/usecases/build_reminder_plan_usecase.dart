import 'package:daysflow/core/constants/app_constants.dart';
import 'package:daysflow/core/time/clock.dart';
import 'package:daysflow/core/time/date_time_utils.dart';
import 'package:daysflow/domain/entities/reminder.dart';
import 'package:daysflow/domain/entities/schedule.dart';
import 'package:daysflow/domain/entities/task_occurrence.dart';
import 'package:daysflow/domain/entities/user_settings.dart';

class PlannedNotification {
  const PlannedNotification({
    required this.notificationId,
    required this.channelId,
    required this.title,
    required this.body,
    required this.scheduledAt,
    required this.type,
    this.occurrenceId,
    this.scheduleId,
    this.includeTaskActions = false,
  });

  final int notificationId;
  final String channelId;
  final String title;
  final String body;
  final DateTime scheduledAt;
  final ReminderType type;
  final String? occurrenceId;
  final String? scheduleId;
  final bool includeTaskActions;
}

/// Pure Dart planner for the rolling 7-day / 400-alarm window (FR-NT-1..5, FR-NT-10).
class BuildReminderPlanUseCase {
  const BuildReminderPlanUseCase(this._clock);

  final Clock _clock;

  static const String channelTaskReminders = 'dayflow_task_reminders';
  static const String channelOverdueAlerts = 'dayflow_overdue_alerts';
  static const String channelDailySummary = 'dayflow_daily_summary';

  List<PlannedNotification> buildPlan({
    required List<Schedule> schedules,
    required List<TaskOccurrence> occurrences,
    required AppSettings settings,
    bool includeOverdueAlerts = true,
  }) {
    if (!settings.notificationsEnabled) return const [];

    final now = _clock.now();
    final windowEnd = now.add(
      const Duration(days: AppConstants.rollingAlarmWindowDays),
    );
    final scheduleMap = {
      for (final s in schedules)
        if (!s.isDeleted && s.status == ScheduleStatus.active) s.id: s,
    };

    final planned = <PlannedNotification>[];

    for (final occ in occurrences) {
      if (occ.status != OccurrenceStatus.pending) continue;
      final schedule = scheduleMap[occ.scheduleId];
      if (schedule == null) continue;

      final occDate = DateTimeUtils.parseIsoDate(occ.occurrenceDate);
      final startAt = DateTime(
        occDate.year,
        occDate.month,
        occDate.day,
        occ.scheduledStartMinutes ~/ 60,
        occ.scheduledStartMinutes % 60,
      );
      final endAt = DateTime(
        occDate.year,
        occDate.month,
        occDate.day,
        occ.scheduledEndMinutes ~/ 60,
        occ.scheduledEndMinutes % 60,
      );

      // 1. Before-start / at-start reminder (FR-NT-1, FR-NT-2)
      if (schedule.reminderEnabled) {
        final reminderAt =
            startAt.subtract(Duration(minutes: schedule.reminderMinutes));
        if (reminderAt.isAfter(now) && !reminderAt.isAfter(windowEnd)) {
          final isAtStart = schedule.reminderMinutes == 0;
          planned.add(
            PlannedNotification(
              notificationId: _stableId('rem_${occ.id}'),
              channelId: channelTaskReminders,
              title: occ.scheduleTitleSnapshot,
              body: isAtStart
                  ? 'Starting now (${DateTimeUtils.formatTimeRange(occ.scheduledStartMinutes, occ.scheduledEndMinutes)})'
                  : 'Starts in ${schedule.reminderMinutes} min (${DateTimeUtils.formatTimeRange(occ.scheduledStartMinutes, occ.scheduledEndMinutes)})',
              scheduledAt: reminderAt,
              type: isAtStart ? ReminderType.atStart : ReminderType.beforeStart,
              occurrenceId: occ.id,
              scheduleId: occ.scheduleId,
              includeTaskActions: true,
            ),
          );
        }
      }

      // 2. Overdue alert after end time + grace period (FR-NT-3)
      if (includeOverdueAlerts) {
        final overdueAt =
            endAt.add(Duration(minutes: settings.gracePeriodMinutes + 1));
        if (overdueAt.isAfter(now) && !overdueAt.isAfter(windowEnd)) {
          planned.add(
            PlannedNotification(
              notificationId: _stableId('overdue_${occ.id}'),
              channelId: channelOverdueAlerts,
              title: 'Task overdue: ${occ.scheduleTitleSnapshot}',
              body: 'Mark completed or skip if you had to reschedule.',
              scheduledAt: overdueAt,
              type: ReminderType.overdue,
              occurrenceId: occ.id,
              scheduleId: occ.scheduleId,
              includeTaskActions: true,
            ),
          );
        }
      }
    }

    // 3. Daily summary for next 7 days (FR-NT-4)
    final today = DateTimeUtils.dateOnly(now);
    for (int offset = 0; offset < AppConstants.rollingAlarmWindowDays; offset++) {
      final d = DateTimeUtils.addDays(today, offset);
      final summaryAt = DateTime(
        d.year,
        d.month,
        d.day,
        settings.dailySummaryMinutes ~/ 60,
        settings.dailySummaryMinutes % 60,
      );
      if (summaryAt.isAfter(now) && !summaryAt.isAfter(windowEnd)) {
        final iso = DateTimeUtils.toIsoDate(d);
        final dayCount = occurrences
            .where(
              (o) =>
                  o.occurrenceDate == iso &&
                  o.status == OccurrenceStatus.pending,
            )
            .length;
        planned.add(
          PlannedNotification(
            notificationId: _stableId('summary_$iso'),
            channelId: channelDailySummary,
            title: 'Your DayFlow plan for today',
            body: dayCount == 0
                ? 'No tasks scheduled today. Tap to plan your day.'
                : '$dayCount task${dayCount == 1 ? '' : 's'} scheduled today.',
            scheduledAt: summaryAt,
            type: ReminderType.dailySummary,
          ),
        );
      }
    }

    // 4. Schedule expiry reminder 1 day before end date (FR-NT-5)
    for (final s in scheduleMap.values) {
      final endDate = DateTimeUtils.parseIsoDate(s.endDate);
      final dayBefore = DateTimeUtils.addDays(endDate, -1);
      final expiryAt = DateTime(dayBefore.year, dayBefore.month, dayBefore.day, 9, 0);
      if (expiryAt.isAfter(now) && !expiryAt.isAfter(windowEnd)) {
        planned.add(
          PlannedNotification(
            notificationId: _stableId('expiry_${s.id}'),
            channelId: channelDailySummary,
            title: 'Schedule ending tomorrow',
            body: '"${s.title}" ends on ${s.endDate}.',
            scheduledAt: expiryAt,
            type: ReminderType.expiry,
            scheduleId: s.id,
          ),
        );
      }
    }

    planned.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    if (planned.length > AppConstants.maxPendingAlarms) {
      return planned.sublist(0, AppConstants.maxPendingAlarms);
    }
    return planned;
  }

  int _stableId(String key) {
    var hash = 0x811c9dc5;
    for (final unit in key.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash == 0 ? 1 : hash;
  }
}
