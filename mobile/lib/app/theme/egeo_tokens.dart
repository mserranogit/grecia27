import 'package:material_ui/material_ui.dart';

/// Paleta corporativa oficial heredada de `web/css/styles.css` (Egeo Premium).
abstract final class EgeoPalette {
  // Corporativo Egeo Claro
  static const Color primary = Color(0xFF0A2540);
  static const Color primaryLight = Color(0xFF1A3E63);
  static const Color accent = Color(0xFF0077B6);
  static const Color turquoise = Color(0xFF0096C7);
  static const Color gold = Color(0xFFE09F3E);
  static const Color goldLight = Color(0xFFFFF3CD);
  static const Color goldDark = Color(0xFFB27A29);
  static const Color coral = Color(0xFFE63946);
  static const Color coralLight = Color(0xFFFEE2E2);
  static const Color sand = Color(0xFFFBFBF9);
  static const Color scaffoldBg = Color(0xFFF8FAFC);
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE2E8F0);
  static const Color borderLight = Color(0xFFF1F5F9);
  static const Color textMain = Color(0xFF1E293B);
  static const Color textMuted = Color(0xFF64748B);
  static const Color textLight = Color(0xFF94A3B8);
  static const Color seniorGreen = Color(0xFF15803D);
  static const Color seniorBg = Color(0xFFDCFCE7);
  static const Color seniorBorder = Color(0xFF86EFAC);

  // Google Maps marca de acción
  static const Color googleMapsGreen = Color(0xFF0F766E);

  // Modo Alto Contraste / Lectura al Sol (AAA >= 7:1)
  static const Color sunPrimary = Color(0xFF001B33);
  static const Color sunAccent = Color(0xFF004578);
  static const Color sunGoldBg = Color(0xFFFFF4B8);
  static const Color sunGoldFg = Color(0xFF5C3A00);
  static const Color sunAlertBg = Color(0xFFFFDFDF);
  static const Color sunAlertFg = Color(0xFF8A0000);
  static const Color sunSeniorBg = Color(0xFFD1FAE5);
  static const Color sunSeniorFg = Color(0xFF064E3B);

  // Modo Oscuro (Azul Noche Egeo)
  static const Color darkScaffold = Color(0xFF071728);
  static const Color darkSurface = Color(0xFF0F2742);
  static const Color darkSurfaceElevated = Color(0xFF153254);
  static const Color darkBorder = Color(0xFF23456B);
  static const Color darkAccent = Color(0xFF38BDF8);
  static const Color darkTurquoise = Color(0xFF22D3EE);
  static const Color darkGold = Color(0xFFF5B74E);
  static const Color darkGoldBg = Color(0xFF3B2A0C);
  static const Color darkCoral = Color(0xFFFB7185);
  static const Color darkCoralBg = Color(0xFF3F131A);
  static const Color darkSenior = Color(0xFF4ADE80);
  static const Color darkSeniorBg = Color(0xFF0D3321);
  static const Color darkTextMain = Color(0xFFF1F5F9);
  static const Color darkTextMuted = Color(0xFF9FB3C8);
}

/// Dimensiones, radios y ergonomía táctil para uso en movilidad.
abstract final class EgeoMetrics {
  /// Altura mínima táctil Material 3 (48 dp).
  static const double minTouchTarget = 48.0;

  /// Altura recomendada para botones principales y filas de tabla.
  static const double actionButtonHeight = 54.0;
  static const double tableRowHeight = 54.0;
  static const double homeTileMinHeight = 128.0;

  /// Radios coherentes con la versión web.
  static const double radiusSm = 10.0;
  static const double radiusMd = 16.0;
  static const double radiusLg = 20.0;
  static const double radiusFull = 999.0;

  /// Espaciado estándar.
  static const double spaceXs = 6.0;
  static const double spaceSm = 10.0;
  static const double spaceMd = 16.0;
  static const double spaceLg = 20.0;
  static const double spaceXl = 28.0;
}

/// Los 3 modos visuales acordados en el plan móvil.
enum EgeoThemeMode {
  light('Egeo Claro', 'Paleta mediterránea', Icons.wb_sunny_outlined),
  highContrastSun('Modo Sol', 'Alto contraste AAA', Icons.contrast_rounded),
  dark('Oscuro', 'Lectura nocturna', Icons.dark_mode_outlined);

  const EgeoThemeMode(this.label, this.subtitle, this.icon);

  final String label;
  final String subtitle;
  final IconData icon;
}

