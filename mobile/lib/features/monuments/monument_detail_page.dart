import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme/egeo_tokens.dart';
import '../../core/utils/external_launcher.dart';
import '../../core/widgets/egeo_widgets.dart';
import '../drawer/egeo_drawer.dart';
import '../maps/aegean_osm_map.dart';
import '../maps/maps_launcher.dart';

/// Ficha detallada de monumento enlazada con su isla, día(s) de visita,
/// web oficial, mapa OSM, Google Maps y espacio reservado para Audioguía (Fase 7).
class MonumentDetailPage extends ConsumerWidget {
  const MonumentDetailPage({super.key, required this.monumentId});

  final String monumentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repoAsync = ref.watch(tripRepositoryProvider);

    return repoAsync.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (err, _) => Scaffold(body: Center(child: Text('Error: $err'))),
      data: (repo) {
        final m = repo.getMonument(monumentId);
        if (m == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Monumento')),
            body: const Center(child: Text('Monumento no encontrado.')),
          );
        }

        final visitDays = repo.getDaysForMonument(m.id);
        final egeo = context.egeo;
        final theme = Theme.of(context);
        final accLabel = switch (m.accessibility.toLowerCase()) {
          'easy' => 'Accesibilidad cómoda',
          'moderate' => 'Dificultad moderada',
          _ => 'Revisar escalones/pendiente',
        };

        return Scaffold(
          drawer: const EgeoDrawer(),
          appBar: AppBar(
            title: Text(m.name),
            actions: [
              IconButton(
                tooltip: 'Buscador global',
                icon: const Icon(Icons.search_rounded),
                onPressed: () => context.push('/search'),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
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
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        SeniorBadge(label: m.island, compact: true),
                        SeniorBadge(
                          label: m.seasonBadge.isNotEmpty ? m.seasonBadge : (m.isFree ? 'Gratis' : 'General'),
                          variant: (m.isFree || m.hasMayDiscount)
                              ? SeniorBadgeVariant.seniorDiscount
                              : SeniorBadgeVariant.juneStandard,
                          compact: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      m.name,
                      style: const TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      m.location,
                      style: const TextStyle(fontSize: 13.5, color: Color(0xFFE2E8F0)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              ActionButtonRow(
                children: [
                  if (m.coords != null)
                    PrimaryActionButton.kind(
                      kind: EgeoActionKind.navigateGoogleMaps,
                      label: 'Google Maps',
                      onPressed: () => MapsLauncher.navigateToPoint(
                        context: context,
                        point: m.coords!,
                      ),
                    ),
                  if (visitDays.isNotEmpty)
                    PrimaryActionButton.kind(
                      kind: EgeoActionKind.viewDay,
                      label: 'Día ${visitDays.first.day}',
                      onPressed: () => context.push('/days/${visitDays.first.day}'),
                    ),
                  PrimaryActionButton.kind(
                    kind: EgeoActionKind.viewGuide,
                    label: 'Ver isla',
                    onPressed: () => context.push('/islands/${m.islandId}'),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Espacio preparado para Audioguía (Fase 7)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: egeo.surface,
                  borderRadius: BorderRadius.circular(EgeoMetrics.radiusMd),
                  border: Border.all(color: egeo.turquoise.withValues(alpha: 0.45)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.headphones_rounded, color: egeo.turquoise, size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Audioguía offline de este sitio', style: theme.textTheme.titleSmall),
                          Text('Se activará en la Fase 7 (audio M4A en español).', style: theme.textTheme.bodySmall),
                        ],
                      ),
                    ),
                    const SeniorBadge(label: 'Fase 7', compact: true),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              ExpandableSummaryCard(
                title: 'Descripción y datos prácticos',
                summary: m.desc,
                leadingIcon: Icons.info_outline_rounded,
                initiallyExpanded: true,
                highlights: [
                  'Horario: ${m.hours}',
                  'Tarifa general: ${m.priceGeneral}',
                  'Tarifa senior UE 65+: ${m.priceSenior}',
                  accLabel,
                ],
                expandedText: 'Ubicación exacta: ${m.location}\nIsla: ${m.island}\nAviso de temporada: ${m.seasonBadge}',
              ),

              if (m.link.isNotEmpty) ...[
                const SizedBox(height: 14),
                ExternalLinkButton(
                  title: 'Web oficial / Entradas',
                  subtitle: m.link,
                  icon: Icons.confirmation_number_rounded,
                  accentColor: egeo.senior,
                  onTap: () => ExternalLauncher.openUrl(context, m.link),
                ),
              ],

              if (m.coords != null) ...[
                const SizedBox(height: 16),
                Text('Ubicación en mapa OSM', style: theme.textTheme.titleLarge),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(EgeoMetrics.radiusLg),
                  child: AegeanOsmMap(
                    title: m.name,
                    markers: [
                      MapPointMarker(
                        title: m.name,
                        subtitle: '${m.hours} · ${m.priceSenior}',
                        point: m.coords!,
                        kind: MapMarkerKind.monument,
                      ),
                    ],
                    initialCenter: m.coords,
                    initialZoom: 14.5,
                    minHeight: 240,
                    showLegend: false,
                    onOpenExternalRoute: () => MapsLauncher.navigateToPoint(
                      context: context,
                      point: m.coords!,
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
