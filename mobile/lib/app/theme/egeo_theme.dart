import 'package:material_ui/material_ui.dart';

import 'egeo_tokens.dart';

/// Constructor de los 3 temas de la app móvil Grecia 2027.
abstract final class EgeoTheme {
  static ThemeData fromMode(EgeoThemeMode mode) => switch (mode) {
        EgeoThemeMode.light => light(),
        EgeoThemeMode.highContrastSun => highContrastSun(),
        EgeoThemeMode.dark => dark(),
      };

  static TextTheme _buildTextTheme({
    required Color primaryText,
    required Color bodyText,
    required Color mutedText,
    required bool boldBoost,
  }) {
    final bodyWeight = boldBoost ? FontWeight.w500 : FontWeight.w400;
    return TextTheme(
      displaySmall: TextStyle(
        fontFamily: 'Outfit',
        fontSize: 28,
        fontWeight: FontWeight.w800,
        color: primaryText,
        height: 1.15,
        letterSpacing: -0.4,
      ),
      headlineMedium: TextStyle(
        fontFamily: 'Outfit',
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: primaryText,
        height: 1.2,
      ),
      headlineSmall: TextStyle(
        fontFamily: 'Outfit',
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: primaryText,
        height: 1.25,
      ),
      titleLarge: TextStyle(
        fontFamily: 'Outfit',
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: primaryText,
        height: 1.25,
      ),
      titleMedium: TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: bodyText,
        height: 1.3,
      ),
      titleSmall: TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: bodyText,
        height: 1.3,
      ),
      bodyLarge: TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontSize: 16,
        fontWeight: bodyWeight,
        color: bodyText,
        height: 1.5,
      ),
      bodyMedium: TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontSize: 14.5,
        fontWeight: bodyWeight,
        color: bodyText,
        height: 1.48,
      ),
      bodySmall: TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontSize: 13,
        fontWeight: bodyWeight,
        color: mutedText,
        height: 1.4,
      ),
      labelLarge: TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: primaryText,
        letterSpacing: 0.1,
      ),
      labelMedium: TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: bodyText,
      ),
      labelSmall: TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
        color: mutedText,
        letterSpacing: 0.2,
      ),
    );
  }

  /// 1. Tema por defecto: Egeo Claro (misma identidad corporativa que la web).
  static ThemeData light() {
    const tokens = EgeoSemanticColors.light;
    final colorScheme = const ColorScheme.light(
      primary: EgeoPalette.primary,
      onPrimary: Colors.white,
      primaryContainer: EgeoPalette.primaryLight,
      onPrimaryContainer: Colors.white,
      secondary: EgeoPalette.accent,
      onSecondary: Colors.white,
      secondaryContainer: Color(0xFFE0F2FE),
      onSecondaryContainer: EgeoPalette.primary,
      tertiary: EgeoPalette.gold,
      onTertiary: EgeoPalette.primary,
      error: EgeoPalette.coral,
      onError: Colors.white,
      surface: EgeoPalette.cardBg,
      onSurface: EgeoPalette.textMain,
      surfaceContainerHighest: EgeoPalette.borderLight,
      onSurfaceVariant: EgeoPalette.textMuted,
      outline: EgeoPalette.border,
    );

    return _composeTheme(
      colorScheme: colorScheme,
      scaffoldBg: EgeoPalette.scaffoldBg,
      appBarBg: EgeoPalette.primary,
      appBarFg: Colors.white,
      tokens: tokens,
      textTheme: _buildTextTheme(
        primaryText: EgeoPalette.primary,
        bodyText: EgeoPalette.textMain,
        mutedText: EgeoPalette.textMuted,
        boldBoost: false,
      ),
    );
  }

  /// 2. Tema Alto Contraste / Lectura al Sol (exteriores, contraste AAA).
  static ThemeData highContrastSun() {
    const tokens = EgeoSemanticColors.highContrastSun;
    const colorScheme = ColorScheme.light(
      primary: EgeoPalette.sunPrimary,
      onPrimary: Colors.white,
      primaryContainer: Color(0xFFD6E4F0),
      onPrimaryContainer: Colors.black,
      secondary: EgeoPalette.sunAccent,
      onSecondary: Colors.white,
      secondaryContainer: Color(0xFFD6ECFA),
      onSecondaryContainer: Colors.black,
      tertiary: Color(0xFF8A5A00),
      onTertiary: Colors.white,
      error: Color(0xFF990000),
      onError: Colors.white,
      surface: Colors.white,
      onSurface: Colors.black,
      surfaceContainerHighest: Color(0xFFE5E7EB),
      onSurfaceVariant: Color(0xFF1F2937),
      outline: Colors.black,
    );

    return _composeTheme(
      colorScheme: colorScheme,
      scaffoldBg: Colors.white,
      appBarBg: EgeoPalette.sunPrimary,
      appBarFg: Colors.white,
      tokens: tokens,
      textTheme: _buildTextTheme(
        primaryText: Colors.black,
        bodyText: Colors.black,
        mutedText: const Color(0xFF1F2937),
        boldBoost: true,
      ),
    );
  }

  /// 3. Tema Oscuro (Azul Noche Egeo para lectura nocturna).
  static ThemeData dark() {
    const tokens = EgeoSemanticColors.dark;
    const colorScheme = ColorScheme.dark(
      primary: EgeoPalette.darkAccent,
      onPrimary: EgeoPalette.darkScaffold,
      primaryContainer: EgeoPalette.darkSurfaceElevated,
      onPrimaryContainer: EgeoPalette.darkTextMain,
      secondary: EgeoPalette.darkTurquoise,
      onSecondary: EgeoPalette.darkScaffold,
      secondaryContainer: Color(0xFF0C3B5E),
      onSecondaryContainer: EgeoPalette.darkTextMain,
      tertiary: EgeoPalette.darkGold,
      onTertiary: EgeoPalette.darkScaffold,
      error: EgeoPalette.darkCoral,
      onError: EgeoPalette.darkScaffold,
      surface: EgeoPalette.darkSurface,
      onSurface: EgeoPalette.darkTextMain,
      surfaceContainerHighest: EgeoPalette.darkSurfaceElevated,
      onSurfaceVariant: EgeoPalette.darkTextMuted,
      outline: EgeoPalette.darkBorder,
    );

    return _composeTheme(
      colorScheme: colorScheme,
      scaffoldBg: EgeoPalette.darkScaffold,
      appBarBg: const Color(0xFF0B223C),
      appBarFg: EgeoPalette.darkTextMain,
      tokens: tokens,
      textTheme: _buildTextTheme(
        primaryText: EgeoPalette.darkTextMain,
        bodyText: EgeoPalette.darkTextMain,
        mutedText: EgeoPalette.darkTextMuted,
        boldBoost: false,
      ),
    );
  }

  static ThemeData _composeTheme({
    required ColorScheme colorScheme,
    required Color scaffoldBg,
    required Color appBarBg,
    required Color appBarFg,
    required EgeoSemanticColors tokens,
    required TextTheme textTheme,
  }) {
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'PlusJakartaSans',
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBg,
      textTheme: textTheme,
      extensions: [tokens],
      appBarTheme: AppBarTheme(
        backgroundColor: appBarBg,
        foregroundColor: appBarFg,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'Outfit',
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: appBarFg,
        ),
        iconTheme: IconThemeData(color: appBarFg, size: 26),
      ),
      cardTheme: CardThemeData(
        color: tokens.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(EgeoMetrics.radiusMd),
          side: BorderSide(color: tokens.surfaceBorder, width: tokens.borderWidth),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: tokens.surfaceBorder,
        thickness: tokens.isHighContrast ? 1.5 : 1.0,
        space: 1,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(EgeoMetrics.minTouchTarget, EgeoMetrics.actionButtonHeight),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(EgeoMetrics.radiusMd),
          ),
          textStyle: const TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(EgeoMetrics.minTouchTarget, EgeoMetrics.actionButtonHeight),
          side: BorderSide(color: tokens.surfaceBorder, width: tokens.borderWidth),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(EgeoMetrics.radiusMd),
          ),
          textStyle: const TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
    );
  }
}
