import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/widgets/egeo_widgets.dart';
import '../../data/models/models.dart';
import '../../data/repositories/trip_repository.dart';
import '../drawer/egeo_drawer.dart';
import '../maps/aegean_osm_map.dart';

/// Programa por isla (8 entradas / 9 islas) con Bottom Navigation Bar contextual:
/// `Tarjetas` · `Tabla` · `Mapa OSM`.
class IslandsListPage extends ConsumerStatefulWidget {
  const IslandsListPage({super.key});

  @override
  ConsumerState<IslandsListPage> createState() => _IslandsListPageState();
}

class _IslandsListPageState extends ConsumerState<IslandsListPage> {
  int _viewIndex = 0;

  @override
  Widget build(BuildContext context) {
    final repoAsync = ref.watch(tripRepositoryProvider);

    return Scaffold(
      drawer: const EgeoDrawer(),
      appBar: AppBar(
        title: const Text('Islas (9 islas · 7 bases)'),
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
          _ => _buildMapView(context, repo),
        },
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

  Widget _buildCardsView(BuildContext context, TripRepository repo) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      itemCount: repo.islands.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, idx) {
        final isl = repo.islands[idx];
        final islDays = repo.getDaysForIsland(isl.id);
        final acc = repo.getAccommodationForIsland(isl.id);

        return ExpandableSummaryCard(
          title: isl.name,
          summary: '${isl.daysCount} · ${isl.totalKm} (${isl.totalDrivingTime})',
          leadingIcon: Icons.landscape_rounded,
          headerTrailing: SeniorBadge(
            label: isl.justification.nights > 0 ? '${isl.justification.nights}n' : 'Exc.',
            variant: isl.justification.nights > 0
                ? SeniorBadgeVariant.info
                : SeniorBadgeVariant.recommended,
            compact: true,
          ),
          highlights: isl.highlights.take(3).toList(),
          expandedText: '${isl.description}\n\n'
              'Por qué estos días: ${isl.justification.whyDays}\n\n'
              'Playas: ${isl.justification.beaches}',
          footer: ActionButtonRow(
            children: [
              PrimaryActionButton.kind(
                kind: EgeoActionKind.viewGuide,
                label: 'Ver isla',
                onPressed: () => context.push('/islands/${isl.id}'),
              ),
              PrimaryActionButton.kind(
                kind: EgeoActionKind.viewMap,
                onPressed: () => context.push('/maps?island=${isl.id}'),
              ),
              if (islDays.isNotEmpty)
                PrimaryActionButton.kind(
                  kind: EgeoActionKind.viewDay,
                  label: 'Día ${islDays.first.day}',
                  onPressed: () => context.push('/days/${islDays.first.day}'),
                ),
              if (acc != null)
                PrimaryActionButton.kind(
                  kind: EgeoActionKind.viewAccommodation,
                  label: 'Hotel',
                  onPressed: () => context.push('/accommodations/${acc.id}'),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTableView(BuildContext context, TripRepository repo) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 28),
      children: [
        CompactDataTable<Island>(
          columns: [
            CompactTableColumn(
              header: 'Isla',
              flex: 3,
              cellBuilder: (context, isl) => Text(
                isl.name,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            CompactTableColumn(
              header: 'Noches',
              flex: 1,
              alignment: Alignment.center,
              cellBuilder: (context, isl) => SeniorBadge(
                label: isl.justification.nights > 0 ? '${isl.justification.nights}n' : 'Exc.',
                compact: true,
              ),
            ),
            CompactTableColumn(
              header: 'Km / Tiempo',
              flex: 2,
              alignment: Alignment.centerRight,
              cellBuilder: (context, isl) => Text(
                '${isl.totalKm}\n${isl.totalDrivingTime}',
                textAlign: TextAlign.right,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
          items: repo.islands,
          onRowTap: (isl) => context.push('/islands/${isl.id}'),
        ),
      ],
    );
  }

  Widget _buildMapView(BuildContext context, TripRepository repo) {
    final markers = [
      for (final isl in repo.islands)
        MapPointMarker(
          title: isl.name,
          subtitle: '${isl.daysCount} · ${isl.totalKm}',
          badge: isl.justification.badge,
          point: isl.mapCenter,
          kind: MapMarkerKind.island,
          routePath: '/islands/${isl.id}',
        ),
    ];

    return AegeanOsmMap(
      title: 'Las 9 islas del Egeo',
      markers: markers,
      initialCenter: const GeoPoint(36.95, 26.0),
      initialZoom: 7.0,
      showLegend: false,
    );
  }
}
