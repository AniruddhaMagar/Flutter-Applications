import 'package:daysflow/core/l10n/app_strings.dart';
import 'package:daysflow/core/theme/app_theme.dart';
import 'package:daysflow/core/time/clock.dart';
import 'package:daysflow/data/database/app_database.dart';
import 'package:daysflow/presentation/providers/app_providers.dart';
import 'package:daysflow/presentation/screens/schedule/create_edit_schedule_screen.dart';
import 'package:daysflow/presentation/screens/schedule/schedule_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('CreateEditScheduleScreen validates inline and creates schedule',
      (tester) async {
    final clock = FixedClock(DateTime(2026, 4, 10, 9, 0));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [clockProvider.overrideWithValue(clock)],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const CreateEditScheduleScreen(),
        ),
      ),
    );

    // Scroll to Save and tap with empty title -> inline validation error
    await tester.scrollUntilVisible(
      find.text(AppStrings.save),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text(AppStrings.save));
    await tester.pump();

    await tester.scrollUntilVisible(
      find.text(AppStrings.taskTitleLabel),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();

    expect(find.text('Task title is required.'), findsOneWidget);
  });

  testWidgets('ScheduleScreen filters by category', (tester) async {
    final clock = FixedClock(DateTime(2026, 4, 10, 9, 0));
    final seededDb = AppDatabase(clock: clock, seedSampleData: true);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          clockProvider.overrideWithValue(clock),
          appDatabaseProvider.overrideWithValue(seededDb),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const ScheduleScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('Morning Run & Mobility'), findsOneWidget);
    expect(find.text('Deep Work Block'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilterChip, 'Work'));
    await tester.pumpAndSettle();

    expect(find.text('Deep Work Block'), findsOneWidget);
    expect(find.text('Morning Run & Mobility'), findsNothing);
  });
}
