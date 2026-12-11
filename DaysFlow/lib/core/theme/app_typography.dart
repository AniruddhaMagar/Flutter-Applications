import 'package:daysflow/core/theme/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Typography scale following PRD Section 13.3:
/// - Headings: 26–28 px bold
/// - Section headings: 20 px semibold
/// - Card headings: 16–18 px semibold
/// - Body: 14–16 px
/// - Labels: 11–12 px medium
class AppTypography {
  const AppTypography._();

  static const String fontFamily = 'Inter';
  static const List<String> fontFallback = ['Roboto', 'sans-serif'];

  static TextTheme buildTextTheme(DayFlowColors colors) {
    return TextTheme(
      headlineLarge: TextStyle(
        fontFamily: fontFamily,
        fontFamilyFallback: fontFallback,
        fontSize: 28,
        fontWeight: FontWeight.w700,
        height: 1.25,
        color: colors.primaryText,
      ),
      headlineMedium: TextStyle(
        fontFamily: fontFamily,
        fontFamilyFallback: fontFallback,
        fontSize: 26,
        fontWeight: FontWeight.w700,
        height: 1.25,
        color: colors.primaryText,
      ),
      titleLarge: TextStyle(
        fontFamily: fontFamily,
        fontFamilyFallback: fontFallback,
        fontSize: 20,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: colors.primaryText,
      ),
      titleMedium: TextStyle(
        fontFamily: fontFamily,
        fontFamilyFallback: fontFallback,
        fontSize: 17,
        fontWeight: FontWeight.w600,
        height: 1.35,
        color: colors.primaryText,
      ),
      titleSmall: TextStyle(
        fontFamily: fontFamily,
        fontFamilyFallback: fontFallback,
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 1.35,
        color: colors.primaryText,
      ),
      bodyLarge: TextStyle(
        fontFamily: fontFamily,
        fontFamilyFallback: fontFallback,
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: colors.primaryText,
      ),
      bodyMedium: TextStyle(
        fontFamily: fontFamily,
        fontFamilyFallback: fontFallback,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: colors.secondaryText,
      ),
      labelLarge: TextStyle(
        fontFamily: fontFamily,
        fontFamilyFallback: fontFallback,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.2,
        color: colors.primaryText,
      ),
      labelMedium: TextStyle(
        fontFamily: fontFamily,
        fontFamilyFallback: fontFallback,
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.2,
        color: colors.secondaryText,
      ),
      labelSmall: TextStyle(
        fontFamily: fontFamily,
        fontFamilyFallback: fontFallback,
        fontSize: 11,
        fontWeight: FontWeight.w500,
        height: 1.2,
        color: colors.secondaryText,
      ),
    );
  }
}
