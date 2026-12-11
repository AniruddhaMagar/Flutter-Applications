import 'package:daysflow/core/l10n/app_strings.dart';
import 'package:daysflow/core/theme/app_theme.dart';
import 'package:daysflow/core/time/clock.dart';
import 'package:daysflow/core/widgets/status_chip.dart';
import 'package:daysflow/data/database/app_database.dart';
import 'package:daysflow/data/services/notification_service.dart';
import 'package:daysflow/domain/entities/task_occurrence.dart';
import 'package:daysflow/main.dart';
import 'package:daysflow/presentation/providers/app_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Splash navigates to Onboarding, then Home 5-tab shell',
      (tester) async {
    final fixedClock = FixedClock(DateTime(2026, 4, 10, 13, 0));
    final testDb = AppDatabase(clock: fixedClock);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          clockProvider.overrideWithValue(fixedClock),
          appDatabaseProvider.overrideWithValue(testDb),
          notificationServiceProvider.overrideWithValue(
            NotificationService(enabled: false),
          ),
        ],
        child: const DayFlowApp(),
      ),
    );

    expect(find.text(AppStrings.appName), findsOneWidget);

    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text(AppStrings.onboardingSlide1Title), findsOneWidget);

    await tester.tap(find.text(AppStrings.skip));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.notNow), findsOneWidget);
    await tester.tap(find.text(AppStrings.notNow));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.homeEmptyTitle), findsOneWidget);
    expect(find.text(AppStrings.createFirstSchedule), findsOneWidget);
    expect(find.text(AppStrings.navSchedule), findsOneWidget);
    expect(find.text(AppStrings.navMonitoring), findsOneWidget);
    expect(find.text(AppStrings.navReports), findsOneWidget);
    expect(find.text(AppStrings.navProfile), findsOneWidget);

    await tester.tap(find.text(AppStrings.navSchedule));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.createSchedule), findsAtLeastNWidgets(1));

    await tester.tap(find.text(AppStrings.navMonitoring));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.daily), findsOneWidget);

    await tester.tap(find.text(AppStrings.navReports));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.reportsTitle), findsAtLeastNWidgets(1));

    await tester.tap(find.text(AppStrings.navProfile));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.appearance), findsOneWidget);
  });

  testWidgets('StatusChip always renders icon and label in dark theme & 1.5x text',
      (tester) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const Scaffold(
            body: Column(
              children: [
                StatusChip(status: OccurrenceStatus.completed),
                StatusChip(status: OccurrenceStatus.pending),
                StatusChip(status: OccurrenceStatus.skipped),
                StatusChip(status: OccurrenceStatus.missed),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text(AppStrings.statusCompleted), findsOneWidget);
    expect(find.text(AppStrings.statusPending), findsOneWidget);
    expect(find.text(AppStrings.statusSkipped), findsOneWidget);
    expect(find.text(AppStrings.statusMissed), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    expect(find.byIcon(Icons.schedule_rounded), findsOneWidget);
    expect(find.byIcon(Icons.skip_next_rounded), findsOneWidget);
    expect(find.byIcon(Icons.cancel_rounded), findsOneWidget);
  });
}
