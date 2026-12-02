import 'package:flutter/material.dart';

/// "Night to dawn" palette: deep night background, sunrise accents.
abstract final class TvColors {
  static const background = Color(0xFF070918);
  static const surface = Color(0xFF12152B);
  static const surfaceHigh = Color(0xFF1C2042);
  static const outline = Color(0x1FFFFFFF);
  static const textPrimary = Color(0xFFF5F1EA);
  static const textSecondary = Color(0xFFA6A8C6);
  static const textMuted = Color(0xFF6E7194);
  static const sunrise = Color(0xFFFF7A59);
  static const amber = Color(0xFFFFB86B);
  static const lavender = Color(0xFF8B7CFF);
  static const success = Color(0xFF4ADE80);
  static const danger = Color(0xFFFF5C7A);

  static const sunriseGradient = LinearGradient(
    colors: [sunrise, amber],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

/// TV layouts are designed on a 960x540 logical canvas (1080p at 2.0x) and
/// scaled to the actual screen so they look identical on 720p and 4K TVs.
extension TvScale on BuildContext {
  double get tvScale => MediaQuery.sizeOf(this).width / 960;

  double tv(double value) => value * tvScale;
}

const tabularFigures = [FontFeature.tabularFigures()];

ThemeData buildTvTheme() {
  const scheme = ColorScheme.dark(
    primary: TvColors.sunrise,
    secondary: TvColors.lavender,
    surface: TvColors.surface,
    onSurface: TvColors.textPrimary,
    error: TvColors.danger,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: TvColors.background,
    // Focus is drawn by our own widgets; disable the default grey overlay.
    focusColor: Colors.transparent,
    highlightColor: Colors.transparent,
    splashFactory: NoSplash.splashFactory,
    textTheme: ThemeData.dark().textTheme.apply(
      bodyColor: TvColors.textPrimary,
      displayColor: TvColors.textPrimary,
    ),
  );
}
