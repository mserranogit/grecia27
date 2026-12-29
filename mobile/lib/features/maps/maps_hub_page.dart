import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme/egeo_tokens.dart';
import '../../core/widgets/egeo_widgets.dart';
import '../../data/models/models.dart';
import '../../data/repositories/trip_repository.dart';
import '../drawer/egeo_drawer.dart';
import 'aegean_osm_map.dart';
import 'maps_launcher.dart';

/// Hub global de Mapas y Rutas OSM con Bottom Navigation Bar contextual:
/// `Por Día` · `Por Isla` · `Desplazamientos`.
class MapsHubPage extends ConsumerStatefulWidget {
  const MapsHubPage({
    super.key,
    this.initialDay,
    this.initialIslandId,
    this.initialTab = 0,
  });

  final int? initialDay;
  final String? initialIslandId;
  final int initialTab;

  @override
  ConsumerState<MapsHubPage> createState() => _MapsHubPageState();
}

class _MapsHubPageState extends ConsumerState<MapsHubPage> {
  late int _tabIndex;
  late int _selectedDay;
  late String _selectedIslandId;
  String _transportFilter = 'ferries'; // ferries | flights | hotels

  @override
  void initState() {
    super.initState();
    _selectedDay = widget.initialDay ?? 1;
    _selectedIslandId = widget.initialIslandId ?? 'mykonos';
    if (widget.initialIslandId != null && widget.initialDay == null) {
      _tabIndex = 1;
    } else {
      _tabIndex = widget.initialTab.clamp(0, 2);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repoAsync = ref.watch(tripRepositoryProvider);

    return Scaffold(
      drawer: const EgeoDrawer(),
      appBar: AppBar(
        title: const Text('Mapas y Rutas OSM'),
        actions: [
          IconButton(
            tooltip: 'Gestor de Mapas Offline',
            icon: const Icon(Icons.download_for_offline_rounded),
            onPressed: () => context.push('/maps/offline'),
          ),
          IconButton(
            tooltip: 'Buscador global',
            icon: const Icon(Icons.search_rounded),
            onPressed: () => context.push('/search'),
          ),
        ],
      ),
      body: repoAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error: $err')),
        data: (repo) => switch (_tabIndex) {
          0 => _buildDayMapView(context, repo),
          1 => _buildIslandMapView(context, repo),
          _ => _buildTransportsMapView(context, repo),
        },
      ),
      bottomNavigationBar: ContextualBottomBar(
        items: const [
          ContextualViewItem(
            label: 'Por Día',
            icon: Icons.today_outlined,
            selectedIcon: Icons.today_rounded,
          ),
          ContextualViewItem(
            label: 'Por Isla',
            icon: Icons.landscape_outlined,
            selectedIcon: Icons.landscape_rounded,
          ),
          ContextualViewItem(
            label: 'Desplaz.',
            icon: Icons.directions_boat_outlined,
            selectedIcon: Icons.directions_boat_rounded,
          ),
        ],
        selectedIndex: _tabIndex,
        onChanged: (idx) => setState(() => _tabIndex = idx),
      ),
    );
  }

