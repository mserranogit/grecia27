import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme/egeo_tokens.dart';
import '../../core/utils/external_launcher.dart';
import '../../core/utils/today_trip_helper.dart';
import '../../core/widgets/egeo_widgets.dart';
import '../../data/repositories/trip_repository.dart';
import '../drawer/egeo_drawer.dart';

/// Pantalla de inicio (Home Premium):
/// - Cabecera con acceso al Drawer, Buscador Global y botón rápido de Modo Sol.
/// - Tarjeta inteligente «Hoy en el viaje» (cuenta atrás / día actual / resumen).
/// - Cuadrícula de botones grandes a todas las secciones principales.
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final egeo = context.egeo;
    final themeMode = ref.watch(themeModeProvider);
    final repoAsync = ref.watch(tripRepositoryProvider);
    final isSunMode = themeMode == EgeoThemeMode.highContrastSun;

    return Scaffold(
      drawer: const EgeoDrawer(),
      appBar: AppBar(
        titleSpacing: 4,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Grecia 2027',
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 21,
                fontWeight: FontWeight.w800,
                height: 1.1,
              ),
            ),
            Text(
              '24 Mayo – 10 Junio · 18 días',
              style: TextStyle(
                fontFamily: 'PlusJakartaSans',
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Color(0xFFD6E4F0),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Buscador global',
            icon: const Icon(Icons.search_rounded, size: 27),
            onPressed: () => context.push('/search'),
          ),
          IconButton(
            tooltip: isSunMode ? 'Volver a Egeo Claro' : 'Activar Modo Sol (alto contraste)',
            icon: Icon(
              isSunMode ? Icons.contrast_rounded : Icons.wb_sunny_outlined,
              size: 25,
            ),
            onPressed: () => ref.read(themeModeProvider.notifier).toggleSunContrast(),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: repoAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'No se pudieron cargar los datos offline del viaje.\n$err',
              textAlign: TextAlign.center,
              style: TextStyle(color: egeo.coral),
            ),
          ),
        ),
        data: (repo) => _HomeContent(repo: repo),
      ),
    );
  }
}

class _HomeContent extends ConsumerWidget {
  const _HomeContent({required this.repo});

