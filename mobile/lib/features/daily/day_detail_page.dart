import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme/egeo_tokens.dart';
import '../../core/widgets/egeo_widgets.dart';
import '../../data/models/models.dart';
import '../../data/repositories/trip_repository.dart';
import '../audioguides/audio_inline_cards.dart';
import '../drawer/egeo_drawer.dart';
import '../maps/aegean_osm_map.dart';
import '../maps/maps_launcher.dart';

/// Detalle completo de un día (Día 1–22) con Bottom Navigation Bar contextual:
/// `Resumen` · `Ruta y Mapa` · `Guía y Tips` + navegación Día anterior / siguiente.
class DayDetailPage extends ConsumerStatefulWidget {
  const DayDetailPage({super.key, required this.dayNumber});

  final int dayNumber;

  @override
  ConsumerState<DayDetailPage> createState() => _DayDetailPageState();
}

class _DayDetailPageState extends ConsumerState<DayDetailPage> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final repoAsync = ref.watch(tripRepositoryProvider);

    return repoAsync.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (err, _) => Scaffold(body: Center(child: Text('Error: $err'))),
      data: (repo) {
        final day = repo.getDay(widget.dayNumber);
        if (day == null) {
          return Scaffold(
            appBar: AppBar(title: Text('Día ${widget.dayNumber}')),
            body: const Center(child: Text('Día no encontrado en el itinerario.')),
          );
        }

        return Scaffold(
          drawer: const EgeoDrawer(),
          appBar: AppBar(
            title: Text('Día ${day.day} · ${day.island}'),
            actions: [
              IconButton(
                tooltip: 'Abrir mapa en pantalla completa',
                icon: const Icon(Icons.map_rounded),
                onPressed: () => context.push('/maps?day=${day.day}'),
              ),
              IconButton(
                tooltip: 'Buscador global',
                icon: const Icon(Icons.search_rounded),
                onPressed: () => context.push('/search'),
              ),
            ],
          ),
          body: Column(
            children: [
              // Navegación rápida Día anterior / selector / Día siguiente
              _DayNavStrip(currentDay: day.day, totalDays: repo.days.length),
              Expanded(
                child: switch (_tabIndex) {
                  0 => _buildSummaryTab(context, repo, day),
                  1 => _buildRouteMapTab(context, repo, day),
                  _ => _buildGuideTipsTab(context, repo, day),
                },
              ),
            ],
          ),
          bottomNavigationBar: ContextualBottomBar(
            items: const [
              ContextualViewItem(
                label: 'Resumen',
                icon: Icons.article_outlined,
                selectedIcon: Icons.article_rounded,
              ),
              ContextualViewItem(
                label: 'Ruta y Mapa',
                icon: Icons.map_outlined,
                selectedIcon: Icons.map_rounded,
              ),
              ContextualViewItem(
                label: 'Guía y Tips',
                icon: Icons.account_balance_outlined,
                selectedIcon: Icons.account_balance_rounded,
              ),
            ],
            selectedIndex: _tabIndex,
            onChanged: (idx) => setState(() => _tabIndex = idx),
          ),
        );
      },
    );
  }

  Widget _buildSummaryTab(BuildContext context, TripRepository repo, ItineraryDay day) {
    final egeo = context.egeo;
    final theme = Theme.of(context);
    final acc = repo.getAccommodationForDay(day.day);
    final transports = repo.getTransportsForDay(day.day);
    final route = repo.getRouteForDay(day.day);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        // Cabecera hero del día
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
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  SeniorBadge(
                    label: day.date,
                    variant: SeniorBadgeVariant.info,
                    compact: true,
                  ),
                  SeniorBadge(
                    label: day.hasMaySeniorDiscount ? 'Mayo: -50% UE 65+' : 'Junio: tarifa general',
                    variant: day.hasMaySeniorDiscount
                        ? SeniorBadgeVariant.seniorDiscount
                        : SeniorBadgeVariant.juneStandard,
                    compact: true,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                day.title,
                style: const TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  height: 1.18,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                day.summary,
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFFE2E8F0),
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Botones grandes de acción rápida e interconexión total
        ActionButtonRow(
          children: [
            PrimaryActionButton.kind(
              kind: EgeoActionKind.viewMap,
              label: 'Ver mapa',
              onPressed: () => setState(() => _tabIndex = 1),
            ),
            PrimaryActionButton.kind(
              kind: EgeoActionKind.navigateGoogleMaps,
              label: 'Google Maps',
              onPressed: () => MapsLauncher.openDayRoute(context: context, day: day),
            ),
            PrimaryActionButton.kind(
              kind: EgeoActionKind.viewGuide,
              label: 'Ver isla',
              onPressed: () => context.push('/islands/${day.islandId}'),
            ),
            if (acc != null)
              PrimaryActionButton.kind(
                kind: EgeoActionKind.viewAccommodation,
                label: 'Alojamiento',
                onPressed: () => context.push('/accommodations/${acc.id}'),
              ),
            PrimaryActionButton.kind(
              kind: EgeoActionKind.viewRecommendations,
              label: 'Consejos',
              onPressed: () => setState(() => _tabIndex = 2),
            ),
          ],
        ),
        const SizedBox(height: 14),
        DayAudioGuideStrip(dayNumber: day.day),
        const SizedBox(height: 14),

        // Bloques horarios (Mañana / Tarde / Noche) en resumen desplegable
        ExpandableSummaryCard(
          title: 'Plan del día por franjas',
          summary: '${day.logistics.type}${route != null ? ' · ${route.totalDrivingKm} km coche (${route.totalDrivingMin.round()} min)' : ''}',
          leadingIcon: Icons.schedule_rounded,
          highlights: [
            'Mañana: ${day.itinerary.morning}',
            'Tarde: ${day.itinerary.afternoon}',
            'Noche: ${day.itinerary.evening}',
          ],
          initiallyExpanded: false,
          expandLabel: 'Ver opciones A/B y logística',
          expandedChild: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Alternativas del día', style: theme.textTheme.titleSmall),
              const SizedBox(height: 6),
              Text('Opción A: ${day.options.a}', style: theme.textTheme.bodyMedium),
              const SizedBox(height: 6),
              Text('Opción B: ${day.options.b}', style: theme.textTheme.bodyMedium),
              const SizedBox(height: 12),
              Text('Logística detallada', style: theme.textTheme.titleSmall),
              const SizedBox(height: 6),
              for (final detail in day.logistics.details)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text('• $detail', style: theme.textTheme.bodySmall?.copyWith(color: egeo.textMain)),
                ),
            ],
          ),
        ),

        // Desplazamientos del día (vuelos / ferris / coche)
        if (transports.hasAny) ...[
          const SizedBox(height: 16),
          Text('Desplazamientos de este día', style: theme.textTheme.titleLarge),
          const SizedBox(height: 10),
          for (final fl in transports.flights)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ExternalLinkButton(
                title: 'Vuelo · ${fl.route}',
                subtitle: '${fl.airline} · ${fl.duration} · ${fl.price}',
                icon: Icons.flight_takeoff_rounded,
                onTap: () => context.push('/transport/flights/${fl.id}'),
              ),
            ),
          for (final fe in transports.ferries)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ExternalLinkButton(
                title: 'Ferry · ${fe.route}',
                subtitle: '${fe.operator} · ${fe.duration} · ${fe.price}',
                icon: Icons.directions_boat_rounded,
                accentColor: egeo.turquoise,
                onTap: () => context.push('/transport/ferries/${fe.id}'),
              ),
            ),
          if (transports.carRental != null)
            ExternalLinkButton(
              title: 'Coche · ${transports.carRental!.provider}',
              subtitle: '${transports.carRental!.carType} · SCDW 0 franquicia',
              icon: Icons.directions_car_rounded,
              accentColor: egeo.senior,
              onTap: () => context.push('/transport/cars/${transports.carRental!.islandId}'),
            ),
        ],

        if (acc != null) ...[
          const SizedBox(height: 16),
          Text('Alojamiento de esta noche', style: theme.textTheme.titleLarge),
          const SizedBox(height: 10),
          ExternalLinkButton(
            title: '${acc.name} (A) · ${acc.priceNight}/n',
            subtitle: 'O Opción B: ${acc.optionB.name} (${acc.optionB.priceNight}/n)',
            icon: Icons.hotel_rounded,
            accentColor: const Color(0xFF6D28D9),
            onTap: () => context.push('/accommodations/${acc.id}'),
          ),
        ],
      ],
    );
  }

  Widget _buildRouteMapTab(BuildContext context, TripRepository repo, ItineraryDay day) {
    final route = repo.getRouteForDay(day.day);
    final egeo = context.egeo;
    final theme = Theme.of(context);

    final markers = [
      for (var i = 0; i < day.waypoints.length; i++)
        MapPointMarker(
          title: day.waypoints[i].name,
          subtitle: day.waypoints[i].desc,
          point: day.waypoints[i].coords,
          kind: MapMarkerKind.fromWaypointType(day.waypoints[i].type),
          orderNumber: i + 1,
        ),
    ];

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(EgeoMetrics.radiusLg),
          child: AegeanOsmMap(
            key: ValueKey('day-detail-map-${day.day}'),
            title: 'Día ${day.day} · ${day.island}',
            markers: markers,
            routeSegments: route?.segments ?? const [],
            initialCenter: day.mapCenter,
            initialZoom: day.zoom,
            minHeight: 340,
            onOpenExternalRoute: () => MapsLauncher.openDayRoute(context: context, day: day),
          ),
        ),
        const SizedBox(height: 12),
        PrimaryActionButton.kind(
          kind: EgeoActionKind.navigateGoogleMaps,
          label: 'Navegar ruta en Google Maps',
          expanded: true,
          onPressed: () => MapsLauncher.openDayRoute(context: context, day: day),
        ),
        if (route != null && route.segments.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('Tramos reales OSRM (${route.segments.length})', style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          CompactDataTable<RouteSegment>(
            columns: [
              CompactTableColumn(
                header: 'Modo',
                flex: 1,
                cellBuilder: (context, s) => Icon(
                  switch (s.mode) {
                    RouteMode.driving => Icons.directions_car_rounded,
                    RouteMode.foot => Icons.directions_walk_rounded,
                    RouteMode.sea => Icons.directions_boat_rounded,
                    RouteMode.air => Icons.flight_rounded,
                  },
                  color: switch (s.mode) {
                    RouteMode.driving => const Color(0xFF0077B6),
                    RouteMode.foot => const Color(0xFF15803D),
                    RouteMode.sea => const Color(0xFF0096C7),
                    RouteMode.air => const Color(0xFF4338CA),
                  },
                  size: 20,
                ),
              ),
              CompactTableColumn(
                header: 'Tramo',
                flex: 4,
                cellBuilder: (context, s) => Text(
                  '${s.from} → ${s.to}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(color: egeo.textMain, fontWeight: FontWeight.w600),
                ),
              ),
              CompactTableColumn(
                header: 'Dist.',
                flex: 2,
                alignment: Alignment.centerRight,
                cellBuilder: (context, s) => Text(
                  '${s.distanceKm.toStringAsFixed(1)} km\n${s.durationMin.round()} min',
                  textAlign: TextAlign.right,
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
            items: route.segments,
            showChevron: false,
            onRowTap: (s) => MapsLauncher.navigateToPoint(
              context: context,
              point: s.toCoords,
              walking: s.mode == RouteMode.foot,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildGuideTipsTab(BuildContext context, TripRepository repo, ItineraryDay day) {
    final monuments = repo.getMonumentsForDay(day.day);
    final egeo = context.egeo;
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (day.seniorTip.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: egeo.goldBg,
              borderRadius: BorderRadius.circular(EgeoMetrics.radiusMd),
              border: Border.all(color: egeo.gold, width: egeo.borderWidth),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.lightbulb_rounded, color: egeo.goldFg),
                    const SizedBox(width: 8),
                    Text(
                      'Consejo Senior 68+',
                      style: theme.textTheme.titleMedium?.copyWith(color: egeo.goldFg),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(day.seniorTip, style: theme.textTheme.bodyMedium?.copyWith(color: egeo.goldFg)),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (day.altLinks.isNotEmpty) ...[
          for (final alt in day.altLinks)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: PrimaryActionButton.kind(
                kind: EgeoActionKind.viewRecommendations,
                label: alt.label.replaceFirst('👉 ', ''),
                expanded: true,
                onPressed: () => context.push('/recommendations?tab=alts'),
              ),
            ),
          const SizedBox(height: 8),
        ],
        Text('Monumentos relacionados (${monuments.length})', style: theme.textTheme.titleLarge),
        const SizedBox(height: 10),
        for (final m in monuments)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ExpandableSummaryCard(
              title: m.name,
              summary: '${m.hours} · Senior: ${m.priceSenior}',
              leadingIcon: Icons.account_balance_rounded,
              headerTrailing: SeniorBadge(
                label: m.isFree
                    ? 'Gratis'
                    : m.hasMayDiscount
                        ? '-50% Mayo'
                        : 'Estándar',
                variant: (m.isFree || m.hasMayDiscount)
                    ? SeniorBadgeVariant.seniorDiscount
                    : SeniorBadgeVariant.juneStandard,
                compact: true,
              ),
              expandedText: m.desc,
              footer: ActionButtonRow(
                children: [
                  PrimaryActionButton.kind(
                    kind: EgeoActionKind.viewGuide,
                    label: 'Ver ficha',
                    onPressed: () => context.push('/monuments/${m.id}'),
                  ),
                  if (m.coords != null)
                    PrimaryActionButton.kind(
                      kind: EgeoActionKind.navigateGoogleMaps,
                      label: 'Google Maps',
                      onPressed: () => MapsLauncher.navigateToPoint(
                        context: context,
                        point: m.coords!,
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _DayNavStrip extends StatelessWidget {
  const _DayNavStrip({required this.currentDay, required this.totalDays});

  final int currentDay;
  final int totalDays;

  @override
  Widget build(BuildContext context) {
    final egeo = context.egeo;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: egeo.surface,
        border: Border(bottom: BorderSide(color: egeo.surfaceBorder, width: egeo.borderWidth)),
      ),
      child: Row(
        children: [
          TextButton.icon(
            onPressed: currentDay > 1
                ? () => context.pushReplacement('/days/${currentDay - 1}')
                : null,
            icon: const Icon(Icons.chevron_left_rounded),
            label: Text(currentDay > 1 ? 'Día ${currentDay - 1}' : 'Inicio'),
            style: TextButton.styleFrom(minimumSize: const Size(48, 44)),
          ),
          Expanded(
            child: Center(
              child: Text(
                'Día $currentDay de $totalDays',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontWeight: FontWeight.w700,
                  color: egeo.textMain,
                ),
              ),
            ),
          ),
          TextButton.icon(
            onPressed: currentDay < totalDays
                ? () => context.pushReplacement('/days/${currentDay + 1}')
                : null,
            icon: const Icon(Icons.chevron_right_rounded),
            label: Text(currentDay < totalDays ? 'Día ${currentDay + 1}' : 'Fin'),
            iconAlignment: IconAlignment.end,
            style: TextButton.styleFrom(minimumSize: const Size(48, 44)),
          ),
        ],
      ),
    );
  }
}