  Widget _buildDayMapView(BuildContext context, TripRepository repo) {
    final day = repo.getDay(_selectedDay) ?? repo.days.first;
    final route = repo.getRouteForDay(day.day);
    final egeo = context.egeo;

    final markers = <MapPointMarker>[
      for (var i = 0; i < day.waypoints.length; i++)
        MapPointMarker(
          title: day.waypoints[i].name,
          subtitle: day.waypoints[i].desc,
          point: day.waypoints[i].coords,
          kind: MapMarkerKind.fromWaypointType(day.waypoints[i].type),
          orderNumber: i + 1,
          routePath: '/days/${day.day}',
        ),
    ];

    return Column(
      children: [
        // Selector horizontal rápido de los 22 días
        Container(
          color: egeo.surface,
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: repo.days.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, idx) {
                final d = repo.days[idx];
                final selected = d.day == day.day;
                return ChoiceChip(
                  label: Text(
                    'D${d.day} · ${d.island.split(' ').first}',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : egeo.textMain,
                    ),
                  ),
                  selected: selected,
                  selectedColor: egeo.accent,
                  backgroundColor: egeo.surfaceSubtle,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _selectedDay = d.day),
                );
              },
            ),
          ),
        ),
        Expanded(
          child: AegeanOsmMap(
            key: ValueKey('day-map-${day.day}'),
            title: 'Día ${day.day} · ${day.island}',
            markers: markers,
            routeSegments: route?.segments ?? const [],
            initialCenter: day.mapCenter,
            initialZoom: day.zoom,
            onOpenExternalRoute: () => MapsLauncher.openDayRoute(context: context, day: day),
          ),
        ),
        _MapBottomSummaryStrip(
          title: 'Día ${day.day} · ${day.title}',
          metrics: route != null
              ? 'Coche: ${route.totalDrivingKm} km (${route.totalDrivingMin.round()} min) · Pie: ${route.totalFootKm} km'
              : day.logistics.type,
          leftAction: PrimaryActionButton.kind(
            kind: EgeoActionKind.viewDay,
            label: 'Ver día',
            onPressed: () => context.push('/days/${day.day}'),
          ),
          rightAction: PrimaryActionButton.kind(
            kind: EgeoActionKind.navigateGoogleMaps,
            label: 'Google Maps',
            onPressed: () => MapsLauncher.openDayRoute(context: context, day: day),
          ),
        ),
      ],
    );
  }

  Widget _buildIslandMapView(BuildContext context, TripRepository repo) {
    final island = repo.getIsland(_selectedIslandId) ?? repo.islands.first;
    final route = repo.getRoutesForIsland(island.id);
    final monuments = repo.getMonumentsForIsland(island.id);
    final acc = repo.getAccommodationForIsland(island.id);
    final egeo = context.egeo;

    final markers = <MapPointMarker>[
      if (acc != null)
        MapPointMarker(
          title: '${acc.name} (Opción A)',
          subtitle: '${acc.location} · ${acc.priceNight}/n',
          badge: 'Base',
          point: acc.coords,
          kind: MapMarkerKind.hotel,
          routePath: '/accommodations/${acc.id}',
        ),
      for (final m in monuments)
        if (m.coords != null)
          MapPointMarker(
            title: m.name,
            subtitle: '${m.hours} · Senior: ${m.priceSenior}',
            badge: m.isFree
                ? 'Gratis'
                : m.hasMayDiscount
                    ? '-50%'
                    : null,
            point: m.coords!,
            kind: MapMarkerKind.monument,
            routePath: '/monuments/${m.id}',
            walking: island.id == 'delos',
          ),
    ];

    return Column(
      children: [
        Container(
          color: egeo.surface,
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: repo.islands.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, idx) {
                final isl = repo.islands[idx];
                final selected = isl.id == island.id;
                return ChoiceChip(
                  label: Text(
                    isl.name,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : egeo.textMain,
                    ),
                  ),
                  selected: selected,
                  selectedColor: egeo.accent,
                  backgroundColor: egeo.surfaceSubtle,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _selectedIslandId = isl.id),
                );
              },
            ),
          ),
        ),
        Expanded(
          child: AegeanOsmMap(
            key: ValueKey('island-map-${island.id}'),
            title: 'Isla · ${island.name}',
            markers: markers,
            routeSegments: route?.segments ?? const [],
            initialCenter: island.mapCenter,
            initialZoom: island.zoom,
            enableClustering: markers.length > 8,
            onOpenExternalRoute: () => MapsLauncher.openIslandRoute(context: context, island: island),
          ),
        ),
        _MapBottomSummaryStrip(
          title: '${island.name} · ${island.daysCount}',
          metrics: '${island.totalKm} · ${island.totalDrivingTime} · ${monuments.length} monumentos',
          leftAction: PrimaryActionButton.kind(
            kind: EgeoActionKind.viewGuide,
            label: 'Ver isla',
            onPressed: () => context.push('/islands/${island.id}'),
          ),
          rightAction: PrimaryActionButton.kind(
            kind: EgeoActionKind.navigateGoogleMaps,
            label: 'Google Maps',
            onPressed: () => MapsLauncher.openIslandRoute(context: context, island: island),
          ),
        ),
      ],
    );
  }

  Widget _buildTransportsMapView(BuildContext context, TripRepository repo) {
    final egeo = context.egeo;
    final markers = <MapPointMarker>[];
    final extraPolylines = <Polyline>[];
    final segments = <RouteSegment>[];

    if (_transportFilter == 'ferries') {
      for (final fe in repo.ferries) {
        markers.add(
          MapPointMarker(
            title: fe.depPort.name,
            subtitle: '${fe.route} · ${fe.operator} (${fe.duration})',
            badge: fe.dayLabel.split(' ').take(2).join(' '),
            point: fe.depPort.coords,
            kind: MapMarkerKind.port,
            routePath: '/transport/ferries/${fe.id}',
          ),
        );
        final track = repo.getFerryTrack(fe.id);
        if (track != null) {
          extraPolylines.add(
            Polyline(
              points: track.points.map((p) => LatLng(p.lat, p.lng)).toList(),
              color: const Color(0xFF0096C7),
              strokeWidth: 3.4,
              pattern: StrokePattern.dotted(spacingFactor: 2.2),
            ),
          );
        }
      }
    } else if (_transportFilter == 'flights') {
      for (final fl in repo.flights) {
        markers.add(
          MapPointMarker(
            title: '${fl.origin.code} · ${fl.origin.name}',
            subtitle: fl.route,
            point: fl.origin.coords,
            kind: MapMarkerKind.airport,
            routePath: '/transport/flights/${fl.id}',
          ),
        );
        markers.add(
          MapPointMarker(
            title: '${fl.dest.code} · ${fl.dest.name}',
            subtitle: fl.route,
            point: fl.dest.coords,
            kind: MapMarkerKind.airport,
            routePath: '/transport/flights/${fl.id}',
          ),
        );
        final pts = <LatLng>[
          LatLng(fl.origin.coords.lat, fl.origin.coords.lng),
          if (fl.layover != null) LatLng(fl.layover!.coords.lat, fl.layover!.coords.lng),
          LatLng(fl.dest.coords.lat, fl.dest.coords.lng),
        ];
        extraPolylines.add(
          Polyline(
            points: pts,
            color: const Color(0xFF4338CA),
            strokeWidth: 2.8,
            pattern: StrokePattern.dashed(segments: const [10, 7]),
          ),
        );
      }
    } else {
      for (final acc in repo.accommodations) {
        markers.add(
          MapPointMarker(
            title: '${acc.island} · ${acc.name}',
            subtitle: 'A: ${acc.priceNight}/n · B: ${acc.optionB.name} (${acc.optionB.priceNight}/n)',
            badge: '${acc.nightsCount}n',
            point: acc.coords,
            kind: MapMarkerKind.hotel,
            routePath: '/accommodations/${acc.id}',
          ),
        );
      }
    }

    return Column(
      children: [
        Container(
          color: egeo.surface,
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
          child: Row(
            children: [
              for (final (id, label) in const [
                ('ferries', 'Ferris (7)'),
                ('flights', 'Vuelos (3)'),
                ('hotels', 'Alojamientos (7)'),
              ])
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: ChoiceChip(
                      label: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: _transportFilter == id ? Colors.white : egeo.textMain,
                        ),
                      ),
                      selected: _transportFilter == id,
                      selectedColor: egeo.accent,
                      backgroundColor: egeo.surfaceSubtle,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _transportFilter = id),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: AegeanOsmMap(
            key: ValueKey('transport-map-$_transportFilter'),
            title: 'Desplazamientos · $_transportFilter',
            markers: markers,
            routeSegments: segments,
            extraPolylines: extraPolylines,
            initialCenter: const GeoPoint(37.0, 26.0),
            initialZoom: _transportFilter == 'flights' ? 5.2 : 7.2,
            showLegend: false,
          ),
        ),
      ],
    );
  }
}

class _MapBottomSummaryStrip extends StatelessWidget {
  const _MapBottomSummaryStrip({
    required this.title,
    required this.metrics,
    required this.leftAction,
    required this.rightAction,
  });

  final String title;
  final String metrics;
  final Widget leftAction;
  final Widget rightAction;

  @override
  Widget build(BuildContext context) {
    final egeo = context.egeo;
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: BoxDecoration(
        color: egeo.surface,
        border: Border(top: BorderSide(color: egeo.surfaceBorder, width: egeo.borderWidth)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 2),
          Text(
            metrics,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: leftAction),
              const SizedBox(width: 10),
              Expanded(child: rightAction),
            ],
          ),
        ],
      ),
    );
  }
}
