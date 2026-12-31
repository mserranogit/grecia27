import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grecia2027_mobile/app/providers.dart';
import 'package:grecia2027_mobile/app/theme/egeo_theme.dart';
import 'package:grecia2027_mobile/data/repositories/trip_repository.dart';
import 'package:grecia2027_mobile/features/maps/aegean_osm_map.dart';
import 'package:grecia2027_mobile/features/maps/maps_hub_page.dart';
import 'package:grecia2027_mobile/features/maps/osm_tile_cache.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late TripRepository repo;

  setUpAll(() async {
    repo = await TripRepository.loadFromAssets(
      loader: (name) => File('assets/data/$name').readAsString(),
    );
  });

  test('Offline island regions enumerate reasonable tile counts', () {
    expect(kGreciaOfflineRegions.length, 8);
    for (final region in kGreciaOfflineRegions) {
      final count = region.estimatedTileCount;
      expect(count, greaterThan(10), reason: '${region.name} too few tiles');
      expect(count, lessThan(2000), reason: '${region.name} too many tiles');
      expect(region.estimatedSizeMb, greaterThan(0.1));
    }
  });

  testWidgets('AegeanOsmMap renders Day 2 OSRM route and legend', (tester) async {
    final day2 = repo.getDay(2)!;
    final route2 = repo.getRouteForDay(2)!;

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: EgeoTheme.light(),
          home: Scaffold(
            body: AegeanOsmMap(
              title: 'Día 2',
              useNetworkTiles: false,
              markers: [
                MapPointMarker(
                  title: day2.waypoints.first.name,
                  subtitle: day2.waypoints.first.desc,
                  point: day2.waypoints.first.coords,
                  kind: MapMarkerKind.port,
                  orderNumber: 1,
                ),
              ],
              routeSegments: route2.segments,
              initialCenter: day2.mapCenter,
              initialZoom: day2.zoom,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Coche'), findsOneWidget);
    expect(find.text('A pie'), findsOneWidget);
    expect(find.byTooltip('Centrar ruta'), findsOneWidget);
    expect(find.byTooltip('Pantalla completa'), findsOneWidget);
  });

  testWidgets('MapsHubPage switches between Por Día, Por Isla and Desplaz.', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tripRepositoryProvider.overrideWith((ref) async => repo),
        ],
        child: MaterialApp(
          theme: EgeoTheme.light(),
          home: const MapsHubPage(initialDay: 1),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mapas y Rutas OSM'), findsOneWidget);
    expect(find.textContaining('Coche:'), findsOneWidget);

    await tester.tap(find.text('Por Isla'));
    await tester.pumpAndSettle();
    expect(find.text('Paros y Antíparos'), findsOneWidget);

    await tester.tap(find.text('Desplaz.'));
    await tester.pumpAndSettle();
    expect(find.text('Ferris (8)'), findsOneWidget);
    expect(find.text('Vuelos (2)'), findsOneWidget);
    expect(find.text('Alojamientos (5)'), findsOneWidget);
  });
}
