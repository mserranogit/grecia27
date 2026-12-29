import 'package:material_ui/material_ui.dart';

import '../../app/theme/egeo_tokens.dart';

/// Elemento del Bottom Navigation Bar contextual (Tarjetas / Tabla / Mapa OSM).
class ContextualViewItem {
  const ContextualViewItem({
    required this.label,
    required this.icon,
    this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData? selectedIcon;
}

/// Barra inferior reutilizable con iconos grandes, etiquetas siempre visibles
/// y contraste reforzado para alternar vistas en 1 toque.
class ContextualBottomBar extends StatelessWidget {
  const ContextualBottomBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onChanged,
  });

  final List<ContextualViewItem> items;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final egeo = context.egeo;

    final barBg = egeo.surface;
    final activePill = egeo.isHighContrast
        ? egeo.brandGradientStart
        : egeo.accent.withValues(alpha: egeo.isDark ? 0.24 : 0.14);
    final activeFg = egeo.isHighContrast ? Colors.white : egeo.accent;
    final inactiveFg = egeo.isHighContrast ? Colors.black : egeo.textMuted;

    return Container(
      decoration: BoxDecoration(
        color: barBg,
        border: Border(
          top: BorderSide(
            color: egeo.surfaceBorder,
            width: egeo.isHighContrast ? 2.0 : 1.0,
          ),
        ),
        boxShadow: egeo.useShadows
            ? const [
                BoxShadow(
                  color: Color(0x140A2540),
                  blurRadius: 12,
                  offset: Offset(0, -3),
                ),
              ]
            : null,
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == selectedIndex,
                    label: items[i].label,
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(EgeoMetrics.radiusMd),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => onChanged(i),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 58),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: i == selectedIndex ? activePill : Colors.transparent,
                                    borderRadius: BorderRadius.circular(EgeoMetrics.radiusFull),
                                  ),
                                  child: Icon(
                                    i == selectedIndex
                                        ? (items[i].selectedIcon ?? items[i].icon)
                                        : items[i].icon,
                                    size: 24,
                                    color: i == selectedIndex ? activeFg : inactiveFg,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  items[i].label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'PlusJakartaSans',
                                    fontSize: 12.5,
                                    fontWeight: i == selectedIndex
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color: i == selectedIndex
                                        ? (egeo.isHighContrast ? Colors.black : egeo.accent)
                                        : inactiveFg,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
