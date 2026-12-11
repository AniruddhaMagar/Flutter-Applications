import 'dart:async';

import 'package:daysflow/core/l10n/app_strings.dart';
import 'package:daysflow/core/theme/app_colors.dart';
import 'package:daysflow/data/services/notification_service.dart';
import 'package:daysflow/presentation/providers/app_providers.dart';
import 'package:daysflow/presentation/viewmodels/home_viewmodel.dart';
import 'package:daysflow/presentation/viewmodels/settings_viewmodel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await ref.read(appDatabaseProvider).initialize();
    ref.invalidate(profileSettingsProvider);
    final settingsState = await ref.read(profileSettingsProvider.future);
    if (!mounted) return;

    // Database readiness is the only startup dependency for the first screen.
    // Notification channel setup and the rolling alarm refresh use platform
    // calls, so do them after navigation instead of holding the splash screen.
    unawaited(_initializeNotificationsInBackground());

    final settings = settingsState.settings;
    if (!settings.onboardingCompleted) {
      context.go('/onboarding');
    } else if (settings.appLockEnabled && settings.appPin != null) {
      context.go('/lock');
    } else {
      context.go('/home');
    }
  }

  Future<void> _initializeNotificationsInBackground() async {
    await ref
        .read(notificationServiceProvider)
        .initialize(
          onAction: (actionId, occurrenceId) async {
            if (occurrenceId == null) return;
            final occ = await ref
                .read(occurrenceRepositoryProvider)
                .getOccurrenceById(occurrenceId);
            if (occ == null) return;
            if (actionId == NotificationService.actionMarkDone) {
              await ref.read(homeDashboardProvider.notifier).markCompleted(occ);
            } else if (actionId == NotificationService.actionSkip) {
              await ref.read(homeDashboardProvider.notifier).markSkipped(occ);
            }
          },
        );
    await ref.read(reminderReschedulerProvider)();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.dayFlowColors;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: colors.accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: colors.accent.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Icon(
                    Icons.event_available_rounded,
                    size: 44,
                    color: colors.accent,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  AppStrings.appName,
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  AppStrings.tagline,
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: colors.accent,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
