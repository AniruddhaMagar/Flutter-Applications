import 'package:daysflow/core/l10n/app_strings.dart';
import 'package:daysflow/core/theme/app_colors.dart';
import 'package:daysflow/domain/entities/task_occurrence.dart';
import 'package:material_ui/material_ui.dart';

/// Accessible status indicator that ALWAYS pairs colour with an icon and label
/// (PRD Section 13.2: "Status is never conveyed by colour alone").
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.status,
    this.isLate = false,
    this.compact = false,
  });

  final OccurrenceStatus status;
  final bool isLate;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = context.dayFlowColors;
    final (Color color, IconData icon, String label) = switch (status) {
      OccurrenceStatus.completed => (
          colors.completed,
          Icons.check_circle_rounded,
          isLate ? AppStrings.statusCompletedLate : AppStrings.statusCompleted,
        ),
      OccurrenceStatus.pending => (
          colors.pending,
          Icons.schedule_rounded,
          AppStrings.statusPending,
        ),
      OccurrenceStatus.skipped => (
          colors.skipped,
          Icons.skip_next_rounded,
          AppStrings.statusSkipped,
        ),
      OccurrenceStatus.missed => (
          colors.missed,
          Icons.cancel_rounded,
          AppStrings.statusMissed,
        ),
    };

    return Semantics(
      label: 'Status: $label',
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 8 : 10,
          vertical: compact ? 4 : 5,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.45)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: compact ? 14 : 16, color: color),
            const SizedBox(width: 5),
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
