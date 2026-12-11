import 'package:daysflow/core/l10n/app_strings.dart';
import 'package:daysflow/core/theme/app_colors.dart';
import 'package:daysflow/core/widgets/dayflow_card.dart';
import 'package:daysflow/core/widgets/state_views.dart';
import 'package:daysflow/presentation/viewmodels/settings_viewmodel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(profileSettingsProvider);
    final colors = context.dayFlowColors;

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.profileTitle)),
      body: SafeArea(
        child: profileAsync.when(
          loading: () => const DayFlowLoadingView(),
          error: (err, _) => DayFlowErrorView(
            message: err.toString(),
            onRetry: () => ref.invalidate(profileSettingsProvider),
          ),
          data: (state) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                DayFlowCard(
                  isFeature: true,
                  onTap: () => context.push('/profile/edit'),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: colors.accent.withValues(alpha: 0.16),
                        child: Text(
                          state.profile.name.isEmpty
                              ? 'D'
                              : state.profile.name[0].toUpperCase(),
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(color: colors.accent),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              state.profile.name,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Offline local profile • Tap to edit',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _SettingsGroup(
                  items: [
                    _SettingsItem(
                      icon: Icons.notifications_outlined,
                      title: AppStrings.notificationSettings,
                      subtitle: state.settings.notificationsEnabled
                          ? 'Enabled • ${state.settings.defaultReminderMinutes} min default'
                          : 'Disabled',
                      onTap: () => context.push('/profile/notifications'),
                    ),
                    _SettingsItem(
                      icon: Icons.palette_outlined,
                      title: AppStrings.appearance,
                      subtitle: state.settings.themeMode.name,
                      onTap: () => context.push('/profile/appearance'),
                    ),
                    _SettingsItem(
                      icon: Icons.tune_rounded,
                      title: AppStrings.planningPreferences,
                      subtitle:
                          'Target ${state.settings.dailyCompletionTargetPercent}% • Grace ${state.settings.gracePeriodMinutes} min',
                      onTap: () => context.push('/profile/planning'),
                    ),
                    _SettingsItem(
                      icon: Icons.lock_outline_rounded,
                      title: 'App Lock & PIN',
                      subtitle: state.settings.appLockEnabled
                          ? 'PIN required on launch'
                          : 'Off',
                      onTap: () => context.push('/profile/security'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _SettingsGroup(
                  items: [
                    _SettingsItem(
                      icon: Icons.storage_rounded,
                      title: AppStrings.dataManagement,
                      subtitle: 'Export, backup, restore, or clear data',
                      onTap: () => context.push('/profile/data'),
                    ),
                    _SettingsItem(
                      icon: Icons.info_outline_rounded,
                      title: AppStrings.about,
                      subtitle: 'Version, Privacy Policy, Terms & Support',
                      onTap: () => context.push('/profile/about'),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.items});

  final List<_SettingsItem> items;

  @override
  Widget build(BuildContext context) {
    return DayFlowCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (int i = 0; i < items.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            ListTile(
              leading: Icon(items[i].icon),
              title: Text(items[i].title),
              subtitle: Text(items[i].subtitle),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: items[i].onTap,
            ),
          ],
        ],
      ),
    );
  }
}

class _SettingsItem {
  const _SettingsItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
}
