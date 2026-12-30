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

  test('Loads all 10 offline datasets v3.0 with expected counts', () {
    expect(repo.days.length, 18);
    expect(repo.islands.length, 8);
    expect(repo.accommodations.length, 5);
    expect(repo.flights.length, 2);
    expect(repo.ferries.length, 8);
    expect(repo.carRentalData.rentals.length, 5);
    expect(repo.monumentGroups.length, 9);
    expect(repo.allMonuments.length, 50);
    expect(repo.budget.baseOptionA.totalTwoPax, '4.576 €');
    expect(repo.budget.baseOptionB.totalTwoPax, '4.967 €');
    expect(repo.routes.fallbackSegmentsTotal, 0);
  });

  test('Cross-reference graph links days, islands, accommodations, cars and monuments', () {
    // Día 2 es excursión a Delos pero duerme en Mykonos y usa el coche de Mykonos
    expect(repo.getIslandForDay(2)?.id, 'delos');
    expect(repo.getAccommodationForDay(2)?.id, 'acc-1');
    expect(repo.getTransportsForDay(2).carRental?.islandId, 'mykonos');
    expect(repo.getTransportsForDay(2).ferries, isNotEmpty);

    // Día 13 es excursión a Koufonisia durmiendo en Naxos
    expect(repo.getIslandForDay(13)?.id, 'koufonisia');
    expect(repo.getAccommodationForDay(13)?.id, 'acc-4');
    expect(repo.getTransportsForDay(13).carRental?.islandId, 'naxos');

    // Día 17 es excursión a Kimolos durmiendo en Milos
    expect(repo.getIslandForDay(17)?.id, 'kimolos');
    expect(repo.getAccommodationForDay(17)?.id, 'acc-5');
    expect(repo.getTransportsForDay(17).carRental?.islandId, 'milos');

    // Exactamente 17 pernoctas mapeadas (Días 1..17) y Día 18 de regreso sin pernocta
    for (var d = 1; d <= 17; d++) {
      expect(repo.getAccommodationForDay(d), isNotNull, reason: 'Día $d sin alojamiento');
    }
    expect(repo.getAccommodationForDay(18), isNull);
    expect(repo.getTransportsForDay(18).flights, isNotEmpty);
    expect(repo.getTransportsForDay(18).flights.first.layover?.code, 'ATH');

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

  test('Global search is accent-insensitive and finds new v3.0 islands', () {
    expect(searchEngine.search('antiparos').any((r) => r.category == SearchCategory.monument), isTrue);
    expect(searchEngine.search('koufonisia'), isNotEmpty);
    expect(searchEngine.search('kimolos'), isNotEmpty);
    expect(searchEngine.search('dia 13').first.routePath, '/days/13');
    expect(searchEngine.searchGrouped('avis')[SearchCategory.transport], isNotEmpty);
    expect(searchEngine.search('blue star').any((r) => r.title.contains('Ferry')), isTrue);
    expect(searchEngine.search('naoussa').any((r) => r.category == SearchCategory.accommodation), isTrue);
    expect(searchEngine.search('   '), isEmpty);
  });
}
