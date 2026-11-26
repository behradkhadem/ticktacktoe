import 'package:flutter/material.dart';

abstract final class AppTheme {
  static final dark = _buildDarkTheme();

  static ThemeData _buildDarkTheme() {
    const ink = Color(0xFF11161C);
    const teal = Color(0xFF70E3CF);
    const amber = Color(0xFFFFCA7B);
    final colors = ColorScheme.fromSeed(
      seedColor: teal,
      brightness: Brightness.dark,
      surface: ink,
      surfaceContainerLow: const Color(0xFF19222B),
      surfaceContainerHigh: const Color(0xFF263442),
      primary: teal,
      onPrimary: const Color(0xFF07372F),
      primaryContainer: const Color(0xFF173E39),
      onPrimaryContainer: const Color(0xFFB4FAEC),
      tertiary: amber,
      onSurface: const Color(0xFFF1F5F8),
      onSurfaceVariant: const Color(0xFFBCC8D1),
      outline: const Color(0xFF8496A3),
      outlineVariant: const Color(0xFF586B7B),
    );
    final base = ThemeData(useMaterial3: true, colorScheme: colors);
    return base.copyWith(
      scaffoldBackgroundColor: colors.surface,
      appBarTheme: AppBarThemeData(
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
      ),
      textTheme: base.textTheme.copyWith(
        headlineLarge: base.textTheme.headlineLarge?.copyWith(
          fontWeight: FontWeight.w800,
        ),
        headlineSmall: base.textTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        displaySmall: base.textTheme.displaySmall?.copyWith(
          fontWeight: FontWeight.w800,
        ),
      ),
      filledButtonTheme: const FilledButtonThemeData(
        style: ButtonStyle(minimumSize: WidgetStatePropertyAll(Size(48, 48))),
      ),
      outlinedButtonTheme: const OutlinedButtonThemeData(
        style: ButtonStyle(minimumSize: WidgetStatePropertyAll(Size(48, 48))),
      ),
      textButtonTheme: const TextButtonThemeData(
        style: ButtonStyle(minimumSize: WidgetStatePropertyAll(Size(48, 48))),
      ),
    );
  }
}
