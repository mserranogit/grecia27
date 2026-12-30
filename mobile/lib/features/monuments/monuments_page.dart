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

/// Catálogo de los 50 monumentos y parajes naturales con filtros por isla y tarifa,
/// y Bottom Navigation Bar contextual: `Tarjetas` · `Tabla` · `Mapa OSM`.
class MonumentsPage extends ConsumerStatefulWidget {
  const MonumentsPage({super.key});

  @override
  ConsumerState<MonumentsPage> createState() => _MonumentsPageState();
}

class _MonumentsPageState extends ConsumerState<MonumentsPage> {
  int _viewIndex = 0;
  String _selectedIsland = 'all';
  String _fareFilter = 'all'; // all | free | may50

  List<Monument> _filter(TripRepository repo) {
    return repo.allMonuments.where((m) {
      if (_selectedIsland != 'all' && m.islandId != _selectedIsland) {
        return false;
      }
      if (_fareFilter == 'free' && !m.isFree) return false;
      if (_fareFilter == 'may50' && !m.hasMayDiscount) return false;
      return true;
    }).toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final repoAsync = ref.watch(tripRepositoryProvider);
    final egeo = context.egeo;

    return Scaffold(
      drawer: const EgeoDrawer(),
      appBar: AppBar(
        title: const Text('Monumentos y Guías'),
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
        data: (repo) {
          final filtered = _filter(repo);
          return Column(
            children: [
              // Filtros rápidos por tarifa e isla
              Container(
                color: egeo.surface,
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  children: [
                    SizedBox(
                      height: 38,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        children: [
                          for (final (id, label) in const [
                            ('all', 'Todas tarifas'),
                            ('may50', '-50% Mayo 65+'),
                            ('free', 'Gratis'),
                          ])
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: _fareFilter == id ? Colors.white : egeo.textMain)),
                                selected: _fareFilter == id,
                                selectedColor: egeo.senior,
                                backgroundColor: egeo.surfaceSubtle,
                                showCheckmark: false,
                                onSelected: (_) => setState(() => _fareFilter = id),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      height: 38,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text('Todas islas (${repo.allMonuments.length})', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: _selectedIsland == 'all' ? Colors.white : egeo.textMain)),
                              selected: _selectedIsland == 'all',
                              selectedColor: egeo.accent,
                              backgroundColor: egeo.surfaceSubtle,
                              showCheckmark: false,
                              onSelected: (_) => setState(() => _selectedIsland = 'all'),
                            ),
                          ),
                          for (final isl in repo.islands)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(isl.name, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: _selectedIsland == isl.id ? Colors.white : egeo.textMain)),
                                selected: _selectedIsland == isl.id,
                                selectedColor: egeo.accent,
                                backgroundColor: egeo.surfaceSubtle,
                                showCheckmark: false,
                                onSelected: (_) => setState(() => _selectedIsland = isl.id),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Divider(color: egeo.surfaceBorder, height: 1),
              Expanded(
                child: switch (_viewIndex) {
                  0 => _buildCardsView(context, repo, filtered),
                  1 => _buildTableView(context, filtered),
                  _ => _buildMapView(context, filtered),
                },
              ),
            ],
          );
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

  Widget _buildCardsView(BuildContext context, TripRepository repo, List<Monument> list) {
    if (list.isEmpty) {
      return const Center(child: Text('No hay monumentos con ese filtro.'));
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      itemCount: list.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, idx) {
        final m = list[idx];
        final days = repo.getDaysForMonument(m.id);
        return ExpandableSummaryCard(
          title: m.name,
          summary: '${m.island} · ${m.hours}',
          leadingIcon: Icons.account_balance_rounded,
          headerTrailing: SeniorBadge(
            label: m.isFree
                ? 'Gratis'
                : m.hasMayDiscount
                    ? '-50% Mayo'
                    : 'Junio',
            variant: (m.isFree || m.hasMayDiscount)
                ? SeniorBadgeVariant.seniorDiscount
                : SeniorBadgeVariant.juneStandard,
            compact: true,
          ),
          highlights: [
            'General: ${m.priceGeneral} · Senior: ${m.priceSenior}',
            m.location,
          ],
          expandedText: m.desc,
          footer: ActionButtonRow(
            children: [
              PrimaryActionButton.kind(
                kind: EgeoActionKind.viewGuide,
                label: 'Ver ficha',
                onPressed: () => context.push('/monuments/${m.id}'),
              ),
              if (days.isNotEmpty)
                PrimaryActionButton.kind(
                  kind: EgeoActionKind.viewDay,
                  label: 'Día ${days.first.day}',
                  onPressed: () => context.push('/days/${days.first.day}'),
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
        );
      },
    );
  }

  Widget _buildTableView(BuildContext context, List<Monument> list) {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        CompactDataTable<Monument>(
          columns: [
            CompactTableColumn(header: 'Monumento', flex: 4, cellBuilder: (c, m) => Text('${m.name}\n${m.island}', maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(c).textTheme.titleSmall)),
            CompactTableColumn(header: 'Horario', flex: 2, cellBuilder: (c, m) => Text(m.hours, maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(c).textTheme.bodySmall)),
            CompactTableColumn(header: 'Senior', flex: 2, alignment: Alignment.centerRight, cellBuilder: (c, m) => Text(m.priceSenior, maxLines: 2, textAlign: TextAlign.right, style: Theme.of(c).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700, color: m.isFree || m.hasMayDiscount ? c.egeo.senior : c.egeo.textMain))),
          ],
          items: list,
          onRowTap: (m) => context.push('/monuments/${m.id}'),
        ),
      ],
    );
  }

  Widget _buildMapView(BuildContext context, List<Monument> list) {
    final markers = [
      for (final m in list)
        if (m.coords != null)
          MapPointMarker(
            title: m.name,
            subtitle: '${m.island} · ${m.priceSenior}',
            badge: m.isFree ? 'Gratis' : (m.hasMayDiscount ? '-50%' : null),
            point: m.coords!,
            kind: MapMarkerKind.monument,
            routePath: '/monuments/${m.id}',
          ),
    ];

    return AegeanOsmMap(
      key: ValueKey('mon-map-$_selectedIsland-$_fareFilter'),
      title: 'Mapa de monumentos (${markers.length})',
      markers: markers,
      initialCenter: const GeoPoint(36.95, 26.0),
      initialZoom: 7.0,
      enableClustering: true,
      showLegend: false,
    );
  }
}
