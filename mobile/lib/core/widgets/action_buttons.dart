import 'package:material_ui/material_ui.dart';

import '../../app/theme/egeo_tokens.dart';

/// Acciones principales recurrentes en toda la app (consistencia de icono y color).
enum EgeoActionKind {
  viewDay('Ver día', Icons.calendar_today_rounded),
  viewAccommodation('Ver alojamiento', Icons.hotel_rounded),
  viewRoute('Ver ruta', Icons.route_rounded),
  viewMap('Ver mapa', Icons.map_rounded),
  viewGuide('Ver guía', Icons.account_balance_rounded),
  viewRecommendations('Recomendaciones', Icons.star_rounded),
  navigateGoogleMaps('Google Maps', Icons.navigation_rounded),
  audioGuide('Audioguía', Icons.headphones_rounded);

  const EgeoActionKind(this.defaultLabel, this.defaultIcon);

  final String defaultLabel;
  final IconData defaultIcon;
}

/// Estilo visual del botón grande.
enum PrimaryActionStyle {
  filled,   // Fondo corporativo sólido (acción principal)
  accent,   // Azul mediterráneo sólido
  maps,     // Verde navegación Google Maps
  gold,     // Dorado recomendaciones / destacado
  outlined, // Fondo limpio con borde reforzado (acción secundaria)
}

/// Botón grande y claro (≥ 54 dp de alto) pensado para pulsación fácil en movilidad.
class PrimaryActionButton extends StatelessWidget {
  const PrimaryActionButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.style = PrimaryActionStyle.filled,
    this.expanded = false,
  });

  factory PrimaryActionButton.kind({
    Key? key,
    required EgeoActionKind kind,
    required VoidCallback onPressed,
    String? label,
    PrimaryActionStyle? style,
    bool expanded = false,
  }) {
    final resolvedStyle = style ??
        switch (kind) {
          EgeoActionKind.navigateGoogleMaps => PrimaryActionStyle.maps,
          EgeoActionKind.viewMap || EgeoActionKind.viewRoute => PrimaryActionStyle.accent,
          EgeoActionKind.viewRecommendations => PrimaryActionStyle.gold,
          EgeoActionKind.viewDay => PrimaryActionStyle.filled,
          _ => PrimaryActionStyle.outlined,
        };
    return PrimaryActionButton(
      key: key,
      label: label ?? kind.defaultLabel,
      icon: kind.defaultIcon,
      onPressed: onPressed,
      style: resolvedStyle,
      expanded: expanded,
    );
  }

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final PrimaryActionStyle style;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final egeo = context.egeo;

    final (Color bg, Color fg, BorderSide side) = switch (style) {
      PrimaryActionStyle.filled => (
          egeo.isDark ? egeo.accent : egeo.brandGradientStart,
          egeo.isDark ? EgeoPalette.darkScaffold : Colors.white,
          BorderSide.none,
        ),
      PrimaryActionStyle.accent => (
          egeo.accent,
          egeo.isDark ? EgeoPalette.darkScaffold : Colors.white,
          BorderSide.none,
        ),
      PrimaryActionStyle.maps => (
          egeo.mapsAction,
          egeo.isDark ? EgeoPalette.darkScaffold : Colors.white,
          BorderSide.none,
        ),
      PrimaryActionStyle.gold => (
          egeo.isHighContrast ? egeo.goldBg : egeo.goldBg,
          egeo.goldFg,
          BorderSide(color: egeo.gold, width: egeo.isHighContrast ? 1.8 : 1.2),
        ),
      PrimaryActionStyle.outlined => (
          egeo.surface,
          egeo.isHighContrast ? Colors.black : egeo.textMain,
          BorderSide(color: egeo.surfaceBorder, width: egeo.isHighContrast ? 1.8 : 1.2),
        ),
    };

    final button = Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(EgeoMetrics.radiusMd),
        side: side,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: EgeoMetrics.actionButtonHeight,
            minWidth: EgeoMetrics.minTouchTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 22, color: fg),
                const SizedBox(width: 9),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: fg,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return expanded ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// Agrupador responsive de botones grandes de acción (evita desbordes en pantallas estrechas).
class ActionButtonRow extends StatelessWidget {
  const ActionButtonRow({
    super.key,
    required this.children,
    this.spacing = 10,
    this.runSpacing = 10,
  });

  final List<Widget> children;
  final double spacing;
  final double runSpacing;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: spacing,
      runSpacing: runSpacing,
      children: children,
    );
  }
}
