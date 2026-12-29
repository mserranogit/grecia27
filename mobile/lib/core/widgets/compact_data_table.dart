import 'package:material_ui/material_ui.dart';

import '../../app/theme/egeo_tokens.dart';

/// Definición de columna para `CompactDataTable` (recomendado: 3–4 columnas).
class CompactTableColumn<T> {
  const CompactTableColumn({
    required this.header,
    required this.flex,
    required this.cellBuilder,
    this.alignment = Alignment.centerLeft,
  });

  final String header;
  final int flex;
  final Widget Function(BuildContext context, T item) cellBuilder;
  final Alignment alignment;
}

/// Tabla compacta para móvil sin scroll horizontal forzado, con cabecera fija
/// visualmente destacada y filas táctiles clicables (≥ 54 dp).
class CompactDataTable<T> extends StatelessWidget {
  const CompactDataTable({
    super.key,
    required this.columns,
    required this.items,
    this.onRowTap,
    this.showChevron = true,
    this.emptyMessage = 'Sin elementos para mostrar',
  });

  final List<CompactTableColumn<T>> columns;
  final List<T> items;
  final void Function(T item)? onRowTap;
  final bool showChevron;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    final egeo = context.egeo;
    final theme = Theme.of(context);

    final headerBg = egeo.isDark ? const Color(0xFF133252) : egeo.brandGradientStart;
    const headerFg = Colors.white;

    return Container(
      decoration: BoxDecoration(
        color: egeo.surface,
        borderRadius: BorderRadius.circular(EgeoMetrics.radiusMd),
        border: Border.all(color: egeo.surfaceBorder, width: egeo.borderWidth),
        boxShadow: egeo.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Cabecera fija de columnas
          Container(
            color: headerBg,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              children: [
                for (final col in columns)
                  Expanded(
                    flex: col.flex,
                    child: Align(
                      alignment: col.alignment,
                      child: Text(
                        col.header,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: headerFg,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                  ),
                if (onRowTap != null && showChevron)
                  const SizedBox(width: 22),
              ],
            ),
          ),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              child: Text(
                emptyMessage,
                style: theme.textTheme.bodyMedium?.copyWith(color: egeo.textMuted),
              ),
            )
          else
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) Divider(color: egeo.surfaceBorder, height: 1),
              Material(
                color: i.isOdd ? egeo.surfaceSubtle.withValues(alpha: egeo.isHighContrast ? 1.0 : 0.45) : Colors.transparent,
                child: InkWell(
                  onTap: onRowTap != null ? () => onRowTap!(items[i]) : null,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: EgeoMetrics.tableRowHeight),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      child: Row(
                        children: [
                          for (final col in columns)
                            Expanded(
                              flex: col.flex,
                              child: Padding(
                                padding: const EdgeInsets.only(right: 4),
                                child: Align(
                                  alignment: col.alignment,
                                  child: col.cellBuilder(context, items[i]),
                                ),
                              ),
                            ),
                          if (onRowTap != null && showChevron)
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 22,
                              color: egeo.textMuted,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
        ],
      ),
    );
  }
}
