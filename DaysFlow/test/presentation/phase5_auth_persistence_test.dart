import 'package:daysflow/core/l10n/app_strings.dart';
import 'package:daysflow/core/time/clock.dart';
import 'package:daysflow/data/database/app_database.dart';
import 'package:daysflow/data/services/notification_service.dart';
import 'package:daysflow/main.dart';
import 'package:daysflow/presentation/providers/app_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Skips onboarding and shows AppLockScreen when PIN is enabled',
      (tester) async {
    final clock = FixedClock(DateTime(2026, 4, 10, 9, 0));
    final db = AppDatabase(clock: clock);
    db.settings = db.settings.copyWith(
      onboardingCompleted: true,
      appLockEnabled: true,
      appPin: '1234',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          clockProvider.overrideWithValue(clock),
          appDatabaseProvider.overrideWithValue(db),
          notificationServiceProvider.overrideWithValue(
            NotificationService(enabled: false),
          ),
        ],
        child: const DayFlowApp(),
      ),
    );

    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('Unlock ${AppStrings.appName}'), findsOneWidget);

    // Wrong PIN shows error
    for (final d in ['9', '9', '9', '9']) {
      await tester.tap(find.text(d));
      await tester.pump();
    }
    expect(find.text('Incorrect PIN. Try again.'), findsOneWidget);

    // Correct PIN unlocks to Home
    for (final d in ['1', '2', '3', '4']) {
      await tester.tap(find.text(d));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.homeEmptyTitle), findsOneWidget);
  });
}
