import 'package:material_ui/material_ui.dart';

abstract final class AppTheme {
  static const Color ink = Color(0xFF1E3448);
  static const Color mutedInk = Color(0xFF64748B);
  static const Color canvas = Color(0xFFF4F7FA);
  static const Color teal = Color(0xFF17877B);

  static ThemeData get light {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: ink,
      brightness: Brightness.light,
    ).copyWith(
      primary: ink,
      onPrimary: Colors.white,
      secondary: teal,
      onSecondary: Colors.white,
      surface: Colors.white,
      onSurface: ink,
      onSurfaceVariant: mutedInk,
      outline: const Color(0xFFDCE4EB),
      outlineVariant: const Color(0xFFE9EEF3),
      primaryContainer: const Color(0xFFE7EEF5),
      onPrimaryContainer: ink,
      secondaryContainer: const Color(0xFFE4F3F0),
      onSecondaryContainer: const Color(0xFF145C54),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: canvas,
      dividerColor: colorScheme.outlineVariant,
      textTheme: Typography.material2021().black.apply(
        bodyColor: ink,
        displayColor: ink,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }
}
