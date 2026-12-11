import 'package:daysflow/core/theme/app_theme.dart';
import 'package:daysflow/core/time/clock.dart';
import 'package:daysflow/data/database/app_database.dart';
import 'package:daysflow/domain/entities/task_occurrence.dart';
import 'package:daysflow/presentation/providers/app_providers.dart';
import 'package:daysflow/presentation/screens/home/home_screen.dart';
import 'package:daysflow/presentation/widgets/occurrence_detail_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('HomeScreen warns when device clock is earlier than lastEvaluatedAt',
      (tester) async {
    final clock = FixedClock(DateTime(2026, 4, 10, 9, 0));
    final db = AppDatabase(clock: clock);
    db.settings = db.settings.copyWith(
      lastEvaluatedAt: DateTime(2026, 4, 12, 9, 0),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          clockProvider.overrideWithValue(clock),
          appDatabaseProvider.overrideWithValue(db),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const HomeScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(
      find.textContaining('Device clock appears earlier'),
      findsOneWidget,
    );
  });

  testWidgets('OccurrenceDetailSheet locks records > 48h and unlocks after confirmation',
      (tester) async {
    final clock = FixedClock(DateTime(2026, 4, 10, 12, 0));
    final oldOcc = TaskOccurrence(
      id: 'occ_old',
      scheduleId: 'sch_1',
      occurrenceDate: '2026-04-07',
      scheduledStartMinutes: 540,
      scheduledEndMinutes: 600,
      status: OccurrenceStatus.missed,
      scheduleTitleSnapshot: 'Old Study',
      categorySnapshotId: 'study',
      createdAt: DateTime(2026, 4, 1),
      updatedAt: DateTime(2026, 4, 7),
    );

    bool? completedWithPastEdit;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [clockProvider.overrideWithValue(clock)],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () => showOccurrenceDetailSheet(
                  context: ctx,
                  occurrence: oldOcc,
                  isFutureDate: false,
                  onMarkCompleted: (allow) => completedWithPastEdit = allow,
                  onMarkSkipped: (_, _) {},
                  onViewScheduleDetails: () {},
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(
      find.text('This record is older than 48 hours and locked.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Edit past record'));
    await tester.pumpAndSettle();

    expect(find.text('Edit past record?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Edit past record'));
    await tester.pumpAndSettle();

    expect(find.text('Complete Late'), findsOneWidget);
    await tester.tap(find.text('Complete Late'));
    await tester.pumpAndSettle();

    expect(completedWithPastEdit, isTrue);
  });
}