  final TripRepository repo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final egeo = context.egeo;
    final theme = Theme.of(context);
    final now = ref.watch(clockProvider)();
    final todayStatus = computeTodayTripStatus(
      now: now,
      startDate: repo.config.startDate,
      endDate: repo.config.endDate,
      totalDays: repo.config.totalDays,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        // Tarjeta inteligente «Hoy en el viaje»
        _TodayTripCard(repo: repo, status: todayStatus),
        const SizedBox(height: 18),

        // Barra grande de búsqueda rápida (1 toque)
        Material(
          color: egeo.surface,
          borderRadius: BorderRadius.circular(EgeoMetrics.radiusMd),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => context.push('/search'),
            child: Container(
              constraints: const BoxConstraints(minHeight: 54),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(EgeoMetrics.radiusMd),
                border: Border.all(
                  color: egeo.surfaceBorder,
                  width: egeo.borderWidth,
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.search_rounded, color: egeo.accent, size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Buscar día, isla, monumento, hotel o ferry…',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: egeo.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(
              child: Text(
                'Acceso rápido al viaje',
                style: theme.textTheme.titleLarge,
              ),
            ),
            const SeniorBadge(
              label: '100% offline',
              variant: SeniorBadgeVariant.seniorDiscount,
              icon: Icons.offline_pin_rounded,
              compact: true,
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Cuadrícula de botones grandes (2 columnas)
        _HomeTileRow(
          left: HomeActionTile(
            icon: Icons.calendar_today_rounded,
            title: 'Días',
            subtitle: 'Programa diario completo',
            badge: '${repo.days.length} d',
            onTap: () => context.push('/days'),
          ),
          right: HomeActionTile(
            icon: Icons.landscape_rounded,
            title: 'Islas',
            subtitle: '5 bases + 4 excursiones',
            badge: '9 islas',
            onTap: () => context.push('/islands'),
          ),
        ),
        const SizedBox(height: 12),
        _HomeTileRow(
          left: HomeActionTile(
            icon: Icons.hotel_rounded,
            title: 'Alojamientos',
            subtitle: 'Comparativa Opción A / B',
            badge: '${repo.accommodations.length} bases',
            accentColor: const Color(0xFF6D28D9),
            onTap: () => context.push('/accommodations'),
          ),
          right: HomeActionTile(
            icon: Icons.directions_boat_rounded,
            title: 'Desplazamientos',
            subtitle: 'Vuelos, ferris y coches',
            badge: 'SCDW',
            accentColor: egeo.turquoise,
            onTap: () => context.push('/transport'),
          ),
        ),
        const SizedBox(height: 12),
        _HomeTileRow(
          left: HomeActionTile(
            icon: Icons.map_rounded,
            title: 'Mapas y Rutas',
            subtitle: 'OSM offline + Google Maps',
            badge: 'OSRM',
            accentColor: egeo.mapsAction,
            onTap: () => context.push('/maps'),
          ),
          right: HomeActionTile(
            icon: Icons.account_balance_rounded,
            title: 'Monumentos y Guías',
            subtitle: 'Tarifas UE 65+ y horarios',
            badge: '${repo.allMonuments.length} sitios',
            onTap: () => context.push('/monuments'),
          ),
        ),
        const SizedBox(height: 12),
        _HomeTileRow(
          left: HomeActionTile(
            icon: Icons.star_rounded,
            title: 'Recomendaciones',
            subtitle: 'Auditoría y planes A–C',
            badge: 'Guía',
            accentColor: egeo.gold,
            isHighlighted: true,
            onTap: () => context.push('/recommendations'),
          ),
          right: HomeActionTile(
            icon: Icons.savings_rounded,
            title: 'Presupuesto',
            subtitle: 'Consolidado v3.0 A vs B',
            badge: repo.budget.baseOptionA.totalTwoPax,
            accentColor: egeo.senior,
            onTap: () => context.push('/budget'),
          ),
        ),
        const SizedBox(height: 12),

        // Banner amplio Audioguías (Fase 7)
        Material(
          color: egeo.surface,
          borderRadius: BorderRadius.circular(EgeoMetrics.radiusLg),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => context.push('/audioguides'),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(EgeoMetrics.radiusLg),
                border: Border.all(
                  color: egeo.surfaceBorder,
                  width: egeo.borderWidth,
                ),
                boxShadow: egeo.cardShadow,
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: egeo.turquoise.withValues(alpha: egeo.isDark ? 0.24 : 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.headphones_rounded,
                      color: egeo.turquoise,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Audioguías en Español', style: theme.textTheme.titleLarge),
                        const SizedBox(height: 2),
                        Text(
                          '61 pistas · 9 islas · guiones offline y descarga M4A',
                          style: theme.textTheme.bodySmall?.copyWith(color: egeo.textMuted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const SeniorBadge(
                    label: '61 audios',
                    variant: SeniorBadgeVariant.seniorDiscount,
                    compact: true,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _HomeTileRow extends StatelessWidget {
  const _HomeTileRow({required this.left, required this.right});

  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: left),
          const SizedBox(width: 12),
          Expanded(child: right),
        ],
      ),
    );
  }
}

class _TodayTripCard extends StatelessWidget {
  const _TodayTripCard({
    required this.repo,
    required this.status,
  });

  final TripRepository repo;
  final TodayTripStatus status;

  @override
  Widget build(BuildContext context) {
    final egeo = context.egeo;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [egeo.brandGradientStart, egeo.brandGradientEnd],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(EgeoMetrics.radiusLg),
        boxShadow: egeo.cardShadow,
      ),
      child: switch (status.phase) {
        TripTimelinePhase.beforeTrip => _buildBeforeTrip(context),
        TripTimelinePhase.duringTrip => _buildDuringTrip(context),
        TripTimelinePhase.afterTrip => _buildAfterTrip(context),
      },
    );
  }

  Widget _buildBeforeTrip(BuildContext context) {
    final daysLeft = status.daysUntilStart ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.flight_takeoff_rounded, color: Color(0xFFFCD34D), size: 20),
            SizedBox(width: 8),
            Text(
              'CUENTA ATRÁS DEL VIAJE',
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
                color: Color(0xFFFCD34D),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          daysLeft == 1
              ? 'Falta 1 día para despegar'
              : 'Faltan $daysLeft días para Mykonos',
          style: const TextStyle(
            fontFamily: 'Outfit',
            fontSize: 25,
            fontWeight: FontWeight.w800,
            color: Colors.white,
            height: 1.15,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Gran Ruta de las Cícladas · 24 mayo – 10 junio 2027. Revisa el Día 1 o consulta la auditoría y consejos.',
          style: TextStyle(
            fontSize: 14,
            color: Color(0xFFE2E8F0),
            height: 1.4,
          ),
        ),
        const SizedBox(height: 16),
        ActionButtonRow(
          children: [
            PrimaryActionButton(
              label: 'Ver Día 1',
              icon: Icons.calendar_today_rounded,
              style: PrimaryActionStyle.accent,
              onPressed: () => context.push('/days/1'),
            ),
            PrimaryActionButton(
              label: 'Auditoría y Consejos',
              icon: Icons.checklist_rounded,
              style: PrimaryActionStyle.gold,
              onPressed: () => context.push('/recommendations'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDuringTrip(BuildContext context) {
    final dayNum = status.currentDayNumber ?? 1;
    final day = repo.getDay(dayNum);
    final acc = repo.getAccommodationForDay(dayNum);
    if (day == null) return _buildAfterTrip(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.today_rounded, color: Color(0xFF86EFAC), size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'HOY EN EL VIAJE · DÍA ${day.day}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                  color: Color(0xFF86EFAC),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          '${day.island} · ${day.title}',
          style: const TextStyle(
            fontFamily: 'Outfit',
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: Colors.white,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 6),
        if (acc != null)
          Text(
            'Noche en ${acc.name} (o ${acc.optionB.name})',
            style: const TextStyle(
              fontSize: 13.5,
              color: Color(0xFFE2E8F0),
            ),
          ),
        const SizedBox(height: 16),
        ActionButtonRow(
          children: [
            PrimaryActionButton(
              label: 'Ver día',
              icon: Icons.calendar_today_rounded,
              style: PrimaryActionStyle.accent,
              onPressed: () => context.push('/days/${day.day}'),
            ),
            PrimaryActionButton(
              label: 'Ver mapa',
              icon: Icons.map_rounded,
              style: PrimaryActionStyle.outlined,
              onPressed: () => context.push('/maps?day=${day.day}'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        PrimaryActionButton.kind(
          kind: EgeoActionKind.navigateGoogleMaps,
          label: 'Navegar hoy en Google Maps',
          expanded: true,
          onPressed: () => ExternalLauncher.openGoogleMapsUrl(
            context,
            day.gmapsUrl,
            fallbackLat: day.mapCenter.lat,
            fallbackLng: day.mapCenter.lng,
          ),
        ),
      ],
    );
  }

  Widget _buildAfterTrip(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.auto_awesome_rounded, color: Color(0xFFFCD34D), size: 20),
            SizedBox(width: 8),
            Text(
              'RECUERDO DEL VIAJE',
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
                color: Color(0xFFFCD34D),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          'Gran Ruta del Egeo 2027',
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 23,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          '18 días, 9 islas cicládicas, 50 sitios y ~580 km de ruta a tu ritmo.',
          style: TextStyle(
            fontSize: 14,
            color: Color(0xFFE2E8F0),
            height: 1.4,
          ),
        ),
        const SizedBox(height: 14),
        PrimaryActionButton(
          label: 'Explorar los 18 días',
          icon: Icons.calendar_today_rounded,
          style: PrimaryActionStyle.accent,
          expanded: true,
          onPressed: () => context.push('/days'),
        ),
      ],
    );
  }
}
