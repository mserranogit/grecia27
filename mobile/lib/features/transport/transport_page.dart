import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme/egeo_tokens.dart';
import '../../core/utils/external_launcher.dart';
import '../../core/widgets/egeo_widgets.dart';
import '../../data/models/models.dart';
import '../../data/repositories/trip_repository.dart';
import '../drawer/egeo_drawer.dart';
import '../maps/aegean_osm_map.dart';

/// Sección de Desplazamientos: selector superior (`Vuelos` / `Ferris` / `Coches SCDW`)
/// + Bottom Navigation Bar contextual (`Tarjetas` · `Tabla` · `Mapa OSM`).
class TransportPage extends ConsumerStatefulWidget {
  const TransportPage({super.key, this.initialTab = 'ferries'});

  final String initialTab;

  @override
  ConsumerState<TransportPage> createState() => _TransportPageState();
}

class _TransportPageState extends ConsumerState<TransportPage> {
  late String _category; // flights | ferries | cars
  int _viewIndex = 0;

  @override
  void initState() {
    super.initState();
    _category = switch (widget.initialTab) {
      'flights' => 'flights',
      'cars' => 'cars',
      _ => 'ferries',
    };
  }

  @override
  Widget build(BuildContext context) {
    final repoAsync = ref.watch(tripRepositoryProvider);
    final egeo = context.egeo;

    return Scaffold(
      drawer: const EgeoDrawer(),
      appBar: AppBar(
        title: const Text('Desplazamientos'),
        actions: [
          IconButton(
            tooltip: 'Buscador global',
            icon: const Icon(Icons.search_rounded),
            onPressed: () => context.push('/search'),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: egeo.surface,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                for (final (id, label, icon) in const [
                  ('flights', 'Vuelos (2)', Icons.flight_takeoff_rounded),
                  ('ferries', 'Ferris (8)', Icons.directions_boat_rounded),
                  ('cars', 'Coches (17d)', Icons.directions_car_rounded),
                ])
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: ChoiceChip(
                        labelPadding: const EdgeInsets.symmetric(horizontal: 2),
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                        avatar: Icon(
                          icon,
                          size: 15,
                          color: _category == id ? Colors.white : egeo.accent,
                        ),
                        label: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: _category == id ? Colors.white : egeo.textMain,
                          ),
                        ),
                        selected: _category == id,
                        selectedColor: egeo.accent,
                        backgroundColor: egeo.surfaceSubtle,
                        showCheckmark: false,
                        onSelected: (_) => setState(() => _category = id),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Divider(color: egeo.surfaceBorder, height: 1),
          Expanded(
            child: repoAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('Error: $err')),
              data: (repo) => switch ((_category, _viewIndex)) {
                ('flights', 0) => _buildFlightsCards(context, repo),
                ('flights', 1) => _buildFlightsTable(context, repo),
                ('flights', _) => _buildFlightsMap(context, repo),
                ('ferries', 0) => _buildFerriesCards(context, repo),
                ('ferries', 1) => _buildFerriesTable(context, repo),
                ('ferries', _) => _buildFerriesMap(context, repo),
                ('cars', 0) => _buildCarsCards(context, repo),
                ('cars', 1) => _buildCarsTable(context, repo),
                _ => _buildCarsMap(context, repo),
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: ContextualBottomBar(
        items: const [
          ContextualViewItem(label: 'Tarjetas', icon: Icons.view_agenda_outlined, selectedIcon: Icons.view_agenda_rounded),
          ContextualViewItem(label: 'Tabla', icon: Icons.table_rows_outlined, selectedIcon: Icons.table_rows_rounded),
          ContextualViewItem(label: 'Mapa OSM', icon: Icons.map_outlined, selectedIcon: Icons.map_rounded),
        ],
        selectedIndex: _viewIndex,
        onChanged: (idx) => setState(() => _viewIndex = idx),
      ),
    );
  }

  // ---- Vuelos ----
  Widget _buildFlightsCards(BuildContext context, TripRepository repo) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: repo.flights.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, idx) {
        final fl = repo.flights[idx];
        return ExpandableSummaryCard(
          title: fl.route,
          summary: '${fl.dayLabel} · ${fl.airline}',
          leadingIcon: Icons.flight_takeoff_rounded,
          headerTrailing: SeniorBadge(label: fl.duration, compact: true),
          highlights: ['Precio est.: ${fl.price}', fl.note],
          expandedChild: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Salida: ${fl.departure}\nLlegada: ${fl.arrival}\nPresentación: ${fl.times.presentation}'),
              const SizedBox(height: 10),
              for (final link in fl.links)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ExternalLinkButton(
                    title: link.title,
                    subtitle: link.url,
                    icon: Icons.open_in_new_rounded,
                    onTap: () => ExternalLauncher.openUrl(context, link.url),
                  ),
                ),
            ],
          ),
          footer: ActionButtonRow(
            children: [
              if (fl.dayNumber != null)
                PrimaryActionButton.kind(
                  kind: EgeoActionKind.viewDay,
                  label: 'Día ${fl.dayNumber}',
                  onPressed: () => context.push('/days/${fl.dayNumber}'),
                ),
              PrimaryActionButton.kind(
                kind: EgeoActionKind.viewRoute,
                label: 'Ver ficha',
                onPressed: () => context.push('/transport/flights/${fl.id}'),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFlightsTable(BuildContext context, TripRepository repo) {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        CompactDataTable<Flight>(
          columns: [
            CompactTableColumn(header: 'Día', flex: 1, cellBuilder: (c, f) => Text('D${f.dayNumber ?? '-'}', style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w800, color: c.egeo.accent))),
            CompactTableColumn(header: 'Ruta', flex: 3, cellBuilder: (c, f) => Text(f.route, style: Theme.of(c).textTheme.titleSmall)),
            CompactTableColumn(header: 'Duración', flex: 2, alignment: Alignment.centerRight, cellBuilder: (c, f) => Text(f.duration, textAlign: TextAlign.right, style: Theme.of(c).textTheme.bodySmall)),
          ],
          items: repo.flights,
          onRowTap: (f) => context.push('/transport/flights/${f.id}'),
        ),
      ],
    );
  }

  Widget _buildFlightsMap(BuildContext context, TripRepository repo) {
    final markers = <MapPointMarker>[];
    final lines = <Polyline>[];
    for (final fl in repo.flights) {
      markers.add(MapPointMarker(title: '${fl.origin.code} · ${fl.origin.name}', subtitle: fl.route, point: fl.origin.coords, kind: MapMarkerKind.airport, routePath: '/transport/flights/${fl.id}'));
      markers.add(MapPointMarker(title: '${fl.dest.code} · ${fl.dest.name}', subtitle: fl.route, point: fl.dest.coords, kind: MapMarkerKind.airport, routePath: '/transport/flights/${fl.id}'));
      lines.add(Polyline(
        points: [
          LatLng(fl.origin.coords.lat, fl.origin.coords.lng),
          if (fl.layover != null) LatLng(fl.layover!.coords.lat, fl.layover!.coords.lng),
          LatLng(fl.dest.coords.lat, fl.dest.coords.lng),
        ],
        color: const Color(0xFF4338CA),
        strokeWidth: 2.8,
        pattern: StrokePattern.dashed(segments: const [10, 8]),
      ));
    }
    return AegeanOsmMap(title: 'Mapa de vuelos Open-Jaw', markers: markers, extraPolylines: lines, initialCenter: const GeoPoint(38.0, 12.0), initialZoom: 4.5, showLegend: false);
  }

  // ---- Ferris ----
  Widget _buildFerriesCards(BuildContext context, TripRepository repo) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: repo.ferries.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, idx) {
        final fe = repo.ferries[idx];
        return ExpandableSummaryCard(
          title: fe.route,
          summary: '${fe.dayLabel} · ${fe.operator}',
          leadingIcon: Icons.directions_boat_rounded,
          headerTrailing: SeniorBadge(label: fe.duration, compact: true),
          highlights: ['Precio: ${fe.price}', 'Horarios: ${fe.schedule}'],
          expandedText: 'Tiempos de embarque: ${fe.times}\n\nNota senior: ${fe.seniorNote}',
          footer: ActionButtonRow(
            children: [
              if (fe.dayNumber != null)
                PrimaryActionButton.kind(
                  kind: EgeoActionKind.viewDay,
                  label: 'Día ${fe.dayNumber}',
                  onPressed: () => context.push('/days/${fe.dayNumber}'),
                ),
              PrimaryActionButton.kind(
                kind: EgeoActionKind.viewRoute,
                label: 'Ver ficha',
                onPressed: () => context.push('/transport/ferries/${fe.id}'),
              ),
              PrimaryActionButton(
                label: 'Naviera',
                icon: Icons.open_in_new_rounded,
                style: PrimaryActionStyle.outlined,
                onPressed: () => ExternalLauncher.openUrl(context, fe.link),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFerriesTable(BuildContext context, TripRepository repo) {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        CompactDataTable<Ferry>(
          columns: [
            CompactTableColumn(header: 'Día', flex: 1, cellBuilder: (c, f) => Text('D${f.dayNumber ?? '-'}', style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w800, color: c.egeo.accent))),
            CompactTableColumn(header: 'Travesía', flex: 3, cellBuilder: (c, f) => Text(f.route, maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(c).textTheme.titleSmall)),
            CompactTableColumn(header: 'Tiempo', flex: 2, alignment: Alignment.centerRight, cellBuilder: (c, f) => Text(f.duration, maxLines: 2, textAlign: TextAlign.right, style: Theme.of(c).textTheme.bodySmall)),
          ],
          items: repo.ferries,
          onRowTap: (f) => context.push('/transport/ferries/${f.id}'),
        ),
      ],
    );
  }

  Widget _buildFerriesMap(BuildContext context, TripRepository repo) {
    final markers = <MapPointMarker>[];
    final lines = <Polyline>[];
    for (final fe in repo.ferries) {
      markers.add(MapPointMarker(title: fe.depPort.name, subtitle: '${fe.route} · ${fe.operator}', point: fe.depPort.coords, kind: MapMarkerKind.port, routePath: '/transport/ferries/${fe.id}'));
      final track = repo.getFerryTrack(fe.id);
      if (track != null) {
        lines.add(Polyline(
          points: track.points.map((p) => LatLng(p.lat, p.lng)).toList(),
          color: const Color(0xFF0096C7),
          strokeWidth: 3.4,
          pattern: StrokePattern.dotted(spacingFactor: 2.2),
        ));
      }
    }
    return AegeanOsmMap(title: 'Mapa de las 7 travesías marítimas', markers: markers, extraPolylines: lines, initialCenter: const GeoPoint(37.0, 26.0), initialZoom: 7.0, showLegend: false);
  }

  // ---- Coches SCDW ----
  Widget _buildCarsCards(BuildContext context, TripRepository repo) {
    final egeo = context.egeo;
    final data = repo.carRentalData;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: egeo.seniorBg,
            borderRadius: BorderRadius.circular(EgeoMetrics.radiusMd),
            border: Border.all(color: egeo.seniorBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('68 años OK · SCDW 0 Franquicia', style: Theme.of(context).textTheme.titleSmall?.copyWith(color: egeo.seniorFg)),
              const SizedBox(height: 4),
              Text(
                '${data.daysTotal} días · Total alquiler: ${data.carRentalTotal} · Combustible est.: ${data.fuelEstimatedTotal}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: egeo.seniorFg),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (final car in data.rentals) ...[
          ExpandableSummaryCard(
            title: '${car.island} · ${car.days} días',
            summary: '${car.provider} · ${car.cost}',
            leadingIcon: Icons.directions_car_rounded,
            headerTrailing: const SeniorBadge(label: 'SCDW', variant: SeniorBadgeVariant.carNoSurcharge, compact: true),
            highlights: [car.carType, 'Oficina: ${car.office}', car.seniorTerms],
            expandedText: 'Tarifa base: ${car.baseCost}\nSeguro SCDW: ${car.insuranceCost}\nTotal: ${car.cost}',
            footer: ActionButtonRow(
              children: [
                if (car.mapUrl.isNotEmpty)
                  PrimaryActionButton.kind(
                    kind: EgeoActionKind.navigateGoogleMaps,
                    label: 'Ir a mapa',
                    onPressed: () => ExternalLauncher.openUrl(context, car.mapUrl),
                  ),
                PrimaryActionButton.kind(
                  kind: EgeoActionKind.viewRoute,
                  label: 'Ver ficha',
                  onPressed: () => context.push('/transport/cars/${car.islandId}'),
                ),
                PrimaryActionButton(
                  label: 'Web agencia',
                  icon: Icons.open_in_new_rounded,
                  style: PrimaryActionStyle.outlined,
                  onPressed: () => ExternalLauncher.openUrl(context, car.link),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _buildCarsTable(BuildContext context, TripRepository repo) {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        CompactDataTable<CarRental>(
          columns: [
            CompactTableColumn(header: 'Isla', flex: 2, cellBuilder: (c, r) => Text(r.island, style: Theme.of(c).textTheme.titleSmall)),
            CompactTableColumn(header: 'Agencia', flex: 2, cellBuilder: (c, r) => Text(r.provider, style: Theme.of(c).textTheme.bodySmall?.copyWith(color: c.egeo.textMain))),
            CompactTableColumn(header: 'Días / Total', flex: 2, alignment: Alignment.centerRight, cellBuilder: (c, r) => Text('${r.days}d · ${r.cost}', textAlign: TextAlign.right, style: Theme.of(c).textTheme.bodySmall)),
          ],
          items: repo.carRentalData.rentals,
          onRowTap: (r) => context.push('/transport/cars/${r.islandId}'),
        ),
      ],
    );
  }

  Widget _buildCarsMap(BuildContext context, TripRepository repo) {
    final markers = [
      for (final car in repo.carRentalData.rentals)
        if (repo.getIsland(car.islandId) != null)
          MapPointMarker(
            title: '${car.island} · ${car.provider}',
            subtitle: '${car.office} · ${car.cost}',
            badge: 'SCDW',
            point: repo.getIsland(car.islandId)!.mapCenter,
            kind: MapMarkerKind.island,
            routePath: '/transport/cars/${car.islandId}',
          ),
    ];
    return AegeanOsmMap(title: 'Mapa de alquileres SCDW', markers: markers, initialCenter: const GeoPoint(36.95, 26.0), initialZoom: 7.0, showLegend: false);
  }
}
