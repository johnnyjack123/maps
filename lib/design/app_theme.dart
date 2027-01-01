import 'package:material_ui/material_ui.dart';

import 'app_tokens.dart';

/// The Material theme built from the tokens.
ThemeData buildAppTheme() {
  const colors = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.accent,
    onPrimary: AppColors.onAccent,
    primaryContainer: AppColors.accentSoft,
    onPrimaryContainer: AppColors.onAccentSoft,
    secondary: AppColors.accent,
    onSecondary: AppColors.onAccent,
    secondaryContainer: AppColors.accentSoft,
    onSecondaryContainer: AppColors.onAccentSoft,
    error: AppColors.error,
    onError: AppColors.onAccent,
    surface: AppColors.surface,
    onSurface: AppColors.text,
    onSurfaceVariant: AppColors.textMuted,
    surfaceContainerHighest: AppColors.surfaceMuted,
    outline: AppColors.textMuted,
    outlineVariant: AppColors.border,
    shadow: AppColors.shadow,
  );
  return ThemeData(
    colorScheme: colors,
    fontFamily: AppText.fontFamily,
    scaffoldBackgroundColor: AppColors.mapLand,
    // The map labels have no extra letter spacing either.
    textTheme: const TextTheme(
      headlineMedium: TextStyle(
        fontSize: 28,
        height: 1.2,
        letterSpacing: 0,
        fontWeight: FontWeight.w500,
      ),
      titleLarge: TextStyle(
        fontSize: 22,
        height: 1.25,
        letterSpacing: 0,
        fontWeight: FontWeight.w500,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        height: 1.35,
        letterSpacing: 0,
        fontWeight: FontWeight.w500,
      ),
      bodyLarge: TextStyle(fontSize: 16, height: 1.35, letterSpacing: 0),
      bodyMedium: TextStyle(fontSize: 14, height: 1.4, letterSpacing: 0),
      bodySmall: TextStyle(fontSize: 12, height: 1.4, letterSpacing: 0),
      labelLarge: TextStyle(
        fontSize: 14,
        letterSpacing: 0,
        fontWeight: FontWeight.w500,
      ),
    ).apply(bodyColor: AppColors.text, displayColor: AppColors.text),
    dividerTheme: const DividerThemeData(
      color: AppColors.border,
      space: 1,
      thickness: 1,
    ),
    iconTheme: const IconThemeData(
      color: AppColors.textMuted,
      size: AppSizes.icon,
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    tooltipTheme: const TooltipThemeData(
      waitDuration: Duration(milliseconds: 500),
    ),
  );
}
