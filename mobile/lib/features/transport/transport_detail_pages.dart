import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme/egeo_tokens.dart';
import '../../core/utils/external_launcher.dart';
import '../../core/widgets/egeo_widgets.dart';
import '../drawer/egeo_drawer.dart';
import '../maps/aegean_osm_map.dart';

class FlightDetailPage extends ConsumerWidget {
  const FlightDetailPage({super.key, required this.flightId});

  final String flightId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(tripRepositoryProvider).value;
    final fl = repo?.flights.where((f) => f.id == flightId).firstOrNull;
    if (fl == null) {
      return Scaffold(appBar: AppBar(title: const Text('Vuelo')), body: const Center(child: Text('Vuelo no encontrado.')));
    }

    return Scaffold(
      drawer: const EgeoDrawer(),
      appBar: AppBar(title: Text(fl.route)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ExpandableSummaryCard(
            title: fl.route,
            summary: '${fl.dayLabel} · ${fl.airline}',
            leadingIcon: Icons.flight_takeoff_rounded,
            headerTrailing: SeniorBadge(label: fl.duration, compact: true),
            highlights: ['Precio: ${fl.price}', 'Salida: ${fl.departure}', 'Llegada: ${fl.arrival}'],
            initiallyExpanded: true,
            expandedText: '${fl.note}\n\nPresentación: ${fl.times.presentation} · Seguridad: ${fl.times.security} · Embarque: ${fl.times.boarding}',
          ),
          const SizedBox(height: 14),
          if (fl.dayNumber != null)
            PrimaryActionButton.kind(
              kind: EgeoActionKind.viewDay,
              label: 'Ir al Día ${fl.dayNumber}',
              expanded: true,
              onPressed: () => context.push('/days/${fl.dayNumber}'),
            ),
          const SizedBox(height: 14),
          for (final link in fl.links)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ExternalLinkButton(
                title: link.title,
                subtitle: link.url,
                icon: Icons.open_in_new_rounded,
                onTap: () => ExternalLauncher.openUrl(context, link.url),
              ),
            ),
        ],
      ),
    );
  }
}

class FerryDetailPage extends ConsumerWidget {
  const FerryDetailPage({super.key, required this.ferryId});

  final String ferryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(tripRepositoryProvider).value;
    final fe = repo?.ferries.where((f) => f.id == ferryId).firstOrNull;
    if (fe == null || repo == null) {
      return Scaffold(appBar: AppBar(title: const Text('Ferry')), body: const Center(child: Text('Ferry no encontrado.')));
    }
    final track = repo.getFerryTrack(fe.id);

    return Scaffold(
      drawer: const EgeoDrawer(),
      appBar: AppBar(title: Text(fe.route)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ExpandableSummaryCard(
            title: fe.route,
            summary: '${fe.dayLabel} · ${fe.operator}',
            leadingIcon: Icons.directions_boat_rounded,
            headerTrailing: SeniorBadge(label: fe.duration, compact: true),
            highlights: ['Precio: ${fe.price}', 'Horarios: ${fe.schedule}', 'Embarque: ${fe.times}'],
            initiallyExpanded: true,
            expandedText: 'Nota senior: ${fe.seniorNote}',
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(EgeoMetrics.radiusLg),
            child: AegeanOsmMap(
              title: fe.route,
              markers: [
                MapPointMarker(title: fe.depPort.name, subtitle: 'Salida', point: fe.depPort.coords, kind: MapMarkerKind.port),
                MapPointMarker(title: fe.arrPort.name, subtitle: 'Llegada', point: fe.arrPort.coords, kind: MapMarkerKind.port),
              ],
              extraPolylines: [
                if (track != null)
                  Polyline(
                    points: track.points.map((p) => LatLng(p.lat, p.lng)).toList(),
                    color: const Color(0xFF0096C7),
                    strokeWidth: 4.0,
                    pattern: StrokePattern.dotted(spacingFactor: 2.2),
                  ),
              ],
              minHeight: 240,
              showLegend: false,
            ),
          ),
          const SizedBox(height: 14),
          if (fe.dayNumber != null)
            PrimaryActionButton.kind(
              kind: EgeoActionKind.viewDay,
              label: 'Ir al Día ${fe.dayNumber}',
              expanded: true,
              onPressed: () => context.push('/days/${fe.dayNumber}'),
            ),
          const SizedBox(height: 10),
          ExternalLinkButton(
            title: 'Web oficial · ${fe.operator}',
            subtitle: fe.link,
            icon: Icons.directions_boat_rounded,
            onTap: () => ExternalLauncher.openUrl(context, fe.link),
          ),
        ],
      ),
    );
  }
}

class CarRentalDetailPage extends ConsumerWidget {
  const CarRentalDetailPage({super.key, required this.islandId});

  final String islandId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(tripRepositoryProvider).value;
    final car = repo?.getCarRentalForIsland(islandId);
    if (car == null || repo == null) {
      return Scaffold(appBar: AppBar(title: const Text('Coche')), body: const Center(child: Text('Alquiler no encontrado.')));
    }
    final egeo = context.egeo;

    return Scaffold(
      drawer: const EgeoDrawer(),
      appBar: AppBar(title: Text('Coche · ${car.island}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ExpandableSummaryCard(
            title: '${car.provider} (${car.days} días)',
            summary: '${car.carType} · ${car.cost}',
            leadingIcon: Icons.directions_car_rounded,
            headerTrailing: const SeniorBadge(label: 'SCDW 0€', variant: SeniorBadgeVariant.carNoSurcharge, compact: true),
            highlights: [
              'Oficina: ${car.office}',
              if (car.mapAddress.isNotEmpty) 'Dirección: ${car.mapAddress}',
              'Base: ${car.baseCost} · Seguro: ${car.insuranceCost}',
              car.seniorTerms,
            ],
            initiallyExpanded: true,
            expandedText: '${repo.carRentalData.seniorPolicy.details}\n\n${repo.carRentalData.insurancePolicy.details}',
          ),
          const SizedBox(height: 14),
          if (car.mapUrl.isNotEmpty) ...[
            PrimaryActionButton.kind(
              kind: EgeoActionKind.navigateGoogleMaps,
              label: 'Ir a mapa (a pie desde mi ubicación)',
              expanded: true,
              onPressed: () => ExternalLauncher.openUrl(context, car.mapUrl),
            ),
            const SizedBox(height: 10),
          ],
          ExternalLinkButton(
            title: 'Ir a ${car.provider}',
            subtitle: car.link,
            icon: Icons.open_in_new_rounded,
            accentColor: egeo.senior,
            onTap: () => ExternalLauncher.openUrl(context, car.link),
          ),
          const SizedBox(height: 10),
          PrimaryActionButton.kind(
            kind: EgeoActionKind.viewMap,
            label: 'Ver isla en mapa OSM',
            expanded: true,
            onPressed: () => context.push('/maps?island=${car.islandId}'),
          ),
        ],
      ),
    );
  }
}
