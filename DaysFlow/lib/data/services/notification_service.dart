import 'package:daysflow/domain/entities/user_settings.dart';
import 'package:daysflow/domain/usecases/build_reminder_plan_usecase.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

typedef NotificationActionCallback = Future<void> Function(
  String actionId,
  String? occurrenceId,
);

/// Manages local Android notifications, channels, permissions, and rolling
/// 7-day / 400-alarm rescheduling (PRD Section 8.9).
class NotificationService {
  NotificationService({
    FlutterLocalNotificationsPlugin? plugin,
    this.enabled = true,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  final bool enabled;
  bool _initialized = false;
  NotificationActionCallback? _onAction;

  static const String actionMarkDone = 'dayflow_mark_done';
  static const String actionSkip = 'dayflow_skip';

  Future<void> initialize({
    NotificationActionCallback? onAction,
  }) async {
    _onAction = onAction;
    if (!enabled || _initialized) return;

    try {
      tz_data.initializeTimeZones();
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(android: androidInit);

      await _plugin.initialize(
        initSettings,
        onDidReceiveNotificationResponse: _handleResponse,
      );

      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin != null) {
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            BuildReminderPlanUseCase.channelTaskReminders,
            'Task Reminders',
            description: 'Scheduled reminders before and at task start time.',
            importance: Importance.high,
          ),
        );
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            BuildReminderPlanUseCase.channelOverdueAlerts,
            'Overdue Alerts',
            description: 'Alerts when a scheduled task passes its end time.',
            importance: Importance.defaultImportance,
          ),
        );
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            BuildReminderPlanUseCase.channelDailySummary,
            'Daily Summary',
            description: 'Daily summary and schedule expiry reminders.',
            importance: Importance.defaultImportance,
          ),
        );
      }

      _initialized = true;
    } catch (e) {
      // Safe no-op in headless unit/widget test environments without Android channels.
      debugPrint('NotificationService initialize skipped: $e');
    }
  }

  void _handleResponse(NotificationResponse response) {
    final actionId = response.actionId;
    final payload = response.payload;
    if (actionId != null && actionId.isNotEmpty && _onAction != null) {
      _onAction!(actionId, payload);
    }
  }

  Future<bool> requestPermission() async {
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android == null) return false;
      return await android.requestNotificationsPermission() ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> areNotificationsEnabled() async {
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android == null) return true;
      return await android.areNotificationsEnabled() ?? true;
    } catch (_) {
      return true;
    }
  }

  Future<bool> requestExactAlarmPermission() async {
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android == null) return false;
      return await android.requestExactAlarmsPermission() ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> cancelAll() async {
    if (!_initialized) return;
    try {
      await _plugin.cancelAll();
    } catch (_) {}
  }

  Future<void> applyPlan({
    required List<PlannedNotification> plan,
    required AppSettings settings,
  }) async {
    if (!_initialized) return;
    try {
      await _plugin.cancelAll();
      if (!settings.notificationsEnabled) return;

      final scheduleMode = settings.preciseRemindersEnabled
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle;

      for (final item in plan) {
        final tzDate = tz.TZDateTime.from(item.scheduledAt, tz.local);
        final androidDetails = AndroidNotificationDetails(
          item.channelId,
          _channelName(item.channelId),
          playSound: settings.soundEnabled,
          enableVibration: settings.vibrationEnabled,
          importance: item.channelId ==
                  BuildReminderPlanUseCase.channelTaskReminders
              ? Importance.high
              : Importance.defaultImportance,
          actions: item.includeTaskActions
              ? const [
                  AndroidNotificationAction(
                    actionMarkDone,
                    'Mark done',
                    showsUserInterface: false,
                    cancelNotification: true,
                  ),
                  AndroidNotificationAction(
                    actionSkip,
                    'Skip',
                    showsUserInterface: false,
                    cancelNotification: true,
                  ),
                ]
              : null,
        );

        await _plugin.zonedSchedule(
          item.notificationId,
          item.title,
          item.body,
          tzDate,
          NotificationDetails(android: androidDetails),
          androidScheduleMode: scheduleMode,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          payload: item.occurrenceId,
        );
      }
    } catch (e) {
      debugPrint('NotificationService applyPlan skipped: $e');
    }
  }

  String _channelName(String channelId) {
    return switch (channelId) {
      BuildReminderPlanUseCase.channelTaskReminders => 'Task Reminders',
      BuildReminderPlanUseCase.channelOverdueAlerts => 'Overdue Alerts',
      _ => 'Daily Summary',
    };
  }
}
