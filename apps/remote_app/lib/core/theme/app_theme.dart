import 'package:flutter/material.dart';

/// Shared brand colors (match the TV app).
abstract final class Brand {
  static const sunrise = Color(0xFFFF7A59);
  static const amber = Color(0xFFFFB86B);
  static const lavender = Color(0xFF8B7CFF);
  static const night = Color(0xFF070918);
  static const success = Color(0xFF34C77B);

  static const sunriseGradient = LinearGradient(
    colors: [sunrise, amber],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

const tabularFigures = [FontFeature.tabularFigures()];

abstract final class AppTheme {
  static ThemeData dark() => _build(
    ColorScheme.fromSeed(
      seedColor: Brand.sunrise,
      brightness: Brightness.dark,
    ).copyWith(
      primary: Brand.sunrise,
      onPrimary: const Color(0xFF1A0E08),
      secondary: Brand.lavender,
      surface: const Color(0xFF0B0E1F),
      surfaceContainerLowest: const Color(0xFF080A18),
      surfaceContainerLow: const Color(0xFF111430),
      surfaceContainer: const Color(0xFF151938),
      surfaceContainerHigh: const Color(0xFF1C2042),
      surfaceContainerHighest: const Color(0xFF23284F),
      outlineVariant: const Color(0x22FFFFFF),
    ),
  );

  static ThemeData light() => _build(
    ColorScheme.fromSeed(
      seedColor: Brand.sunrise,
      brightness: Brightness.light,
    ).copyWith(
      primary: const Color(0xFFE5603F),
      surface: const Color(0xFFFFFBF7),
      surfaceContainerLow: const Color(0xFFFBF3EC),
      surfaceContainer: const Color(0xFFF6ECE3),
      surfaceContainerHigh: const Color(0xFFF1E5DA),
    ),
  );

  static ThemeData _build(ColorScheme scheme) {
    final base = ThemeData(useMaterial3: true, colorScheme: scheme);
    return base.copyWith(
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: base.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainer,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        indicatorColor: scheme.primary.withValues(alpha: 0.18),
        elevation: 0,
        labelTextStyle: WidgetStatePropertyAll(
          base.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHigh,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? scheme.onPrimary : null,
        ),
      ),
    );
  }
}
