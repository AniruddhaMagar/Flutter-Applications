import 'package:daysflow/core/l10n/app_strings.dart';
import 'package:material_ui/material_ui.dart';

Future<void> showMetricExplanationSheet({
  required BuildContext context,
  required String title,
  required String formula,
  required String details,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(ctx).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            AppStrings.howCalculated,
            style: Theme.of(ctx).textTheme.labelMedium,
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(ctx).colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              formula,
              style: Theme.of(ctx).textTheme.titleSmall,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            details,
            style: Theme.of(ctx).textTheme.bodyMedium,
          ),
        ],
      ),
    ),
  );
}
