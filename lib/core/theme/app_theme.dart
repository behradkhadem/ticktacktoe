import 'package:flutter/material.dart';

import 'app_spacing.dart';

abstract final class AppTheme {
  static final dark = _buildDarkTheme();

  static ThemeData _buildDarkTheme() {
    const ink = Color(0xFF101419);
    const teal = Color(0xFF75E8D0);
    const amber = Color(0xFFFFC479);
    final controlShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSpacing.medium),
    );
    const controlSize = Size(48, 48);
    final colors = ColorScheme.fromSeed(
      seedColor: teal,
      brightness: Brightness.dark,
      surface: ink,
      surfaceContainerLowest: const Color(0xFF0C1014),
      surfaceContainerLow: const Color(0xFF161E25),
      surfaceContainer: const Color(0xFF1C252D),
      surfaceContainerHigh: const Color(0xFF25323C),
      surfaceContainerHighest: const Color(0xFF2D3C47),
      primary: teal,
      onPrimary: const Color(0xFF07372F),
      primaryContainer: const Color(0xFF173E39),
      onPrimaryContainer: const Color(0xFFB4FAEC),
      tertiary: amber,
      onSurface: const Color(0xFFF1F5F8),
      onSurfaceVariant: const Color(0xFFBCC8D1),
      outline: const Color(0xFF8496A3),
      outlineVariant: const Color(0xFF3B4D58),
    );
    final base = ThemeData(useMaterial3: true, colorScheme: colors);
    return base.copyWith(
      scaffoldBackgroundColor: colors.surface,
      appBarTheme: AppBarThemeData(
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        titleTextStyle: base.textTheme.titleLarge?.copyWith(
          color: colors.onSurface,
          fontWeight: FontWeight.w800,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: colors.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.large),
          side: BorderSide(color: colors.outlineVariant),
        ),
      ),
      textTheme: base.textTheme.copyWith(
        displaySmall: base.textTheme.displaySmall?.copyWith(
          fontSize: 42,
          height: 1.04,
          letterSpacing: -1.6,
          fontWeight: FontWeight.w800,
        ),
        headlineSmall: base.textTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        titleMedium: base.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        labelLarge: base.textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: controlSize,
          shape: controlShape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: controlSize,
          shape: controlShape,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(minimumSize: controlSize),
      ),
    );
  }
}
