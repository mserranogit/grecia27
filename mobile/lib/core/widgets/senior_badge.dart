import 'package:material_ui/material_ui.dart';

import '../../app/theme/egeo_tokens.dart';

/// Variantes semánticas de píldora para tarifas, perfil senior 68+ y alertas.
enum SeniorBadgeVariant {
  seniorDiscount, // Descuento UE 65+ (mayo) / Gratis
  carNoSurcharge, // 68 años admitido sin recargo / SCDW
  juneStandard,   // Tarifa general (junio)
  recommended,    // Destacado / Recomendación / Dorado
  alert,          // Alerta crítica (cierre martes, permiso ferry...)
  info,           // Datos informativos (km, horario, fase)
}

/// Píldora clara y legible incluso bajo sol intenso.
class SeniorBadge extends StatelessWidget {
  const SeniorBadge({
    super.key,
    required this.label,
    this.variant = SeniorBadgeVariant.info,
    this.icon,
    this.compact = false,
  });

  final String label;
  final SeniorBadgeVariant variant;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final egeo = context.egeo;

    final (Color bg, Color fg, Color border) = switch (variant) {
      SeniorBadgeVariant.seniorDiscount || SeniorBadgeVariant.carNoSurcharge => (
          egeo.seniorBg,
          egeo.seniorFg,
          egeo.seniorBorder,
        ),
      SeniorBadgeVariant.juneStandard => (
          egeo.surfaceSubtle,
          egeo.textMuted,
          egeo.surfaceBorder,
        ),
      SeniorBadgeVariant.recommended => (
          egeo.goldBg,
          egeo.goldFg,
          egeo.gold,
        ),
      SeniorBadgeVariant.alert => (
          egeo.coralBg,
          egeo.coralFg,
          egeo.coral,
        ),
      SeniorBadgeVariant.info => (
          egeo.isDark
              ? const Color(0xFF0C3B5E)
              : egeo.isHighContrast
                  ? const Color(0xFFD6ECFA)
                  : const Color(0xFFE0F2FE),
          egeo.accent,
          egeo.isHighContrast ? egeo.accent : egeo.accent.withValues(alpha: 0.35),
        ),
    };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 11,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(EgeoMetrics.radiusFull),
        border: Border.all(
          color: border,
          width: egeo.isHighContrast ? 1.4 : 1.0,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: compact ? 13 : 15, color: fg),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'PlusJakartaSans',
                fontSize: compact ? 11.5 : 12.5,
                fontWeight: FontWeight.w700,
                color: fg,
                height: 1.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
