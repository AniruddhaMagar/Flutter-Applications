import 'dart:async';

import 'package:daysflow/core/constants/app_constants.dart';
import 'package:daysflow/core/l10n/app_strings.dart';
import 'package:daysflow/core/theme/app_colors.dart';
import 'package:daysflow/core/time/date_time_utils.dart';
import 'package:daysflow/core/widgets/animated_fade_slide.dart';
import 'package:daysflow/core/widgets/dayflow_card.dart';
import 'package:daysflow/core/widgets/progress_ring.dart';
import 'package:daysflow/core/widgets/state_views.dart';
import 'package:daysflow/domain/entities/task_occurrence.dart';
import 'package:daysflow/presentation/providers/app_providers.dart';
import 'package:daysflow/presentation/viewmodels/home_viewmodel.dart';
import 'package:daysflow/presentation/viewmodels/settings_viewmodel.dart';
import 'package:daysflow/presentation/widgets/occurrence_card.dart';
import 'package:daysflow/presentation/widgets/occurrence_detail_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with WidgetsBindingObserver {
  Timer? _midnightTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleMidnightRefresh();
  }

  @override
  void dispose() {
    _midnightTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _scheduleMidnightRefresh() {
    _midnightTimer?.cancel();
    final now = ref.read(clockProvider).now();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1);
    final delay = nextMidnight.difference(now) + const Duration(seconds: 1);
    _midnightTimer = Timer(delay, () {
      if (!mounted) return;
      ref.invalidate(homeDashboardProvider);
      _scheduleMidnightRefresh();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(homeDashboardProvider);
      _scheduleMidnightRefresh();
    }
  }

  Future<void> _handleComplete(
    TaskOccurrence occ, {
    bool allowPastEdit = false,
  }) async {
    await ref.read(homeDashboardProvider.notifier).markCompleted(
          occ,
          allowLockedPastEdit: allowPastEdit,
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: AppConstants.undoWindowSeconds),
          content: Text('Completed "${occ.scheduleTitleSnapshot}"'),
          action: SnackBarAction(
            label: AppStrings.undo,
            onPressed: () {
              ref.read(homeDashboardProvider.notifier).revertToPending(occ);
            },
          ),
        ),
      );
  }

  Future<void> _handleSkip(
    TaskOccurrence occ,
    String? reason, {
    bool allowPastEdit = false,
  }) async {
    await ref.read(homeDashboardProvider.notifier).markSkipped(
          occ,
          reason: reason,
          allowLockedPastEdit: allowPastEdit,
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: AppConstants.undoWindowSeconds),
          content: Text('Skipped "${occ.scheduleTitleSnapshot}"'),
          action: SnackBarAction(
            label: AppStrings.undo,
            onPressed: () {
              ref.read(homeDashboardProvider.notifier).revertToPending(occ);
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final homeAsync = ref.watch(homeDashboardProvider);
    final profileAsync = ref.watch(profileSettingsProvider);
    final clock = ref.watch(clockProvider);
    final now = clock.now();
    final formattedDate = DateFormat('EEEE, d MMM').format(now);
    final displayName =
        profileAsync.valueOrNull?.profile.name ?? AppStrings.defaultDisplayName;

    return Scaffold(
      body: SafeArea(
        child: homeAsync.when(
          loading: () => const DayFlowLoadingView(),
          error: (err, _) => DayFlowErrorView(
            message: err.toString(),
            onRetry: () => ref.invalidate(homeDashboardProvider),
          ),
          data: (dashboard) {
            return RefreshIndicator(
              onRefresh: () =>
                  ref.read(homeDashboardProvider.notifier).refresh(),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                children: [
                  _HomeHeader(
                    greeting: DateTimeUtils.greetingNow(clock),
                    displayName: displayName,
                    formattedDate: formattedDate,
                    onProfileTap: () => context.go('/profile'),
                  ),
                  if (dashboard.clockMovedBackwards) ...[
                    const SizedBox(height: 12),
                    _ClockWarningBanner(),
                  ],
                  const SizedBox(height: 18),
                  if (dashboard.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 32),
                      child: DayFlowEmptyState(
                        icon: Icons.wb_sunny_outlined,
                        title: AppStrings.homeEmptyTitle,
                        subtitle: AppStrings.homeEmptySubtitle,
                        actionLabel: AppStrings.createFirstSchedule,
                        onAction: () => context.push('/schedule/create'),
                      ),
                    )
                  else ...[
                    AnimatedFadeSlide(
                      index: 0,
                      child: _DailyProgressCard(dashboard: dashboard),
                    ),
                    const SizedBox(height: 18),
                    AnimatedFadeSlide(
                      index: 1,
                      child: _QuickActionsRow(
                        onAddTask: () => context.push('/schedule/create'),
                        onViewSchedule: () => context.go('/schedule'),
                        onViewMonitoring: () => context.go('/monitoring'),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      AppStrings.upcomingActivities,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 10),
                    if (dashboard.upcomingPending.isEmpty)
                      DayFlowCard(
                        child: Text(
                          AppStrings.noUpcomingActivities,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      )
                    else
                      ...dashboard.upcomingPending.map(
                        (occ) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: OccurrenceCard(
                            occurrence: occ,
                            isFutureDate: false,
                            onTap: () => showOccurrenceDetailSheet(
                              context: context,
                              occurrence: occ,
                              isFutureDate: false,
                              onMarkCompleted: (allow) =>
                                  _handleComplete(occ, allowPastEdit: allow),
                              onMarkSkipped: (r, allow) =>
                                  _handleSkip(occ, r, allowPastEdit: allow),
                              onViewScheduleDetails: () => context.push(
                                '/schedule/details/${occ.scheduleId}',
                              ),
                            ),
                            onQuickComplete: () => _handleComplete(occ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    Text(
                      AppStrings.todaysSchedule,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 10),
                    ...dashboard.todayOccurrences.map(
                      (occ) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: OccurrenceCard(
                          occurrence: occ,
                          isFutureDate: false,
                          onTap: () => showOccurrenceDetailSheet(
                            context: context,
                            occurrence: occ,
                            isFutureDate: false,
                            onMarkCompleted: (allow) =>
                                _handleComplete(occ, allowPastEdit: allow),
                            onMarkSkipped: (r, allow) =>
                                _handleSkip(occ, r, allowPastEdit: allow),
                            onViewScheduleDetails: () => context.push(
                              '/schedule/details/${occ.scheduleId}',
                            ),
                          ),
                          onQuickComplete: () => _handleComplete(occ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({
    required this.greeting,
    required this.displayName,
    required this.formattedDate,
    required this.onProfileTap,
  });

  final String greeting;
  final String displayName;
  final String formattedDate;
  final VoidCallback onProfileTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.dayFlowColors;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$greeting, $displayName',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 4),
              Text(
                formattedDate,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
        Semantics(
          label: 'Open Profile',
          button: true,
          child: InkWell(
            onTap: onProfileTap,
            borderRadius: BorderRadius.circular(24),
            child: Container(
              width: AppConstants.minTouchTargetSize,
              height: AppConstants.minTouchTargetSize,
              decoration: BoxDecoration(
                color: colors.accent.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.person_rounded, color: colors.accent),
            ),
          ),
        ),
      ],
    );
  }
}

class _DailyProgressCard extends StatelessWidget {
  const _DailyProgressCard({required this.dashboard});

  final HomeDashboardState dashboard;

  @override
  Widget build(BuildContext context) {
    final pct = (dashboard.progressRatio * 100).round();
    return DayFlowCard(
      isFeature: true,
      child: Row(
        children: [
          ProgressRing(
            progress: dashboard.progressRatio,
            centerText: '$pct%',
            semanticLabel: 'Daily progress $pct percent',
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.dailyProgress,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 14,
                  runSpacing: 6,
                  children: [
                    _StatPill(
                      label: 'Completed',
                      value: '${dashboard.completedCount}',
                    ),
                    _StatPill(
                      label: 'Remaining',
                      value: '${dashboard.remainingCount}',
                    ),
                    _StatPill(
                      label: 'Total',
                      value: '${dashboard.totalScheduledExcludingSkipped}',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: Theme.of(context).textTheme.titleMedium),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}

class _QuickActionsRow extends StatelessWidget {
  const _QuickActionsRow({
    required this.onAddTask,
    required this.onViewSchedule,
    required this.onViewMonitoring,
  });

  final VoidCallback onAddTask;
  final VoidCallback onViewSchedule;
  final VoidCallback onViewMonitoring;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppStrings.quickActions,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _QuickActionTile(
                icon: Icons.add_task_rounded,
                label: AppStrings.addTask,
                onTap: onAddTask,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _QuickActionTile(
                icon: Icons.calendar_month_rounded,
                label: AppStrings.viewFullSchedule,
                onTap: onViewSchedule,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _QuickActionTile(
                icon: Icons.insights_rounded,
                label: AppStrings.viewMonitoring,
                onTap: onViewMonitoring,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.dayFlowColors;
    return DayFlowCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      semanticLabel: label,
      child: Column(
        children: [
          Icon(icon, color: colors.accent, size: 22),
          const SizedBox(height: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: colors.primaryText,
                ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _ClockWarningBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.dayFlowColors;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.pending.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.pending.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Icon(Icons.schedule_rounded, color: colors.pending),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Device clock appears earlier than your last verified check. Historical records were not modified.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colors.primaryText,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
