import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme/egeo_tokens.dart';
import '../../core/widgets/egeo_widgets.dart';
import '../audioguides/audio_inline_cards.dart';
import '../drawer/egeo_drawer.dart';
import '../maps/aegean_osm_map.dart';
import '../maps/maps_launcher.dart';

/// Ficha detallada de isla enlazada con sus días, alojamiento, coche SCDW,
/// monumentos y circuito completo en OSM + Google Maps.
class IslandDetailPage extends ConsumerStatefulWidget {
  const IslandDetailPage({super.key, required this.islandId});

  final String islandId;

  @override
  ConsumerState<IslandDetailPage> createState() => _IslandDetailPageState();
}

class _IslandDetailPageState extends ConsumerState<IslandDetailPage> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final repoAsync = ref.watch(tripRepositoryProvider);

    return repoAsync.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (err, _) => Scaffold(body: Center(child: Text('Error: $err'))),
      data: (repo) {
        final island = repo.getIsland(widget.islandId);
        if (island == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Isla')),
            body: const Center(child: Text('Isla no encontrada.')),
          );
        }

        final days = repo.getDaysForIsland(island.id);
        final acc = repo.getAccommodationForIsland(island.id);
        final car = repo.getCarRentalForIsland(island.id);
        final monuments = repo.getMonumentsForIsland(island.id);
        final route = repo.getRoutesForIsland(island.id);
        final egeo = context.egeo;
        final theme = Theme.of(context);

        return Scaffold(
          drawer: const EgeoDrawer(),
          appBar: AppBar(
            title: Text(island.name),
            actions: [
              IconButton(
                tooltip: 'Buscador global',
                icon: const Icon(Icons.search_rounded),
                onPressed: () => context.push('/search'),
              ),
            ],
          ),
          body: switch (_tabIndex) {
            0 => ListView(
                padding: const EdgeInsets.all(16),
                children: [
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
                        SeniorBadge(label: island.justification.badge, compact: true),
                        const SizedBox(height: 10),
                        Text(
                          island.name,
                          style: const TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          island.description,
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
                  ActionButtonRow(
                    children: [
                      PrimaryActionButton.kind(
                        kind: EgeoActionKind.viewMap,
                        onPressed: () => setState(() => _tabIndex = 2),
                      ),
                      PrimaryActionButton.kind(
                        kind: EgeoActionKind.navigateGoogleMaps,
                        label: 'Google Maps',
                        onPressed: () => MapsLauncher.openIslandRoute(
                          context: context,
                          island: island,
                        ),
                      ),
                      if (acc != null)
                        PrimaryActionButton.kind(
                          kind: EgeoActionKind.viewAccommodation,
                          label: 'Alojamiento',
                          onPressed: () => context.push('/accommodations/${acc.id}'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  IslandAudioGuideBanner(islandId: island.id),
                  const SizedBox(height: 14),
                  ExpandableSummaryCard(
                    title: 'Por qué esta estancia',
                    summary: '${island.totalKm} · ${island.totalDrivingTime}',
                    leadingIcon: Icons.info_outline_rounded,
                    highlights: island.highlights,
                    expandedText:
                        'Monumentos: ${island.justification.monuments}\n\n'
                        'Playas: ${island.justification.beaches}\n\n'
                        'Actividades: ${island.justification.activities}\n\n'
                        'Justificación: ${island.justification.whyDays}',
                  ),
                  if (days.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text('Días en ${island.name}', style: theme.textTheme.titleLarge),
                    const SizedBox(height: 8),
                    for (final d in days)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: ExternalLinkButton(
                          title: 'Día ${d.day} · ${d.title}',
                          subtitle: d.date,
                          icon: Icons.calendar_today_rounded,
                          onTap: () => context.push('/days/${d.day}'),
                        ),
                      ),
                  ],
                  if (car != null) ...[
                    const SizedBox(height: 12),
                    ExternalLinkButton(
                      title: 'Coche: ${car.provider} (${car.days} días)',
                      subtitle: '${car.carType} · ${car.cost}',
                      icon: Icons.directions_car_rounded,
                      accentColor: egeo.senior,
                      onTap: () => context.push('/transport/cars/${car.islandId}'),
                    ),
                  ],
                ],
              ),
            1 => ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: monuments.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, idx) {
                  final m = monuments[idx];
                  return ExternalLinkButton(
                    title: m.name,
                    subtitle: '${m.hours} · Senior: ${m.priceSenior}',
                    icon: Icons.account_balance_rounded,
                    accentColor: m.isFree || m.hasMayDiscount ? egeo.senior : egeo.accent,
                    onTap: () => context.push('/monuments/${m.id}'),
                  );
                },
              ),
            _ => AegeanOsmMap(
                key: ValueKey('isl-detail-map-${island.id}'),
                title: 'Circuito ${island.name}',
                markers: [
                  if (acc != null)
                    MapPointMarker(
                      title: acc.name,
                      subtitle: acc.location,
                      point: acc.coords,
                      kind: MapMarkerKind.hotel,
                      routePath: '/accommodations/${acc.id}',
                    ),
                  for (final m in monuments)
                    if (m.coords != null)
                      MapPointMarker(
                        title: m.name,
                        subtitle: '${m.hours} · ${m.priceSenior}',
                        point: m.coords!,
                        kind: MapMarkerKind.monument,
                        routePath: '/monuments/${m.id}',
                      ),
                ],
                routeSegments: route?.segments ?? const [],
                initialCenter: island.mapCenter,
                initialZoom: island.zoom,
                enableClustering: monuments.length > 8,
                onOpenExternalRoute: () => MapsLauncher.openIslandRoute(
                  context: context,
                  island: island,
                ),
              ),
          },
          bottomNavigationBar: ContextualBottomBar(
            items: [
              const ContextualViewItem(label: 'Resumen', icon: Icons.article_outlined, selectedIcon: Icons.article_rounded),
              ContextualViewItem(label: 'Guía (${monuments.length})', icon: Icons.account_balance_outlined, selectedIcon: Icons.account_balance_rounded),
              const ContextualViewItem(label: 'Mapa OSM', icon: Icons.map_outlined, selectedIcon: Icons.map_rounded),
            ],
            selectedIndex: _tabIndex,
            onChanged: (idx) => setState(() => _tabIndex = idx),
          ),
        );
      },
    );
  }
}
