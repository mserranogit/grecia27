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

/// Ficha detallada de una base de alojamiento con comparativa Opción A / B,
/// botones grandes a Booking.com, mapa OSM, Google Maps y días de estancia.
class AccommodationDetailPage extends ConsumerWidget {
  const AccommodationDetailPage({super.key, required this.accommodationId});

  final String accommodationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repoAsync = ref.watch(tripRepositoryProvider);

    return repoAsync.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (err, _) => Scaffold(body: Center(child: Text('Error: $err'))),
      data: (repo) {
        final acc = repo.getAccommodation(accommodationId);
        if (acc == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Alojamiento')),
            body: const Center(child: Text('Alojamiento no encontrado.')),
          );
        }

        final nights = repo.getDaysForAccommodation(acc.id);
        final egeo = context.egeo;
        final theme = Theme.of(context);

        return Scaffold(
          drawer: const EgeoDrawer(),
          appBar: AppBar(
            title: Text('${acc.island} · Alojamiento'),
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
                    SeniorBadge(label: acc.nights, compact: true),
                    const SizedBox(height: 10),
                    Text(
                      acc.name,
                      style: const TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      acc.location,
                      style: const TextStyle(fontSize: 14, color: Color(0xFFE2E8F0)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              PrimaryActionButton.kind(
                kind: EgeoActionKind.navigateGoogleMaps,
                label: 'Cómo llegar en Google Maps',
                expanded: true,
                onPressed: () => MapsLauncher.navigateToPoint(
                  context: context,
                  point: acc.coords,
                ),
              ),
              const SizedBox(height: 16),

              // Opción A
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: egeo.surface,
                  borderRadius: BorderRadius.circular(EgeoMetrics.radiusMd),
                  border: Border.all(color: egeo.accent, width: egeo.isHighContrast ? 2.0 : 1.4),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Flexible(
                          child: SeniorBadge(
                            label: 'Opción A · Apartamento',
                            variant: SeniorBadgeVariant.info,
                            compact: true,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${acc.priceNight}/n',
                          style: theme.textTheme.titleLarge?.copyWith(color: egeo.accent),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(acc.name, style: theme.textTheme.titleLarge),
                    const SizedBox(height: 4),
                    Text('${acc.rating} · Total: ${acc.priceTotal}', style: theme.textTheme.bodyMedium),
                    const SizedBox(height: 6),
                    Text(acc.highlights, style: theme.textTheme.bodySmall?.copyWith(color: egeo.textMain)),
                    const SizedBox(height: 12),
                    ExternalLinkButton(
                      title: 'Reservar en Booking.com',
                      subtitle: acc.name,
                      icon: Icons.apartment_rounded,
                      onTap: () => ExternalLauncher.openUrl(context, acc.url),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Opción B
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: egeo.surface,
                  borderRadius: BorderRadius.circular(EgeoMetrics.radiusMd),
                  border: Border.all(color: egeo.gold, width: egeo.isHighContrast ? 2.0 : 1.2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: SeniorBadge(
                            label: 'Opción B · Hotel ${acc.optionB.stars}',
                            variant: SeniorBadgeVariant.recommended,
                            compact: true,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${acc.optionB.priceNight}/n',
                          style: theme.textTheme.titleLarge?.copyWith(color: egeo.goldFg),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(acc.optionB.name, style: theme.textTheme.titleLarge),
                    const SizedBox(height: 4),
                    Text(
                      '${acc.optionB.rating} · Total: ${acc.optionB.totalWithTax} (${acc.optionB.diffVsA} vs A)',
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 6),
                    Text('Desayuno: ${acc.optionB.breakfast}', style: theme.textTheme.bodySmall?.copyWith(color: egeo.textMain)),
                    Text('Parking: ${acc.optionB.parking}', style: theme.textTheme.bodySmall?.copyWith(color: egeo.textMain)),
                    const SizedBox(height: 12),
                    ExternalLinkButton(
                      title: 'Ver hotel en Booking.com',
                      subtitle: acc.optionB.name,
                      icon: Icons.hotel_rounded,
                      accentColor: egeo.gold,
                      onTap: () => ExternalLauncher.openUrl(context, acc.optionB.url),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: egeo.goldBg,
                  borderRadius: BorderRadius.circular(EgeoMetrics.radiusMd),
                ),
                child: Text(
                  'Veredicto: ${acc.verdict}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: egeo.goldFg,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Mapa OSM de ubicación exacta
              Text('Ubicación en mapa OSM', style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(EgeoMetrics.radiusLg),
                child: AegeanOsmMap(
                  title: acc.name,
                  markers: [
                    MapPointMarker(
                      title: acc.name,
                      subtitle: acc.location,
                      point: acc.coords,
                      kind: MapMarkerKind.hotel,
                    ),
                  ],
                  initialCenter: acc.coords,
                  initialZoom: 13.5,
                  minHeight: 240,
                  showLegend: false,
                  onOpenExternalRoute: () => MapsLauncher.navigateToPoint(
                    context: context,
                    point: acc.coords,
                  ),
                ),
              ),

              if (nights.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text('Días en este alojamiento', style: theme.textTheme.titleLarge),
                const SizedBox(height: 8),
                ActionButtonRow(
                  children: [
                    for (final d in nights)
                      PrimaryActionButton.kind(
                        kind: EgeoActionKind.viewDay,
                        label: 'Día ${d.day}',
                        onPressed: () => context.push('/days/${d.day}'),
                      ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
