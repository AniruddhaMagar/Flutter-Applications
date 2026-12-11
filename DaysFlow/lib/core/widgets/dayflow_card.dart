import 'package:daysflow/core/constants/app_constants.dart';
import 'package:daysflow/core/theme/app_colors.dart';
import 'package:material_ui/material_ui.dart';

class DayFlowCard extends StatefulWidget {
  const DayFlowCard({
    super.key,
    required this.child,
    this.isFeature = false,
    this.padding,
    this.onTap,
    this.onLongPress,
    this.semanticLabel,
  });

  final Widget child;
  final bool isFeature;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final String? semanticLabel;

  @override
  State<DayFlowCard> createState() => _DayFlowCardState();
}

class _DayFlowCardState extends State<DayFlowCard> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (widget.onTap == null && widget.onLongPress == null) return;
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.dayFlowColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final radius = widget.isFeature
        ? AppConstants.featureCardRadius
        : AppConstants.cardRadius;

    final shadowAlpha = widget.isFeature
        ? (isDark ? 0.28 : 0.07)
        : (isDark ? 0.18 : 0.035);
    final blur = widget.isFeature ? 20.0 : 10.0;
    final yOffset = widget.isFeature ? 8.0 : 3.0;

    final card = AnimatedScale(
      scale: _pressed && !reduceMotion ? 0.985 : 1.0,
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 120),
      curve: Curves.easeOutCubic,
      child: AnimatedContainer(
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          color: widget.isFeature ? colors.elevatedSurface : colors.surface,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(
            color: colors.border.withValues(alpha: isDark ? 0.9 : 0.75),
          ),
          boxShadow: [
            BoxShadow(
              color: colors.primaryText.withValues(alpha: shadowAlpha),
              blurRadius: blur,
              offset: Offset(0, yOffset),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(radius),
          child: InkWell(
            onTap: widget.onTap,
            onLongPress: widget.onLongPress,
            onTapDown: (_) => _setPressed(true),
            onTapUp: (_) => _setPressed(false),
            onTapCancel: () => _setPressed(false),
            borderRadius: BorderRadius.circular(radius),
            child: Padding(
              padding:
                  widget.padding ?? const EdgeInsets.all(AppConstants.cardPadding),
              child: widget.child,
            ),
          ),
        ),
      ),
    );

    if (widget.semanticLabel == null) return card;
    return Semantics(
      label: widget.semanticLabel,
      button: widget.onTap != null,
      child: card,
    );
  }
}