/// Tokens semánticos que varían entre Egeo Claro, Modo Sol y Oscuro.
@immutable
class EgeoSemanticColors extends ThemeExtension<EgeoSemanticColors> {
  const EgeoSemanticColors({
    required this.brandGradientStart,
    required this.brandGradientEnd,
    required this.surface,
    required this.surfaceSubtle,
    required this.surfaceBorder,
    required this.borderWidth,
    required this.textMain,
    required this.textMuted,
    required this.accent,
    required this.turquoise,
    required this.gold,
    required this.goldBg,
    required this.goldFg,
    required this.coral,
    required this.coralBg,
    required this.coralFg,
    required this.senior,
    required this.seniorBg,
    required this.seniorBorder,
    required this.seniorFg,
    required this.mapsAction,
    required this.useShadows,
    required this.isHighContrast,
    required this.isDark,
  });

  final Color brandGradientStart;
  final Color brandGradientEnd;
  final Color surface;
  final Color surfaceSubtle;
  final Color surfaceBorder;
  final double borderWidth;
  final Color textMain;
  final Color textMuted;
  final Color accent;
  final Color turquoise;
  final Color gold;
  final Color goldBg;
  final Color goldFg;
  final Color coral;
  final Color coralBg;
  final Color coralFg;
  final Color senior;
  final Color seniorBg;
  final Color seniorBorder;
  final Color seniorFg;
  final Color mapsAction;
  final bool useShadows;
  final bool isHighContrast;
  final bool isDark;

