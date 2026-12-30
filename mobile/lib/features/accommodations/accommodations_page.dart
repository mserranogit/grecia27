import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme/egeo_tokens.dart';
import '../../core/utils/external_launcher.dart';
import '../../core/widgets/egeo_widgets.dart';
import '../../data/models/models.dart';
import '../../data/repositories/trip_repository.dart';
import '../drawer/egeo_drawer.dart';
import '../maps/aegean_osm_map.dart';
import '../maps/maps_launcher.dart';

/// Alojamientos (7 bases · 21 noches) comparando Opción A (apartamento) vs Opción B (hotel)
/// con Bottom Navigation Bar contextual: `Tarjetas` · `Tabla A/B` · `Mapa OSM`.
class AccommodationsPage extends ConsumerStatefulWidget {
  const AccommodationsPage({super.key});

  @override
  ConsumerState<AccommodationsPage> createState() => _AccommodationsPageState();
}

class _AccommodationsPageState extends ConsumerState<AccommodationsPage> {
  int _viewIndex = 0;

  @override
  Widget build(BuildContext context) {
    final repoAsync = ref.watch(tripRepositoryProvider);

    return Scaffold(
      drawer: const EgeoDrawer(),
      appBar: AppBar(
        title: const Text('Alojamientos (A/B)'),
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
          ContextualViewItem(label: 'Tabla A/B', icon: Icons.table_rows_outlined, selectedIcon: Icons.table_rows_rounded),
          ContextualViewItem(label: 'Mapa OSM', icon: Icons.map_outlined, selectedIcon: Icons.map_rounded),
        ],
        selectedIndex: _viewIndex,
        onChanged: (idx) => setState(() => _viewIndex = idx),
      ),
    );
  }

  Widget _buildCardsView(BuildContext context, TripRepository repo) {
    final egeo = context.egeo;
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: egeo.surface,
            borderRadius: BorderRadius.circular(EgeoMetrics.radiusMd),
            border: Border.all(color: egeo.surfaceBorder, width: egeo.borderWidth),
          ),
          child: Text(
            'Opción A (apartamentos): base ${repo.budget.baseOptionA.totalTwoPax} · '
            'Opción B (hoteles): base ${repo.budget.baseOptionB.totalTwoPax} (${repo.budget.baseOptionB.diffVsA ?? '+368 €'}).',
            style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 14),
        for (final acc in repo.accommodations) ...[
          ExpandableSummaryCard(
            title: '${acc.island} · ${acc.nightsCount} noches',
            summary: 'A: ${acc.name} (${acc.priceNight}/n) · B: ${acc.optionB.name} (${acc.optionB.priceNight}/n)',
            leadingIcon: Icons.hotel_rounded,
            headerTrailing: SeniorBadge(
              label: acc.optionB.diffVsA,
              variant: acc.optionB.diffVsA.startsWith('-')
                  ? SeniorBadgeVariant.seniorDiscount
                  : SeniorBadgeVariant.info,
              compact: true,
            ),
            highlights: [
              'A: ${acc.rating} · ${acc.priceTotal}',
              'B: ${acc.optionB.stars} · ${acc.optionB.rating} · ${acc.optionB.totalWithTax}',
              'Veredicto: ${acc.verdict}',
            ],
            expandedChild: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Ubicación: ${acc.location}', style: theme.textTheme.bodyMedium),
                const SizedBox(height: 6),
                Text('Opción A: ${acc.highlights}', style: theme.textTheme.bodyMedium),
                const SizedBox(height: 8),
                Text(
                  'Opción B (${acc.optionB.name}): Desayuno ${acc.optionB.breakfast}. Parking: ${acc.optionB.parking}',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                ExternalLinkButton(
                  title: 'Booking · Opción A (${acc.name})',
                  subtitle: acc.priceTotal,
                  icon: Icons.apartment_rounded,
                  onTap: () => ExternalLauncher.openUrl(context, acc.url),
                ),
                const SizedBox(height: 8),
                ExternalLinkButton(
                  title: 'Booking · Opción B (${acc.optionB.name})',
                  subtitle: acc.optionB.totalWithTax,
                  icon: Icons.hotel_rounded,
                  accentColor: egeo.gold,
                  onTap: () => ExternalLauncher.openUrl(context, acc.optionB.url),
                ),
              ],
            ),
            footer: ActionButtonRow(
              children: [
                PrimaryActionButton.kind(
                  kind: EgeoActionKind.viewAccommodation,
                  label: 'Ver ficha',
                  onPressed: () => context.push('/accommodations/${acc.id}'),
                ),
                PrimaryActionButton.kind(
                  kind: EgeoActionKind.navigateGoogleMaps,
                  label: 'Google Maps',
                  onPressed: () => MapsLauncher.navigateToPoint(
                    context: context,
                    point: acc.coords,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _buildTableView(BuildContext context, TripRepository repo) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 28),
      children: [
        CompactDataTable<Accommodation>(
          columns: [
            CompactTableColumn(
              header: 'Isla',
              flex: 2,
              cellBuilder: (context, a) => Text(
                '${a.island}\n(${a.nightsCount}n)',
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            CompactTableColumn(
              header: 'Opción A',
              flex: 3,
              cellBuilder: (context, a) => Text(
                '${a.name}\n${a.priceNight}/n',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.egeo.textMain),
              ),
            ),
            CompactTableColumn(
              header: 'Opción B',
              flex: 3,
              cellBuilder: (context, a) => Text(
                '${a.optionB.name}\n${a.optionB.priceNight}/n',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.egeo.textMain),
              ),
            ),
            CompactTableColumn(
              header: 'Dif.',
              flex: 2,
              alignment: Alignment.centerRight,
              cellBuilder: (context, a) => SeniorBadge(
                label: a.optionB.diffVsA,
                variant: a.optionB.diffVsA.startsWith('-')
                    ? SeniorBadgeVariant.seniorDiscount
                    : SeniorBadgeVariant.juneStandard,
                compact: true,
              ),
            ),
          ],
          items: repo.accommodations,
          onRowTap: (a) => context.push('/accommodations/${a.id}'),
        ),
      ],
    );
  }

  Widget _buildMapView(BuildContext context, TripRepository repo) {
    return AegeanOsmMap(
      title: 'Mapa de las 5 bases de alojamiento',
      markers: [
        for (final acc in repo.accommodations)
          MapPointMarker(
            title: '${acc.island} · ${acc.name}',
            subtitle: 'A: ${acc.priceNight}/n · B: ${acc.optionB.name} (${acc.optionB.priceNight}/n)',
            badge: '${acc.nightsCount}n',
            point: acc.coords,
            kind: MapMarkerKind.hotel,
            routePath: '/accommodations/${acc.id}',
          ),
      ],
      initialCenter: const GeoPoint(36.95, 26.0),
      initialZoom: 7.0,
      showLegend: false,
    );
  }
}
