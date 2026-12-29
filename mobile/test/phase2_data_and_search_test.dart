import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:grecia2027_mobile/core/search/global_search.dart';
import 'package:grecia2027_mobile/data/models/models.dart';
import 'package:grecia2027_mobile/data/repositories/trip_repository.dart';

void main() {
  late TripRepository repo;
  late GlobalSearchEngine searchEngine;

  setUpAll(() async {
    repo = await TripRepository.loadFromAssets(
      loader: (fileName) => File('assets/data/$fileName').readAsString(),
    );
    searchEngine = GlobalSearchEngine(repo);
  });

  test('Loads all 10 offline datasets with expected counts', () {
    expect(repo.days.length, 22);
    expect(repo.islands.length, 8);
    expect(repo.accommodations.length, 7);
    expect(repo.flights.length, 3);
    expect(repo.ferries.length, 7);
    expect(repo.carRentalData.rentals.length, 7);
    expect(repo.monumentGroups.length, 9);
    expect(repo.allMonuments.length, 49);
    expect(repo.budget.baseOptionA.totalTwoPax, '5.609 €');
    expect(repo.routes.osrmSegmentsTotal, 144);
    expect(repo.routes.fallbackSegmentsTotal, 0);
  });

  test('Cross-reference graph links days, islands, accommodations, cars and monuments', () {
    // Día 2 es excursión a Delos pero duerme en Mykonos y usa el coche de Mykonos
    expect(repo.getIslandForDay(2)?.id, 'delos');
    expect(repo.getAccommodationForDay(2)?.id, 'acc-1');
    expect(repo.getTransportsForDay(2).carRental?.islandId, 'mykonos');
    expect(repo.getTransportsForDay(2).ferries, isNotEmpty);

    // Exactamente 21 pernoctas mapeadas (Días 1..21) y Día 22 de regreso sin pernocta
    for (var d = 1; d <= 21; d++) {
      expect(repo.getAccommodationForDay(d), isNotNull, reason: 'Día $d sin alojamiento');
    }
    expect(repo.getAccommodationForDay(22), isNull);
    expect(repo.getTransportsForDay(22).flights, isNotEmpty);

    // Día 15 tiene vuelo conectado MLO -> ATH -> KGS y coche en Kos
    final d15 = repo.getTransportsForDay(15);
    expect(d15.flights.length, 1);
    expect(d15.flights.first.layover?.code, 'ATH');
    expect(d15.carRental?.islandId, 'kos');

    // Polilínea OSRM de Día 7 (Chora Antíparos -> Playa de Soros) se decodifica correctamente
    final d7Route = repo.getRouteForDay(7);
    expect(d7Route, isNotNull);
    final antiparosDrive = d7Route!.segments.firstWhere(
      (s) => s.from == 'Chora Antíparos' && s.to == 'Playa de Soros',
    );
    expect(antiparosDrive.mode, RouteMode.driving);
    expect(antiparosDrive.points.length, greaterThan(5));

    // Cruce inverso monumento -> días
    final delosMonuments = repo.getMonumentsForIsland('delos');
    expect(delosMonuments, isNotEmpty);
    expect(repo.getDaysForMonument(delosMonuments.first.id).map((d) => d.day), contains(2));
  });

  test('Global search is accent-insensitive and groups relevant results', () {
    // Buscar sin tildes debe encontrar "Antíparos" / "Día 15" / "Ekatontapiliani"
    final antiparosHits = searchEngine.search('antiparos');
    expect(antiparosHits, isNotEmpty);
    expect(
      antiparosHits.any((r) => r.category == SearchCategory.monument),
      isTrue,
    );

    final day15 = searchEngine.search('dia 15');
    expect(day15.first.routePath, '/days/15');

    final avisGrouped = searchEngine.searchGrouped('avis');
    expect(avisGrouped[SearchCategory.transport], isNotEmpty);

    final blueStar = searchEngine.search('blue star');
    expect(blueStar.any((r) => r.title.contains('Ferry')), isTrue);

    final naoussa = searchEngine.search('naoussa');
    expect(naoussa.any((r) => r.category == SearchCategory.accommodation), isTrue);

    expect(searchEngine.search('   '), isEmpty);
  });
}
