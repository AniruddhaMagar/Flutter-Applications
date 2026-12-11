import 'package:material_ui/material_ui.dart';

/// Exact colour tokens from PRD Section 13.2.
/// Screens must consume these via `Theme.of(context)` / `context.dayFlowColors`,
/// never by hard-coding hex values.
@immutable
class DayFlowColors extends ThemeExtension<DayFlowColors> {
  const DayFlowColors({
    required this.background,
    required this.surface,
    required this.elevatedSurface,
    required this.brandPrimary,
    required this.accent,
    required this.primaryText,
    required this.secondaryText,
    required this.border,
    required this.completed,
    required this.pending,
    required this.missed,
    required this.skipped,
  });

  final Color background;
  final Color surface;
  final Color elevatedSurface;
  final Color brandPrimary;
  final Color accent;
  final Color primaryText;
  final Color secondaryText;
  final Color border;
  final Color completed;
  final Color pending;
  final Color missed;
  final Color skipped;

  static const light = DayFlowColors(
    background: Color(0xFFF5F6FA),
    surface: Color(0xFFFFFFFF),
    elevatedSurface: Color(0xFFFFFFFF),
    brandPrimary: Color(0xFF172554),
    accent: Color(0xFF8B7CF6),
    primaryText: Color(0xFF172033),
    secondaryText: Color(0xFF667085),
    border: Color(0xFFE5E7EB),
    completed: Color(0xFF16A085),
    pending: Color(0xFFF4B860),
    missed: Color(0xFFE76F7A),
    skipped: Color(0xFF64748B),
  );

  /// Dark theme tokens with adjusted status colours to preserve >= 4.5:1 contrast
  /// against `#101426` and `#1A2138` surfaces (PRD 13.2).
  static const dark = DayFlowColors(
    background: Color(0xFF101426),
    surface: Color(0xFF1A2138),
    elevatedSurface: Color(0xFF232C46),
    brandPrimary: Color(0xFFA99BFF),
    accent: Color(0xFFB5A9FF),
    primaryText: Color(0xFFF5F6FA),
    secondaryText: Color(0xFFAAB2C5),
    border: Color(0xFF343D57),
    completed: Color(0xFF2ED3B7),
    pending: Color(0xFFF7C97E),
    missed: Color(0xFFF28B94),
    skipped: Color(0xFF94A3B8),
  );

  @override
  DayFlowColors copyWith({
    Color? background,
    Color? surface,
    Color? elevatedSurface,
    Color? brandPrimary,
    Color? accent,
    Color? primaryText,
    Color? secondaryText,
    Color? border,
    Color? completed,
    Color? pending,
    Color? missed,
    Color? skipped,
  }) {
    return DayFlowColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      elevatedSurface: elevatedSurface ?? this.elevatedSurface,
      brandPrimary: brandPrimary ?? this.brandPrimary,
      accent: accent ?? this.accent,
      primaryText: primaryText ?? this.primaryText,
      secondaryText: secondaryText ?? this.secondaryText,
      border: border ?? this.border,
      completed: completed ?? this.completed,
      pending: pending ?? this.pending,
      missed: missed ?? this.missed,
      skipped: skipped ?? this.skipped,
    );
  }

  @override
  DayFlowColors lerp(ThemeExtension<DayFlowColors>? other, double t) {
    if (other is! DayFlowColors) return this;
    return DayFlowColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      elevatedSurface: Color.lerp(elevatedSurface, other.elevatedSurface, t)!,
      brandPrimary: Color.lerp(brandPrimary, other.brandPrimary, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      primaryText: Color.lerp(primaryText, other.primaryText, t)!,
      secondaryText: Color.lerp(secondaryText, other.secondaryText, t)!,
      border: Color.lerp(border, other.border, t)!,
      completed: Color.lerp(completed, other.completed, t)!,
      pending: Color.lerp(pending, other.pending, t)!,
      missed: Color.lerp(missed, other.missed, t)!,
      skipped: Color.lerp(skipped, other.skipped, t)!,
    );
  }
}

extension DayFlowThemeContext on BuildContext {
  DayFlowColors get dayFlowColors =>
      Theme.of(this).extension<DayFlowColors>() ?? DayFlowColors.light;
}