  List<BoxShadow> get cardShadow => useShadows
      ? const [
          BoxShadow(
            color: Color(0x100A2540),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
          BoxShadow(
            color: Color(0x080A2540),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ]
      : const [];

  static const EgeoSemanticColors light = EgeoSemanticColors(
    brandGradientStart: EgeoPalette.primary,
    brandGradientEnd: EgeoPalette.primaryLight,
    surface: EgeoPalette.cardBg,
    surfaceSubtle: EgeoPalette.borderLight,
    surfaceBorder: EgeoPalette.border,
    borderWidth: 1.0,
    textMain: EgeoPalette.textMain,
    textMuted: EgeoPalette.textMuted,
    accent: EgeoPalette.accent,
    turquoise: EgeoPalette.turquoise,
    gold: EgeoPalette.gold,
    goldBg: EgeoPalette.goldLight,
    goldFg: EgeoPalette.goldDark,
    coral: EgeoPalette.coral,
    coralBg: EgeoPalette.coralLight,
    coralFg: Color(0xFF991B1B),
    senior: EgeoPalette.seniorGreen,
    seniorBg: EgeoPalette.seniorBg,
    seniorBorder: EgeoPalette.seniorBorder,
    seniorFg: EgeoPalette.seniorGreen,
    mapsAction: EgeoPalette.googleMapsGreen,
    useShadows: true,
    isHighContrast: false,
    isDark: false,
  );

  static const EgeoSemanticColors highContrastSun = EgeoSemanticColors(
    brandGradientStart: EgeoPalette.sunPrimary,
    brandGradientEnd: EgeoPalette.sunPrimary,
    surface: Color(0xFFFFFFFF),
    surfaceSubtle: Color(0xFFF1F5F9),
    surfaceBorder: Color(0xFF000000),
    borderWidth: 1.8,
    textMain: Color(0xFF000000),
    textMuted: Color(0xFF1F2937),
    accent: EgeoPalette.sunAccent,
    turquoise: Color(0xFF004E64),
    gold: Color(0xFF8A5A00),
    goldBg: EgeoPalette.sunGoldBg,
    goldFg: EgeoPalette.sunGoldFg,
    coral: Color(0xFF990000),
    coralBg: EgeoPalette.sunAlertBg,
    coralFg: EgeoPalette.sunAlertFg,
    senior: EgeoPalette.sunSeniorFg,
    seniorBg: EgeoPalette.sunSeniorBg,
    seniorBorder: EgeoPalette.sunSeniorFg,
    seniorFg: EgeoPalette.sunSeniorFg,
    mapsAction: Color(0xFF065F46),
    useShadows: false,
    isHighContrast: true,
    isDark: false,
  );

  static const EgeoSemanticColors dark = EgeoSemanticColors(
    brandGradientStart: Color(0xFF0B2542),
    brandGradientEnd: Color(0xFF133A63),
    surface: EgeoPalette.darkSurface,
    surfaceSubtle: EgeoPalette.darkSurfaceElevated,
    surfaceBorder: EgeoPalette.darkBorder,
    borderWidth: 1.0,
    textMain: EgeoPalette.darkTextMain,
    textMuted: EgeoPalette.darkTextMuted,
    accent: EgeoPalette.darkAccent,
    turquoise: EgeoPalette.darkTurquoise,
    gold: EgeoPalette.darkGold,
    goldBg: EgeoPalette.darkGoldBg,
    goldFg: Color(0xFFFCD34D),
    coral: EgeoPalette.darkCoral,
    coralBg: EgeoPalette.darkCoralBg,
    coralFg: Color(0xFFFDA4AF),
    senior: EgeoPalette.darkSenior,
    seniorBg: EgeoPalette.darkSeniorBg,
    seniorBorder: Color(0xFF15803D),
    seniorFg: Color(0xFF86EFAC),
    mapsAction: Color(0xFF14B8A6),
    useShadows: false,
    isHighContrast: false,
    isDark: true,
  );

  @override
  EgeoSemanticColors copyWith({
    Color? brandGradientStart,
    Color? brandGradientEnd,
    Color? surface,
    Color? surfaceSubtle,
    Color? surfaceBorder,
    double? borderWidth,
    Color? textMain,
    Color? textMuted,
    Color? accent,
    Color? turquoise,
    Color? gold,
    Color? goldBg,
    Color? goldFg,
    Color? coral,
    Color? coralBg,
    Color? coralFg,
    Color? senior,
    Color? seniorBg,
    Color? seniorBorder,
    Color? seniorFg,
    Color? mapsAction,
    bool? useShadows,
    bool? isHighContrast,
    bool? isDark,
  }) {
    return EgeoSemanticColors(
      brandGradientStart: brandGradientStart ?? this.brandGradientStart,
      brandGradientEnd: brandGradientEnd ?? this.brandGradientEnd,
      surface: surface ?? this.surface,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      surfaceBorder: surfaceBorder ?? this.surfaceBorder,
      borderWidth: borderWidth ?? this.borderWidth,
      textMain: textMain ?? this.textMain,
      textMuted: textMuted ?? this.textMuted,
      accent: accent ?? this.accent,
      turquoise: turquoise ?? this.turquoise,
      gold: gold ?? this.gold,
      goldBg: goldBg ?? this.goldBg,
      goldFg: goldFg ?? this.goldFg,
      coral: coral ?? this.coral,
      coralBg: coralBg ?? this.coralBg,
      coralFg: coralFg ?? this.coralFg,
      senior: senior ?? this.senior,
      seniorBg: seniorBg ?? this.seniorBg,
      seniorBorder: seniorBorder ?? this.seniorBorder,
      seniorFg: seniorFg ?? this.seniorFg,
      mapsAction: mapsAction ?? this.mapsAction,
      useShadows: useShadows ?? this.useShadows,
      isHighContrast: isHighContrast ?? this.isHighContrast,
      isDark: isDark ?? this.isDark,
    );
  }

  @override
  EgeoSemanticColors lerp(ThemeExtension<EgeoSemanticColors>? other, double t) {
    if (other is! EgeoSemanticColors) return this;
    return EgeoSemanticColors(
      brandGradientStart: Color.lerp(brandGradientStart, other.brandGradientStart, t)!,
      brandGradientEnd: Color.lerp(brandGradientEnd, other.brandGradientEnd, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t)!,
      surfaceBorder: Color.lerp(surfaceBorder, other.surfaceBorder, t)!,
      borderWidth: borderWidth + (other.borderWidth - borderWidth) * t,
      textMain: Color.lerp(textMain, other.textMain, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      turquoise: Color.lerp(turquoise, other.turquoise, t)!,
      gold: Color.lerp(gold, other.gold, t)!,
      goldBg: Color.lerp(goldBg, other.goldBg, t)!,
      goldFg: Color.lerp(goldFg, other.goldFg, t)!,
      coral: Color.lerp(coral, other.coral, t)!,
      coralBg: Color.lerp(coralBg, other.coralBg, t)!,
      coralFg: Color.lerp(coralFg, other.coralFg, t)!,
      senior: Color.lerp(senior, other.senior, t)!,
      seniorBg: Color.lerp(seniorBg, other.seniorBg, t)!,
      seniorBorder: Color.lerp(seniorBorder, other.seniorBorder, t)!,
      seniorFg: Color.lerp(seniorFg, other.seniorFg, t)!,
      mapsAction: Color.lerp(mapsAction, other.mapsAction, t)!,
      useShadows: t < 0.5 ? useShadows : other.useShadows,
      isHighContrast: t < 0.5 ? isHighContrast : other.isHighContrast,
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}

extension EgeoThemeContext on BuildContext {
  EgeoSemanticColors get egeo =>
      Theme.of(this).extension<EgeoSemanticColors>() ?? EgeoSemanticColors.light;
}
