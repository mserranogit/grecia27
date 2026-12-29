import 'package:material_ui/material_ui.dart';

import '../../app/theme/egeo_tokens.dart';
import '../../core/widgets/egeo_widgets.dart';

class _SampleDayRow {
  const _SampleDayRow(this.day, this.island, this.highlight, this.tag);

  final String day;
  final String island;
  final String highlight;
  final String tag;
}

const _sampleRows = [
  _SampleDayRow('D1', 'Mykonos', 'Chora y Molinos', '-50%'),
  _SampleDayRow('D2', 'Delos', 'Yacimiento UNESCO', '-50%'),
  _SampleDayRow('D6', 'Paros', 'Ekatontapiliani', '-50%'),
  _SampleDayRow('D19', 'Rodas', 'Acrópolis de Lindos', 'Jun'),
];

/// Catálogo interactivo de componentes de la Fase 1.
/// Permite verificar todos los widgets táctiles en los 3 modos visuales:
/// Egeo Claro, Alto Contraste Sol y Oscuro.
class DesignCatalogPage extends StatefulWidget {
  const DesignCatalogPage({
    super.key,
    required this.themeMode,
    required this.onThemeModeChanged,
  });

  final EgeoThemeMode themeMode;
  final ValueChanged<EgeoThemeMode> onThemeModeChanged;

  @override
  State<DesignCatalogPage> createState() => _DesignCatalogPageState();
}

class _DesignCatalogPageState extends State<DesignCatalogPage> {
  int _bottomIndex = 0;

