import 'package:daysflow/core/constants/app_constants.dart';
import 'package:daysflow/core/l10n/app_strings.dart';
import 'package:daysflow/core/theme/app_colors.dart';
import 'package:daysflow/core/time/date_time_utils.dart';
import 'package:daysflow/core/widgets/dayflow_card.dart';
import 'package:daysflow/core/widgets/status_chip.dart';
import 'package:daysflow/domain/entities/task_category.dart';
import 'package:daysflow/domain/entities/task_occurrence.dart';
import 'package:material_ui/material_ui.dart';

class OccurrenceCard extends StatelessWidget {
  const OccurrenceCard({
    super.key,
    required this.occurrence,
    required this.isFutureDate,
    required this.onTap,
    this.onLongPress,
    this.onQuickComplete,
  });

  final TaskOccurrence occurrence;
  final bool isFutureDate;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onQuickComplete;

  @override
  Widget build(BuildContext context) {
    final colors = context.dayFlowColors;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final category = TaskCategory.byId(occurrence.categorySnapshotId);
    final isCompleted = occurrence.status == OccurrenceStatus.completed;
    final canQuickComplete = !isFutureDate &&
        (occurrence.status == OccurrenceStatus.pending ||
            occurrence.status == OccurrenceStatus.missed);

    return DayFlowCard(
      onTap: onTap,
      onLongPress: onLongPress,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      semanticLabel:
          '${occurrence.scheduleTitleSnapshot}, ${DateTimeUtils.formatTimeRange(occurrence.scheduledStartMinutes, occurrence.scheduledEndMinutes)}, ${category.name}, ${occurrence.status.name}',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 4,
            height: 44,
            decoration: BoxDecoration(
              color: category.color,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  occurrence.scheduleTitleSnapshot,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        decoration: isCompleted
                            ? TextDecoration.lineThrough
                            : TextDecoration.none,
                        color: isCompleted
                            ? colors.secondaryText
                            : colors.primaryText,
                      ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  '${DateTimeUtils.formatTimeRange(occurrence.scheduledStartMinutes, occurrence.scheduledEndMinutes)} • ${category.name}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 8),
                StatusChip(
                  status: occurrence.status,
                  isLate: occurrence.isLate,
                  compact: true,
                ),
              ],
            ),
          ),
          if (onQuickComplete != null) ...[
            const SizedBox(width: 6),
            SizedBox(
              width: AppConstants.minTouchTargetSize,
              height: AppConstants.minTouchTargetSize,
              child: IconButton(
                onPressed: canQuickComplete ? onQuickComplete : null,
                tooltip: canQuickComplete
                    ? AppStrings.markComplete
                    : 'Cannot complete future task',
                icon: AnimatedSwitcher(
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 220),
                  transitionBuilder: (child, anim) =>
                      ScaleTransition(scale: anim, child: child),
                  child: Icon(
                    isCompleted
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    key: ValueKey(isCompleted),
                    color: isCompleted
                        ? colors.completed
                        : (canQuickComplete ? colors.accent : colors.border),
                    size: 26,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
