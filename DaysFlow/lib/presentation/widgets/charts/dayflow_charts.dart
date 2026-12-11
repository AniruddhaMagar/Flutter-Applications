import 'dart:math' as math;

import 'package:daysflow/core/theme/app_colors.dart';
import 'package:daysflow/domain/entities/task_category.dart';
import 'package:daysflow/domain/repositories/reports_repository.dart';
import 'package:material_ui/material_ui.dart';

class WeeklyBarChart extends StatelessWidget {
  const WeeklyBarChart({
    super.key,
    required this.summaries,
    required this.onTapDay,
  });

  final List<DailyProgressSummary> summaries;
  final ValueChanged<DailyProgressSummary> onTapDay;

  @override
  Widget build(BuildContext context) {
    final colors = context.dayFlowColors;
    const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return SizedBox(
      height: 180,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(summaries.length, (i) {
          final item = summaries[i];
          final pct = (item.completionPercent ?? 0).clamp(0, 100);
          final label = i < labels.length ? labels[i] : '';
          return Expanded(
            child: Semantics(
              label:
                  '${item.isoDate}: ${item.completionPercent == null ? "No eligible tasks" : "${pct.round()} percent"}',
              button: true,
              child: InkWell(
                onTap: () => onTapDay(item),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        item.completionPercent == null
                            ? '—'
                            : '${pct.round()}%',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                      const SizedBox(height: 6),
                      Expanded(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: FractionallySizedBox(
                            heightFactor: math.max(0.06, pct / 100),
                            widthFactor: 0.72,
                            child: Container(
                              decoration: BoxDecoration(
                                color: item.completionPercent == null
                                    ? colors.border
                                    : colors.accent,
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        label,
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class MonthlyTrendLineChart extends StatelessWidget {
  const MonthlyTrendLineChart({
    super.key,
    required this.summaries,
  });

  final List<DailyProgressSummary> summaries;

  @override
  Widget build(BuildContext context) {
    final colors = context.dayFlowColors;
    final points = summaries
        .map((s) => s.completionPercent)
        .toList();

    return SizedBox(
      height: 150,
      width: double.infinity,
      child: CustomPaint(
        painter: _TrendLinePainter(
          points: points,
          lineColor: colors.accent,
          gridColor: colors.border,
          fillColor: colors.accent.withValues(alpha: 0.12),
        ),
      ),
    );
  }
}

class _TrendLinePainter extends CustomPainter {
  _TrendLinePainter({
    required this.points,
    required this.lineColor,
    required this.gridColor,
    required this.fillColor,
  });

  final List<double?> points;
  final Color lineColor;
  final Color gridColor;
  final Color fillColor;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    for (final factor in [0.0, 0.5, 1.0]) {
      final y = size.height * factor;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    if (points.isEmpty) return;
    final validCoords = <Offset>[];
    final stepX =
        points.length <= 1 ? size.width : size.width / (points.length - 1);

    for (int i = 0; i < points.length; i++) {
      final p = points[i];
      if (p == null) continue;
      final x = i * stepX;
      final y = size.height - (p.clamp(0, 100) / 100) * size.height;
      validCoords.add(Offset(x, y));
    }

    if (validCoords.length < 2) return;

    final path = Path()..moveTo(validCoords.first.dx, validCoords.first.dy);
    for (int i = 1; i < validCoords.length; i++) {
      path.lineTo(validCoords[i].dx, validCoords[i].dy);
    }

    final fillPath = Path.from(path)
      ..lineTo(validCoords.last.dx, size.height)
      ..lineTo(validCoords.first.dx, size.height)
      ..close();

    canvas.drawPath(fillPath, Paint()..color = fillColor);
    canvas.drawPath(
      path,
      Paint()
        ..color = lineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_TrendLinePainter oldDelegate) =>
      oldDelegate.points != points || oldDelegate.lineColor != lineColor;
}

class CategoryPerformanceChart extends StatelessWidget {
  const CategoryPerformanceChart({
    super.key,
    required this.items,
  });

  final List<CategoryPerformanceItem> items;

  @override
  Widget build(BuildContext context) {
    final colors = context.dayFlowColors;
    return Column(
      children: items.map((item) {
        final cat = TaskCategory.byId(item.categoryId);
        final pct = item.completionPercent;
        final ratio = pct == null ? 0.0 : (pct / 100).clamp(0.0, 1.0);
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(cat.icon, size: 16, color: cat.color),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      cat.name,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ),
                  Text(
                    pct == null ? '—' : '${pct.round()}%',
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 8,
                  backgroundColor: colors.border,
                  color: cat.color,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
