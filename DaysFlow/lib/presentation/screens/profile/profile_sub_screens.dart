import 'package:daysflow/core/constants/app_constants.dart';
import 'package:daysflow/core/l10n/app_strings.dart';
import 'package:daysflow/core/theme/app_colors.dart';
import 'package:daysflow/core/time/date_time_utils.dart';
import 'package:daysflow/core/widgets/dayflow_button.dart';
import 'package:daysflow/core/widgets/dayflow_card.dart';
import 'package:daysflow/core/widgets/dayflow_text_field.dart';
import 'package:daysflow/domain/entities/user_settings.dart';
import 'package:daysflow/presentation/providers/app_providers.dart';
import 'package:daysflow/presentation/viewmodels/home_viewmodel.dart';
import 'package:daysflow/presentation/viewmodels/monitoring_viewmodel.dart';
import 'package:daysflow/presentation/viewmodels/reports_viewmodel.dart';
import 'package:daysflow/presentation/viewmodels/schedule_viewmodel.dart';
import 'package:daysflow/presentation/viewmodels/settings_viewmodel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _nameController = TextEditingController();
  bool _initialized = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(profileSettingsProvider).valueOrNull;
    if (profileState != null && !_initialized) {
      _nameController.text = profileState.profile.name;
      _initialized = true;
    }

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.editProfile)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DayFlowCard(
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor:
                        context.dayFlowColors.accent.withValues(alpha: 0.16),
                    child: Icon(
                      Icons.person_rounded,
                      size: 32,
                      color: context.dayFlowColors.accent,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'Profile photo picker will connect to the system gallery in Phase 6.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            DayFlowTextField(
              controller: _nameController,
              label: 'Display Name',
              hint: AppStrings.onboardingNameHint,
              maxLength: 32,
            ),
            const SizedBox(height: 20),
            DayFlowPrimaryButton(
              label: AppStrings.save,
              onPressed: () async {
                await ref
                    .read(profileSettingsProvider.notifier)
                    .updateDisplayName(_nameController.text);
                if (context.mounted) context.pop();
              },
            ),
          ],
        ),
      ),
    );
  }
}