  void _notify(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final egeo = context.egeo;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Grecia 2027 · Fase 1'),
        actions: [
          IconButton(
            tooltip: 'Cambiar modo de contraste',
            icon: Icon(widget.themeMode.icon),
            onPressed: () {
              final next = EgeoThemeMode.values[
                (widget.themeMode.index + 1) % EgeoThemeMode.values.length
              ];
              widget.onThemeModeChanged(next);
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          // Cabecera con selector de los 3 temas
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [egeo.brandGradientStart, egeo.brandGradientEnd],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(EgeoMetrics.radiusLg),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Sistema de Diseño Egeo Premium',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.18,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Prueba los componentes táctiles (≥ 48–54 dp) en los 3 temas visuales.',
                  style: TextStyle(
                    fontSize: 14,
                    color: Color(0xFFE2E8F0),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final mode in EgeoThemeMode.values)
                      _ThemeModeChip(
                        mode: mode,
                        selected: mode == widget.themeMode,
                        onTap: () => widget.onThemeModeChanged(mode),
                      ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),
          Text('1. Píldoras Senior y Alertas', style: theme.textTheme.titleLarge),
          const SizedBox(height: 10),
          const Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              SeniorBadge(
                label: 'Mayo: -50% UE 65+',
                variant: SeniorBadgeVariant.seniorDiscount,
                icon: Icons.verified_rounded,
              ),
              SeniorBadge(
                label: '68 años · Sin recargo',
                variant: SeniorBadgeVariant.carNoSurcharge,
                icon: Icons.directions_car_rounded,
              ),
              SeniorBadge(
                label: 'Junio: tarifa general',
                variant: SeniorBadgeVariant.juneStandard,
                icon: Icons.euro_rounded,
              ),
              SeniorBadge(
                label: 'Recomendado',
                variant: SeniorBadgeVariant.recommended,
                icon: Icons.star_rounded,
              ),
              SeniorBadge(
                label: 'Cierra martes',
                variant: SeniorBadgeVariant.alert,
                icon: Icons.warning_amber_rounded,
              ),
              SeniorBadge(
                label: '9,97 km · 13 min',
                variant: SeniorBadgeVariant.info,
                icon: Icons.route_rounded,
              ),
            ],
          ),

          const SizedBox(height: 24),
          Text('2. Botones Grandes de Inicio (HomeActionTile)', style: theme.textTheme.titleLarge),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: HomeActionTile(
                  icon: Icons.calendar_today_rounded,
                  title: 'Días',
                  subtitle: 'Programa diario completo',
                  badge: '22 d',
                  onTap: () => _notify('Pulsado: Días'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: HomeActionTile(
                  icon: Icons.map_rounded,
                  title: 'Mapas y Rutas',
                  subtitle: 'OSM offline + Google Maps',
                  badge: 'OSRM',
                  accentColor: egeo.mapsAction,
                  onTap: () => _notify('Pulsado: Mapas y Rutas'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: HomeActionTile(
                  icon: Icons.star_rounded,
                  title: 'Recomendaciones',
                  subtitle: 'Auditoría y mejoras A–E',
                  badge: 'Top',
                  accentColor: egeo.gold,
                  isHighlighted: true,
                  onTap: () => _notify('Pulsado: Recomendaciones'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: HomeActionTile(
                  icon: Icons.headphones_rounded,
                  title: 'Audioguías',
                  subtitle: 'Audios MP3 offline',
                  badge: 'Fase 7',
                  accentColor: egeo.turquoise,
                  onTap: () => _notify('Pulsado: Audioguías (Fase 7)'),
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),
          Text('3. Botones de Acción Principales', style: theme.textTheme.titleLarge),
          const SizedBox(height: 10),
          ActionButtonRow(
            children: [
              PrimaryActionButton.kind(
                kind: EgeoActionKind.viewDay,
                onPressed: () => _notify('Ver día'),
              ),
              PrimaryActionButton.kind(
                kind: EgeoActionKind.viewMap,
                onPressed: () => _notify('Ver mapa OSM'),
              ),
              PrimaryActionButton.kind(
                kind: EgeoActionKind.viewAccommodation,
                onPressed: () => _notify('Ver alojamiento'),
              ),
              PrimaryActionButton.kind(
                kind: EgeoActionKind.viewRoute,
                onPressed: () => _notify('Ver ruta'),
              ),
              PrimaryActionButton.kind(
                kind: EgeoActionKind.viewGuide,
                onPressed: () => _notify('Ver guía'),
              ),
              PrimaryActionButton.kind(
                kind: EgeoActionKind.viewRecommendations,
                onPressed: () => _notify('Ver recomendaciones'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          PrimaryActionButton.kind(
            kind: EgeoActionKind.navigateGoogleMaps,
            label: 'Navegar en Google Maps',
            expanded: true,
            onPressed: () => _notify('Abrir Google Maps en modo coche'),
          ),

          const SizedBox(height: 24),
          Text('4. Tarjeta Resumen + Desplegable', style: theme.textTheme.titleLarge),
          const SizedBox(height: 10),
          ExpandableSummaryCard(
            title: 'Día 2 · Delos (UNESCO)',
            summary: 'Excursión matinal en barco a la isla sagrada de Apolo y Artemisa, aprovechando el 50 % de descuento UE 65+ en mayo.',
            leadingIcon: Icons.account_balance_rounded,
            headerTrailing: const SeniorBadge(
              label: '-50%',
              variant: SeniorBadgeVariant.seniorDiscount,
              compact: true,
            ),
            highlights: const [
              'Barco Delos Tours: 09:00 / 10:00 (30 min)',
              'Entrada senior mayo: 10 € (en vez de 20 €)',
              'Llevar gorra y 1,5 L de agua por persona',
            ],
            expandedText:
                'Recorrido sugerido de 3 a 4 horas por la Vía Sagrada, el Santuario de Apolo, '
                'la Terraza de los Leones, las Casas de los Mosaicos (Dioniso y Cleopatra), '
                'el Teatro Antiguo y el Museo Arqueológico. El ascenso al Monte Kynthos es '
                'opcional debido a sus escalones irregulares. Al regreso a Mykonos, tarde '
                'suave hacia el Faro Armenistis y Ano Mera.',
            footer: ActionButtonRow(
              children: [
                PrimaryActionButton.kind(
                  kind: EgeoActionKind.viewMap,
                  onPressed: () => _notify('Mapa del Día 2'),
                ),
                PrimaryActionButton.kind(
                  kind: EgeoActionKind.audioGuide,
                  onPressed: () => _notify('Audioguía Delos (Fase 7)'),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),
          Text('5. Enlaces Externos Grandes', style: theme.textTheme.titleLarge),
          const SizedBox(height: 10),
          ExternalLinkButton(
            title: 'Booking.com · Alexandra Suites',
            subtitle: 'Tourlos, Mykonos · Opción A (9,1/10 · 125 €/n)',
            icon: Icons.hotel_rounded,
            onTap: () => _notify('Abrir Booking.com'),
          ),
          const SizedBox(height: 10),
          ExternalLinkButton(
            title: 'Entradas oficiales ODAP',
            subtitle: 'tickets.hh.gr · Tarifa UE 65+ en mayo',
            icon: Icons.confirmation_number_rounded,
            accentColor: egeo.senior,
            onTap: () => _notify('Abrir tickets.hh.gr'),
          ),

          const SizedBox(height: 24),
          Text('6. Tabla Compacta Móvil (4 columnas)', style: theme.textTheme.titleLarge),
          const SizedBox(height: 10),
          CompactDataTable<_SampleDayRow>(
            columns: [
              CompactTableColumn(
                header: 'Día',
                flex: 1,
                cellBuilder: (context, row) => Text(
                  row.day,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontWeight: FontWeight.w800,
                    color: context.egeo.accent,
                  ),
                ),
              ),
              CompactTableColumn(
                header: 'Isla',
                flex: 2,
                cellBuilder: (context, row) => Text(
                  row.island,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              CompactTableColumn(
                header: 'Hito principal',
                flex: 3,
                cellBuilder: (context, row) => Text(
                  row.highlight,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.egeo.textMain,
                      ),
                ),
              ),
              CompactTableColumn(
                header: '65+',
                flex: 1,
                alignment: Alignment.center,
                cellBuilder: (context, row) => SeniorBadge(
                  label: row.tag,
                  variant: row.tag == '-50%'
                      ? SeniorBadgeVariant.seniorDiscount
                      : SeniorBadgeVariant.juneStandard,
                  compact: true,
                ),
              ),
            ],
            items: _sampleRows,
            onRowTap: (row) => _notify('Ir a ${row.day} · ${row.island}'),
          ),
        ],
      ),
      bottomNavigationBar: ContextualBottomBar(
        items: const [
          ContextualViewItem(
            label: 'Tarjetas',
            icon: Icons.view_agenda_outlined,
            selectedIcon: Icons.view_agenda_rounded,
          ),
          ContextualViewItem(
            label: 'Tabla',
            icon: Icons.table_rows_outlined,
            selectedIcon: Icons.table_rows_rounded,
          ),
          ContextualViewItem(
            label: 'Mapa OSM',
            icon: Icons.map_outlined,
            selectedIcon: Icons.map_rounded,
          ),
        ],
        selectedIndex: _bottomIndex,
        onChanged: (idx) {
          setState(() => _bottomIndex = idx);
          const names = ['Tarjetas', 'Tabla', 'Mapa OSM'];
          _notify('Vista seleccionada: ${names[idx]}');
        },
      ),
    );
  }
}

class _ThemeModeChip extends StatelessWidget {
  const _ThemeModeChip({
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  final EgeoThemeMode mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? Colors.white : Colors.white.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(EgeoMetrics.radiusFull),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 42),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  mode.icon,
                  size: 18,
                  color: selected ? EgeoPalette.primary : Colors.white,
                ),
                const SizedBox(width: 6),
                Text(
                  mode.label,
                  style: TextStyle(
                    fontFamily: 'PlusJakartaSans',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: selected ? EgeoPalette.primary : Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
