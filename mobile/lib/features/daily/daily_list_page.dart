import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme/egeo_tokens.dart';
import '../../core/widgets/egeo_widgets.dart';
import '../../data/models/models.dart';
import '../../data/repositories/trip_repository.dart';
import '../drawer/egeo_drawer.dart';
import '../maps/aegean_osm_map.dart';
import '../maps/maps_launcher.dart';

/// Programa diario (22 días) con Bottom Navigation Bar contextual:
/// `Tarjetas` · `Tabla` · `Mapa OSM`.
class DailyListPage extends ConsumerStatefulWidget {
  const DailyListPage({super.key});

  @override
  ConsumerState<DailyListPage> createState() => _DailyListPageState();
}

class _DailyListPageState extends ConsumerState<DailyListPage> {
  int _viewIndex = 0;

  @override
  Widget build(BuildContext context) {
    final repoAsync = ref.watch(tripRepositoryProvider);

    return Scaffold(
      drawer: const EgeoDrawer(),
      appBar: AppBar(
        title: const Text('Programa diario (18 días)'),
        actions: [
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
        data: (repo) => switch (_viewIndex) {
          0 => _buildCardsView(context, repo),
          1 => _buildTableView(context, repo),
          _ => _buildGlobalMapView(context, repo),
        },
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
        selectedIndex: _viewIndex,
        onChanged: (idx) => setState(() => _viewIndex = idx),
      ),
    );
  }

  Widget _buildCardsView(BuildContext context, TripRepository repo) {
    final egeo = context.egeo;
    final theme = Theme.of(context);

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      itemCount: repo.days.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, idx) {
        final day = repo.days[idx];
        final route = repo.getRouteForDay(day.day);
        final acc = repo.getAccommodationForDay(day.day);

        return ExpandableSummaryCard(
          title: 'Día ${day.day} · ${day.island}',
          summary: '${day.title}\n${day.date}',
          leadingIcon: day.hasMaySeniorDiscount
              ? Icons.verified_rounded
              : Icons.calendar_today_rounded,
          headerTrailing: SeniorBadge(
            label: day.hasMaySeniorDiscount ? '-50% 65+' : 'Junio',
            variant: day.hasMaySeniorDiscount
                ? SeniorBadgeVariant.seniorDiscount
                : SeniorBadgeVariant.juneStandard,
            compact: true,
          ),
          highlights: [
            if (route != null)
              '${day.logistics.type} · ${route.totalDrivingKm} km coche (${route.totalDrivingMin.round()} min)',
            if (acc != null) 'Noche: ${acc.name} (A) / ${acc.optionB.name} (B)',
            if (acc == null) 'Regreso a Madrid (sin pernocta)',
          ],
          expandedText: '${day.summary}\n\n'
              'Mañana: ${day.itinerary.morning}\n\n'
              'Tarde: ${day.itinerary.afternoon}\n\n'
              'Noche: ${day.itinerary.evening}',
          footer: ActionButtonRow(
            children: [
              PrimaryActionButton.kind(
                kind: EgeoActionKind.viewDay,
                onPressed: () => context.push('/days/${day.day}'),
              ),
              PrimaryActionButton.kind(
                kind: EgeoActionKind.viewMap,
                onPressed: () => context.push('/maps?day=${day.day}'),
              ),
              if (acc != null)
                PrimaryActionButton.kind(
                  kind: EgeoActionKind.viewAccommodation,
                  label: 'Alojamiento',
                  onPressed: () => context.push('/accommodations/${acc.id}'),
                ),
            ],
          ),
        );
      },
    ).let((w) => Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: egeo.surface,
              child: Text(
                'Días 1–8 (mayo): -50% UE 65+ estatal · Días 9–18 (junio): tarifa general (solo 40 € total)',
                style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            Divider(color: egeo.surfaceBorder, height: 1),
            Expanded(child: w),
          ],
        ));
  }

  Widget _buildTableView(BuildContext context, TripRepository repo) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 28),
      children: [
        CompactDataTable<ItineraryDay>(
          columns: [
            CompactTableColumn(
              header: 'Día',
              flex: 1,
              cellBuilder: (context, d) => Text(
                'D${d.day}',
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
              cellBuilder: (context, d) => Text(
                d.island,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            CompactTableColumn(
              header: 'Plan',
              flex: 3,
              cellBuilder: (context, d) => Text(
                d.title,
                maxLines: 2,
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
              cellBuilder: (context, d) => SeniorBadge(
                label: d.hasMaySeniorDiscount ? '-50%' : 'Jun',
                variant: d.hasMaySeniorDiscount
                    ? SeniorBadgeVariant.seniorDiscount
                    : SeniorBadgeVariant.juneStandard,
                compact: true,
              ),
            ),
          ],
          items: repo.days,
          onRowTap: (d) => context.push('/days/${d.day}'),
        ),
      ],
    );
  }

  Widget _buildGlobalMapView(BuildContext context, TripRepository repo) {
    final markers = <MapPointMarker>[
      for (final d in repo.days)
        MapPointMarker(
          title: 'Día ${d.day} · ${d.island}',
          subtitle: d.title,
          badge: d.hasMaySeniorDiscount ? '-50%' : null,
          point: d.mapCenter,
          kind: MapMarkerKind.island,
          orderNumber: d.day,
          routePath: '/days/${d.day}',
        ),
    ];

    final allSegments = <RouteSegment>[
      for (final fe in repo.ferries)
        RouteSegment(
          from: fe.depPort.name,
          to: fe.arrPort.name,
          fromCoords: fe.depPort.coords,
          toCoords: fe.arrPort.coords,
          mode: RouteMode.sea,
          polyline: repo.getFerryTrack(fe.id)?.polyline ?? '',
          distanceKm: repo.getFerryTrack(fe.id)?.distanceKm ?? 0,
          durationMin: repo.getFerryTrack(fe.id)?.durationMin ?? 0,
          source: 'ferry',
        ),
    ];

    return AegeanOsmMap(
      title: 'Recorrido completo (18 días)',
      markers: markers,
      routeSegments: allSegments,
      initialCenter: const GeoPoint(36.95, 26.0),
      initialZoom: 7.0,
      enableClustering: true,
      onOpenExternalRoute: () => MapsLauncher.openDayRoute(
        context: context,
        day: repo.days.first,
      ),
    );
  }
}

extension<T> on T {
  R let<R>(R Function(T value) block) => block(this);
}
