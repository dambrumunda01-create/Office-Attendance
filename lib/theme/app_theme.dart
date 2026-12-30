import 'package:material_ui/material_ui.dart';

/// Exact dark navy & teal color palette matched to the reference screenshots.
abstract final class AppColors {
  // Core surfaces
  static const Color background = Color(0xFF030617);
  static const Color headerBackground = Color(0xFF0B1222);
  static const Color navBarBackground = Color(0xFF0B1222);
  static const Color cardBackground = Color(0xFF0F172A);
  static const Color cardElevated = Color(0xFF151F35);
  static const Color inputBackground = Color(0xFF192234);
  static const Color unmarkedCell = Color(0xFF1E293B);

  // Borders & dividers
  static const Color borderSubtle = Color(0xFF1E293B);
  static const Color borderMedium = Color(0xFF2B3A55);
  static const Color divider = Color(0xFF172133);

  // Brand teal accent
  static const Color tealPrimary = Color(0xFF14C2AA);
  static const Color tealButton = Color(0xFF14B8A6);
  static const Color tealBadge = Color(0xFF009B86);
  static const Color tealDisabled = Color(0xFF0C5852);
  static const Color tealPillBg = Color(0xFF0E2F36);
  static const Color tealLabel = Color(0xFF2DD4BF);
  static const Color tealBorder = Color(0xFF14B8A6);

  // Text colors
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF64748B);
  static const Color textFutureDay = Color(0xFF475569);
  static const Color textOnTeal = Color(0xFF042220);

  // Status accent colors (Calendar fills & dots)
  static const Color present = Color(0xFF00BF83);
  static const Color presentBtnBg = Color(0xFF0B2A2C);
  static const Color presentBtnBorder = Color(0xFF0A6B58);
  static const Color presentText = Color(0xFF2CE3A7);

  static const Color leave = Color(0xFFFA3F45);
  static const Color leaveBtnBg = Color(0xFF2B1826);
  static const Color leaveBtnBorder = Color(0xFF7D2A37);
  static const Color leaveText = Color(0xFFFF7A80);

  static const Color halfDay = Color(0xFFF9B608);
  static const Color halfDayBtnBg = Color(0xFF292519);
  static const Color halfDayBtnBorder = Color(0xFF7D6214);
  static const Color halfDayText = Color(0xFFFCCB42);
  static const Color halfDayOnFill = Color(0xFF1E1907);

  static const Color wfh = Color(0xFF2B7FFF);
  static const Color wfhBtnBg = Color(0xFF122342);
  static const Color wfhBtnBorder = Color(0xFF22509C);
  static const Color wfhText = Color(0xFF6AA6FF);

  static const Color holiday = Color(0xFF8C9BAE);
  static const Color holidayCell = Color(0xFF8F9DB0);
  static const Color holidayBtnBg = Color(0xFF192436);
  static const Color holidayBtnBorder = Color(0xFF3E4E68);
  static const Color holidayText = Color(0xFFCBD5E1);
}

abstract final class AppTheme {
  static ThemeData get darkTheme {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.background,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.tealPrimary,
        onPrimary: AppColors.textOnTeal,
        secondary: AppColors.tealLabel,
        onSecondary: AppColors.textOnTeal,
        surface: AppColors.cardBackground,
        onSurface: AppColors.textPrimary,
        error: AppColors.leave,
        onError: Colors.white,
        outline: AppColors.borderMedium,
      ),
      dividerColor: AppColors.divider,
      cardTheme: CardThemeData(
        color: AppColors.cardBackground,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.borderSubtle, width: 1),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.cardElevated,
        contentTextStyle: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.borderMedium),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.borderMedium),
        ),
        titleTextStyle: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
        contentTextStyle: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 14,
          height: 1.45,
        ),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: AppColors.cardBackground,
        headerBackgroundColor: AppColors.headerBackground,
        headerForegroundColor: AppColors.textPrimary,
        surfaceTintColor: Colors.transparent,
        dayForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.textOnTeal;
          }
          if (states.contains(WidgetState.disabled)) {
            return AppColors.textFutureDay;
          }
          return AppColors.textPrimary;
        }),
        dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.tealPrimary;
          }
          return Colors.transparent;
        }),
        todayBorder: const BorderSide(color: AppColors.tealPrimary, width: 1.5),
        todayForegroundColor: const WidgetStatePropertyAll(AppColors.tealLabel),
        yearForegroundColor: const WidgetStatePropertyAll(AppColors.textPrimary),
        weekdayStyle: const TextStyle(
          color: AppColors.textMuted,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.borderMedium),
        ),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: AppColors.cardBackground,
        dialBackgroundColor: AppColors.inputBackground,
        dialHandColor: AppColors.tealPrimary,
        dialTextColor: WidgetStateColor.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.textOnTeal;
          }
          return AppColors.textPrimary;
        }),
        hourMinuteColor: WidgetStateColor.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.tealPillBg;
          }
          return AppColors.inputBackground;
        }),
        hourMinuteTextColor: WidgetStateColor.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.tealLabel;
          }
          return AppColors.textPrimary;
        }),
        dayPeriodColor: WidgetStateColor.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.tealPillBg;
          }
          return AppColors.inputBackground;
        }),
        dayPeriodTextColor: WidgetStateColor.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.tealLabel;
          }
          return AppColors.textSecondary;
        }),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.borderMedium),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.textOnTeal;
          }
          return AppColors.textSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.tealPrimary;
          }
          return AppColors.inputBackground;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Colors.transparent;
          }
          return AppColors.borderMedium;
        }),
      ),
    );
  }
}
