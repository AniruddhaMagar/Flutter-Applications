import 'package:daysflow/core/l10n/app_strings.dart';
import 'package:daysflow/core/theme/app_colors.dart';
import 'package:daysflow/core/time/date_time_utils.dart';
import 'package:daysflow/core/widgets/dayflow_button.dart';
import 'package:daysflow/core/widgets/dayflow_text_field.dart';
import 'package:daysflow/core/widgets/status_chip.dart';
import 'package:daysflow/domain/entities/task_category.dart';
import 'package:daysflow/domain/entities/task_occurrence.dart';
import 'package:daysflow/presentation/providers/app_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> showOccurrenceDetailSheet({
  required BuildContext context,
  required TaskOccurrence occurrence,
  required bool isFutureDate,
  required void Function(bool allowPastEdit) onMarkCompleted,
  required void Function(String? reason, bool allowPastEdit) onMarkSkipped,
  required VoidCallback onViewScheduleDetails,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => _OccurrenceDetailSheet(
      occurrence: occurrence,
      isFutureDate: isFutureDate,
      onMarkCompleted: (allowPastEdit) {
        Navigator.of(ctx).pop();
        onMarkCompleted(allowPastEdit);
      },
      onMarkSkipped: (reason, allowPastEdit) {
        Navigator.of(ctx).pop();
        onMarkSkipped(reason, allowPastEdit);
      },
      onViewScheduleDetails: () {
        Navigator.of(ctx).pop();
        onViewScheduleDetails();
      },
    ),
  );
}

class _OccurrenceDetailSheet extends ConsumerStatefulWidget {
  const _OccurrenceDetailSheet({
    required this.occurrence,
    required this.isFutureDate,
    required this.onMarkCompleted,
    required this.onMarkSkipped,
    required this.onViewScheduleDetails,
  });

  final TaskOccurrence occurrence;
  final bool isFutureDate;
  final void Function(bool allowPastEdit) onMarkCompleted;
  final void Function(String? reason, bool allowPastEdit) onMarkSkipped;
  final VoidCallback onViewScheduleDetails;

  @override
  ConsumerState<_OccurrenceDetailSheet> createState() =>
      _OccurrenceDetailSheetState();
}

class _OccurrenceDetailSheetState
    extends ConsumerState<_OccurrenceDetailSheet> {
  final _skipReasonController = TextEditingController();
  bool _showSkipForm = false;
  bool _unlockedPastEdit = false;

  @override
  void dispose() {
    _skipReasonController.dispose();
    super.dispose();
  }

  Future<void> _confirmEditPastRecord() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit past record?'),
        content: const Text(
          'This occurrence is older than 48 hours and locked by default. Editing it will update your historical record.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Edit past record'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      setState(() => _unlockedPastEdit = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final occ = widget.occurrence;
    final category = TaskCategory.byId(occ.categorySnapshotId);
    final colors = context.dayFlowColors;
    final eligibility =
        ref.watch(occurrenceStatusUseCaseProvider).checkEligibility(occ);

    final isFuture = widget.isFutureDate || eligibility.isFuture;
    final isLocked = eligibility.isLockedOlderThan48h && !_unlockedPastEdit;
    final canAct = !isFuture &&
        !isLocked &&
        (occ.status == OccurrenceStatus.pending ||
            occ.status == OccurrenceStatus.missed);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: category.color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(category.icon, color: category.color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        occ.scheduleTitleSnapshot,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${occ.occurrenceDate} • ${DateTimeUtils.formatTimeRange(occ.scheduledStartMinutes, occ.scheduledEndMinutes)}',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            StatusChip(status: occ.status, isLate: occ.isLate),
            if (occ.skipReason != null && occ.skipReason!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Skip reason: ${occ.skipReason}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
            if (isFuture) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.elevatedSurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colors.border),
                ),
                child: Text(
                  'Future occurrences cannot be completed or skipped early.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ] else if (isLocked) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.elevatedSurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'This record is older than 48 hours and locked.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 10),
                    DayFlowSecondaryButton(
                      label: 'Edit past record',
                      icon: Icons.lock_open_rounded,
                      onPressed: _confirmEditPastRecord,
                    ),
                  ],
                ),
              ),
            ],
            if (_showSkipForm) ...[
              const SizedBox(height: 16),
              DayFlowTextField(
                controller: _skipReasonController,
                label: 'Reason for skipping (optional)',
                hint: 'e.g. Travel, rest day, conflict',
                maxLength: 140,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DayFlowSecondaryButton(
                      label: AppStrings.cancel,
                      onPressed: () => setState(() => _showSkipForm = false),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DayFlowPrimaryButton(
                      label: 'Confirm Skip',
                      onPressed: () => widget.onMarkSkipped(
                        _skipReasonController.text.trim(),
                        _unlockedPastEdit,
                      ),
                    ),
                  ),
                ],
              ),
            ] else if (canAct) ...[
              const SizedBox(height: 20),
              DayFlowPrimaryButton(
                label: occ.status == OccurrenceStatus.missed
                    ? 'Complete Late'
                    : AppStrings.markComplete,
                icon: Icons.check_rounded,
                onPressed: () => widget.onMarkCompleted(_unlockedPastEdit),
              ),
              if (occ.status == OccurrenceStatus.pending) ...[
                const SizedBox(height: 10),
                DayFlowSecondaryButton(
                  label: AppStrings.statusSkipped,
                  icon: Icons.skip_next_rounded,
                  onPressed: () => setState(() => _showSkipForm = true),
                ),
              ],
            ],
            const SizedBox(height: 10),
            Center(
              child: TextButton.icon(
                onPressed: widget.onViewScheduleDetails,
                icon: const Icon(Icons.open_in_new_rounded, size: 18),
                label: const Text('View Schedule Details'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
