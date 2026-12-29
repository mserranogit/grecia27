import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/widgets/section_placeholder_page.dart';
import '../features/accommodations/accommodation_detail_page.dart';
import '../features/accommodations/accommodations_page.dart';
import '../features/budget/budget_page.dart';
import '../features/daily/daily_list_page.dart';
import '../features/daily/day_detail_page.dart';
import '../features/design_catalog/design_catalog_page.dart';
import '../features/home/home_page.dart';
import '../features/islands/island_detail_page.dart';
import '../features/islands/islands_list_page.dart';
import '../features/maps/maps_hub_page.dart';
import '../features/maps/offline_maps_page.dart';
import '../features/monuments/monument_detail_page.dart';
import '../features/monuments/monuments_page.dart';
import '../features/recommendations/recommendations_page.dart';
import '../features/search/global_search_page.dart';
import '../features/transport/transport_detail_pages.dart';
import '../features/transport/transport_page.dart';
import 'providers.dart';

/// Configuración central de rutas `go_router` conectando todas las secciones reales
/// de la app móvil Grecia 2027 (Fases 1–5 + esqueleto Audioguías Fase 7).
final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const HomePage(),
      ),
      GoRoute(
        path: '/search',
        builder: (context, state) => const GlobalSearchPage(),
      ),
      GoRoute(
        path: '/days',
        builder: (context, state) => const DailyListPage(),
      ),
      GoRoute(
        path: '/days/:day',
        builder: (context, state) {
          final dayNum = int.tryParse(state.pathParameters['day'] ?? '1') ?? 1;
          return DayDetailPage(dayNumber: dayNum);
        },
      ),
      GoRoute(
        path: '/islands',
        builder: (context, state) => const IslandsListPage(),
      ),
      GoRoute(
        path: '/islands/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? 'mykonos';
          return IslandDetailPage(islandId: id);
        },
      ),
      GoRoute(
        path: '/accommodations',
        builder: (context, state) => const AccommodationsPage(),
      ),
      GoRoute(
        path: '/accommodations/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? 'acc-1';
          return AccommodationDetailPage(accommodationId: id);
        },
      ),
      GoRoute(
        path: '/transport',
        builder: (context, state) {
          final tab = state.uri.queryParameters['tab'] ?? 'ferries';
          return TransportPage(initialTab: tab);
        },
      ),
      GoRoute(
        path: '/transport/flights/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return FlightDetailPage(flightId: id);
        },
      ),
      GoRoute(
        path: '/transport/ferries/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return FerryDetailPage(ferryId: id);
        },
      ),
      GoRoute(
        path: '/transport/cars/:islandId',
        builder: (context, state) {
          final islandId = state.pathParameters['islandId'] ?? '';
          return CarRentalDetailPage(islandId: islandId);
        },
      ),
      GoRoute(
        path: '/maps',
        builder: (context, state) {
          final dayParam = int.tryParse(state.uri.queryParameters['day'] ?? '');
          final islandParam = state.uri.queryParameters['island'];
          final tabParam = int.tryParse(state.uri.queryParameters['tab'] ?? '') ?? 0;
          return MapsHubPage(
            initialDay: dayParam,
            initialIslandId: islandParam,
            initialTab: tabParam,
          );
        },
      ),
      GoRoute(
        path: '/maps/offline',
        builder: (context, state) => const OfflineMapsPage(),
      ),
      GoRoute(
        path: '/monuments',
        builder: (context, state) => const MonumentsPage(),
      ),
      GoRoute(
        path: '/monuments/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return MonumentDetailPage(monumentId: id);
        },
      ),
      GoRoute(
        path: '/budget',
        builder: (context, state) => const BudgetPage(),
      ),
      GoRoute(
        path: '/recommendations',
        builder: (context, state) {
          final tab = state.uri.queryParameters['tab'] == 'alts'
              ? 1
              : state.uri.queryParameters['tab'] == 'resources'
                  ? 2
                  : 0;
          return RecommendationsPage(initialTab: tab);
        },
      ),
      GoRoute(
        path: '/recommendations/resources',
        builder: (context, state) => const RecommendationsPage(initialTab: 2),
      ),
      GoRoute(
        path: '/audioguides',
        builder: (context, state) => const SectionPlaceholderPage(
          title: 'Audioguías Offline',
          subtitle: 'Módulo posterior con audioguías MP3/M4A en español y mini-player flotante.',
          phaseBadge: 'Fase 7',
          icon: Icons.headphones_rounded,
          summaryLines: [
            'Arquitectura de assets preparada en mobile/assets/audio/.',
            'Funcionará 100 % offline con controles en pantalla de bloqueo.',
          ],
        ),
      ),
      GoRoute(
        path: '/design-catalog',
        builder: (context, state) {
          final themeMode = ref.watch(themeModeProvider);
          return DesignCatalogPage(
            themeMode: themeMode,
            onThemeModeChanged: (m) => ref.read(themeModeProvider.notifier).setMode(m),
          );
        },
      ),
    ],
  );
});