class NotificationSettingsScreen extends ConsumerWidget {
  const NotificationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(profileSettingsProvider).valueOrNull?.settings;
    if (settings == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final notifier = ref.read(profileSettingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.notificationSettings)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DayFlowCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Enable Reminders'),
                    subtitle: const Text('Master switch for all local alerts'),
                    value: settings.notificationsEnabled,
                    onChanged: (v) async {
                      if (v) {
                        final granted = await ref
                            .read(notificationServiceProvider)
                            .requestPermission();
                        if (!granted && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Notification permission denied. Enable it in Android App Settings.',
                              ),
                            ),
                          );
                        }
                        await notifier.updateSettings(
                          (s) => s.copyWith(notificationsEnabled: granted),
                        );
                      } else {
                        await notifier.updateSettings(
                          (s) => s.copyWith(notificationsEnabled: false),
                        );
                      }
                    },
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: const Text('Sound'),
                    value: settings.soundEnabled,
                    onChanged: (v) => notifier.updateSettings(
                      (s) => s.copyWith(soundEnabled: v),
                    ),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: const Text('Vibration'),
                    value: settings.vibrationEnabled,
                    onChanged: (v) => notifier.updateSettings(
                      (s) => s.copyWith(vibrationEnabled: v),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    title: const Text('Default Reminder Offset'),
                    subtitle: Text(
                      '${settings.defaultReminderMinutes} minutes before start',
                    ),
                    trailing: DropdownButton<int>(
                      value: settings.defaultReminderMinutes,
                      items: AppConstants.reminderMinuteOptions
                          .map(
                            (m) => DropdownMenuItem(
                              value: m,
                              child: Text(m == 0 ? 'At start' : '$m min'),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          notifier.updateSettings(
                            (s) => s.copyWith(defaultReminderMinutes: v),
                          );
                        }
                      },
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    title: const Text('Daily Summary Time'),
                    subtitle: Text(
                      DateTimeUtils.formatMinutes(settings.dailySummaryMinutes),
                    ),
                    trailing: const Icon(Icons.schedule_rounded),
                    onTap: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay(
                          hour: settings.dailySummaryMinutes ~/ 60,
                          minute: settings.dailySummaryMinutes % 60,
                        ),
                      );
                      if (picked != null) {
                        await notifier.updateSettings(
                          (s) => s.copyWith(
                            dailySummaryMinutes:
                                picked.hour * 60 + picked.minute,
                          ),
                        );
                      }
                    },
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: const Text('Precise Reminders'),
                    subtitle: const Text(
                      'Uses exact alarms when permitted. Timing may still vary on battery-restricted devices.',
                    ),
                    value: settings.preciseRemindersEnabled,
                    onChanged: (v) async {
                      if (v) {
                        await ref
                            .read(notificationServiceProvider)
                            .requestExactAlarmPermission();
                      }
                      await notifier.updateSettings(
                        (s) => s.copyWith(preciseRemindersEnabled: v),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AppearanceScreen extends ConsumerWidget {
  const AppearanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentMode =
        ref.watch(profileSettingsProvider).valueOrNull?.settings.themeMode ??
            ThemeMode.system;

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.appearance)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: DayFlowCard(
            padding: EdgeInsets.zero,
            child: RadioGroup<ThemeMode>(
              groupValue: currentMode,
              onChanged: (m) {
                if (m != null) {
                  ref.read(profileSettingsProvider.notifier).updateThemeMode(m);
                }
              },
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RadioListTile<ThemeMode>(
                    title: Text('Light'),
                    value: ThemeMode.light,
                  ),
                  Divider(height: 1),
                  RadioListTile<ThemeMode>(
                    title: Text('Dark'),
                    value: ThemeMode.dark,
                  ),
                  Divider(height: 1),
                  RadioListTile<ThemeMode>(
                    title: Text('System Default'),
                    value: ThemeMode.system,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PlanningPreferencesScreen extends ConsumerWidget {
  const PlanningPreferencesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(profileSettingsProvider).valueOrNull?.settings;
    if (settings == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final notifier = ref.read(profileSettingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.planningPreferences)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DayFlowCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Daily Completion Target: ${settings.dailyCompletionTargetPercent}%',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  Slider(
                    min: AppConstants.minCompletionTargetPercent.toDouble(),
                    max: AppConstants.maxCompletionTargetPercent.toDouble(),
                    divisions: 10,
                    value: settings.dailyCompletionTargetPercent.toDouble(),
                    label: '${settings.dailyCompletionTargetPercent}%',
                    onChanged: (v) => notifier.updateSettings(
                      (s) => s.copyWith(dailyCompletionTargetPercent: v.round()),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Grace Period Before Missed',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: AppConstants.gracePeriodOptions.map((mins) {
                      return ChoiceChip(
                        label: Text('$mins min'),
                        selected: settings.gracePeriodMinutes == mins,
                        onSelected: (_) => notifier.updateSettings(
                          (s) => s.copyWith(gracePeriodMinutes: mins),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Week Start Day',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Monday'),
                        selected: settings.weekStartDay == WeekStartDay.monday,
                        onSelected: (_) => notifier.updateSettings(
                          (s) => s.copyWith(weekStartDay: WeekStartDay.monday),
                        ),
                      ),
                      ChoiceChip(
                        label: const Text('Sunday'),
                        selected: settings.weekStartDay == WeekStartDay.sunday,
                        onSelected: (_) => notifier.updateSettings(
                          (s) => s.copyWith(weekStartDay: WeekStartDay.sunday),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DataManagementScreen extends ConsumerWidget {
  const DataManagementScreen({super.key});

  Future<void> _confirmClearAll(BuildContext context, WidgetRef ref) async {
    final first = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(AppStrings.clearAllData),
        content: const Text(
          'This will erase all schedules, task history, and preferences on this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    if (first != true || !context.mounted) return;

    final second = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Final Confirmation'),
        content: const Text(
          'Are you absolutely sure? All local DayFlow data will be permanently deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Reset App'),
          ),
        ],
      ),
    );
    if (second != true || !context.mounted) return;

    await ref.read(profileSettingsProvider.notifier).clearAllData();
    ref.invalidate(homeDashboardProvider);
    ref.invalidate(scheduleProvider);
    ref.invalidate(monitoringProvider);
    ref.invalidate(reportsProvider);

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All local data cleared.')),
      );
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void showStubMessage(String label) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$label will be wired to file I/O in Phase 6.')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.dataManagement)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DayFlowCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.data_object_rounded),
                    title: const Text(AppStrings.exportJson),
                    onTap: () => showStubMessage(AppStrings.exportJson),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.table_chart_outlined),
                    title: const Text(AppStrings.exportCsv),
                    onTap: () => showStubMessage(AppStrings.exportCsv),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.backup_outlined),
                    title: const Text(AppStrings.backupData),
                    onTap: () => showStubMessage(AppStrings.backupData),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.restore_rounded),
                    title: const Text(AppStrings.restoreData),
                    onTap: () => showStubMessage(AppStrings.restoreData),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            DayFlowSecondaryButton(
              label: AppStrings.clearAllData,
              icon: Icons.delete_forever_rounded,
              onPressed: () => _confirmClearAll(context, ref),
            ),
          ],
        ),
      ),
    );
  }
}

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.about)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DayFlowCard(
              isFeature: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.appName,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Version ${AppConstants.appVersion}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    AppStrings.tagline,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            DayFlowCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.privacy_tip_outlined),
                    title: const Text(AppStrings.privacyPolicy),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push('/profile/legal/privacy'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.description_outlined),
                    title: const Text(AppStrings.termsOfUse),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push('/profile/legal/terms'),
                  ),
                  const Divider(height: 1),
                  const ListTile(
                    leading: Icon(Icons.support_agent_rounded),
                    title: Text(AppStrings.contactSupport),
                    subtitle: Text('support@dayflow.app (offline build)'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class LegalViewerScreen extends StatelessWidget {
  const LegalViewerScreen({super.key, required this.docType});

  final String docType;

  @override
  Widget build(BuildContext context) {
    final isPrivacy = docType == 'privacy';
    return Scaffold(
      appBar: AppBar(
        title: Text(
          isPrivacy ? AppStrings.privacyPolicy : AppStrings.termsOfUse,
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DayFlowCard(
              child: Text(
                isPrivacy
                    ? 'DayFlow stores 100% of your schedules, occurrences, and preferences locally on your device. No third-party analytics SDKs are included in v1.0, and no internet permission is requested. Local notifications run on-device. Exports and backups are initiated strictly by you.'
                    : 'DayFlow is provided as an offline-first personal productivity and routine tracking tool. All calculations are deterministic and derived from your stored local records.',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
