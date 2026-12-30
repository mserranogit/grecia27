import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../models/models.dart';

/// Función de carga de JSON por nombre de archivo (inyectable en tests).
typedef JsonAssetLoader = Future<String> Function(String fileName);

/// Repositorio central 100 % offline con grafo de interconexión completo
/// entre días, islas, alojamientos, vuelos, ferris, coches, monumentos y rutas OSRM.
class TripRepository {
  TripRepository._({
    required this.config,
    required this.days,
    required this.islands,
    required this.accommodations,
    required this.flights,
    required this.ferries,
    required this.carRentalData,
    required this.monumentGroups,
    required this.budget,
    required this.routes,
  }) {
    _buildIndexes();
  }

  /// Carga los 10 JSON empaquetados desde `assets/data/` en paralelo.
  static Future<TripRepository> loadFromAssets({
    JsonAssetLoader? loader,
  }) async {
    final load = loader ??
        (String name) => rootBundle.loadString('assets/data/$name');

    final rawList = await Future.wait([
      load('viaje_config.json'),
      load('itinerario.json'),
      load('islas.json'),
      load('alojamientos.json'),
      load('vuelos.json'),
      load('ferris.json'),
      load('coches_alquiler.json'),
      load('monumentos.json'),
      load('presupuesto.json'),
      load('rutas_osrm.json'),
    ]);

    final config = TripConfig.fromJson(jsonDecode(rawList[0]) as Map<String, dynamic>);
    final days = (jsonDecode(rawList[1]) as List<dynamic>)
        .map((e) => ItineraryDay.fromJson(e as Map<String, dynamic>))
        .toList(growable: false)
      ..sort((a, b) => a.day.compareTo(b.day));
    final islands = (jsonDecode(rawList[2]) as List<dynamic>)
        .map((e) => Island.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    final accommodations = (jsonDecode(rawList[3]) as List<dynamic>)
        .map((e) => Accommodation.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    final flights = (jsonDecode(rawList[4]) as List<dynamic>)
        .map((e) => Flight.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    final ferries = (jsonDecode(rawList[5]) as List<dynamic>)
        .map((e) => Ferry.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    final carRentalData = CarRentalData.fromJson(
      jsonDecode(rawList[6]) as Map<String, dynamic>,
    );
    final monumentGroups = (jsonDecode(rawList[7]) as List<dynamic>)
        .map((e) => MonumentGroup.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    final budget = BudgetData.fromJson(jsonDecode(rawList[8]) as Map<String, dynamic>);
    final routes = OsrmRoutesBundle.fromJson(
      jsonDecode(rawList[9]) as Map<String, dynamic>,
    );

    return TripRepository._(
      config: config,
      days: List.unmodifiable(days),
      islands: List.unmodifiable(islands),
      accommodations: List.unmodifiable(accommodations),
      flights: List.unmodifiable(flights),
      ferries: List.unmodifiable(ferries),
      carRentalData: carRentalData,
      monumentGroups: List.unmodifiable(monumentGroups),
      budget: budget,
      routes: routes,
    );
  }

  final TripConfig config;
  final List<ItineraryDay> days;
  final List<Island> islands;
  final List<Accommodation> accommodations;
  final List<Flight> flights;
  final List<Ferry> ferries;
  final CarRentalData carRentalData;
  final List<MonumentGroup> monumentGroups;
  final BudgetData budget;
  final OsrmRoutesBundle routes;

  late final List<Monument> allMonuments;
  late final Map<int, ItineraryDay> _dayByNum;
  late final Map<String, Island> _islandById;
  late final Map<String, List<ItineraryDay>> _daysByIsland;
  late final Map<String, Accommodation> _accById;
  late final Map<String, Accommodation> _accByIslandId;
  late final Map<int, Accommodation> _accByDay;
  late final Map<String, List<int>> _daysByAccId;
  late final Map<String, CarRental> _carByIslandId;
  late final Map<String, List<Monument>> _monumentsByIslandId;
  late final Map<String, Monument> _monumentById;
  late final Map<int, List<Flight>> _flightsByDay;
  late final Map<int, List<Ferry>> _ferriesByDay;

  /// Mapa de las 17 pernoctas oficiales v3.0 (Días 1–17) a su isla base de alojamiento.
  static const Map<String, List<int>> _accommodationNightsByIsland = {
    'mykonos': [1, 2, 3],
    'syros': [4, 5],
    'paros': [6, 7, 8, 9],
    'naxos': [10, 11, 12, 13],
    'milos': [14, 15, 16, 17],
  };

  void _buildIndexes() {
    _dayByNum = {for (final d in days) d.day: d};
    _islandById = {for (final i in islands) i.id: i};

    _daysByIsland = {};
    for (final d in days) {
      _daysByIsland.putIfAbsent(d.islandId, () => []).add(d);
    }

    _accById = {for (final a in accommodations) a.id: a};
    _accByIslandId = {for (final a in accommodations) a.islandId: a};

    _accByDay = {};
    _daysByAccId = {};
    for (final entry in _accommodationNightsByIsland.entries) {
      final acc = _accByIslandId[entry.key];
      if (acc == null) continue;
      _daysByAccId[acc.id] = List.unmodifiable(entry.value);
      for (final dayNum in entry.value) {
        _accByDay[dayNum] = acc;
      }
    }

    _carByIslandId = {for (final c in carRentalData.rentals) c.islandId: c};

    final flatMonuments = <Monument>[];
    _monumentsByIslandId = {};
    _monumentById = {};
    for (final group in monumentGroups) {
      for (final site in group.sites) {
        flatMonuments.add(site);
        _monumentById[site.id] = site;
        _monumentsByIslandId.putIfAbsent(site.islandId, () => []).add(site);
      }
    }
    allMonuments = List.unmodifiable(flatMonuments);

    _flightsByDay = {};
    for (final f in flights) {
      if (f.dayNumber != null) {
        _flightsByDay.putIfAbsent(f.dayNumber!, () => []).add(f);
      }
    }

    _ferriesByDay = {};
    for (final f in ferries) {
      if (f.dayNumber != null) {
        _ferriesByDay.putIfAbsent(f.dayNumber!, () => []).add(f);
      }
    }
  }

  // ---- Consultas de días ----
  ItineraryDay? getDay(int day) => _dayByNum[day];

  // ---- Consultas de islas ----
  Island? getIsland(String islandId) => _islandById[islandId];

  Island? getIslandForDay(int day) {
    final d = _dayByNum[day];
    return d != null ? _islandById[d.islandId] : null;
  }

  List<ItineraryDay> getDaysForIsland(String islandId) {
    final list = _daysByIsland[islandId];
    return list != null ? List.unmodifiable(list) : const [];
  }

  // ---- Consultas de alojamientos ----
  Accommodation? getAccommodation(String accId) => _accById[accId];

  Accommodation? getAccommodationForIsland(String islandId) {
    // Las excursiones de día duermen en su isla base.
    final resolved = switch (islandId) {
      'delos' => 'mykonos',
      'koufonisia' => 'naxos',
      'kimolos' => 'milos',
      _ => islandId,
    };
    return _accByIslandId[resolved];
  }

  Accommodation? getAccommodationForDay(int day) => _accByDay[day];

  List<ItineraryDay> getDaysForAccommodation(String accId) {
    final dayNums = _daysByAccId[accId] ?? const [];
    return dayNums
        .map((n) => _dayByNum[n])
        .whereType<ItineraryDay>()
        .toList(growable: false);
  }

  // ---- Consultas de monumentos ----
  Monument? getMonument(String monumentId) => _monumentById[monumentId];

  List<Monument> getMonumentsForIsland(String islandId) {
    final list = _monumentsByIslandId[islandId];
    return list != null ? List.unmodifiable(list) : const [];
  }

  /// Devuelve los monumentos relevantes para un día concreto.
  /// Prioriza coincidencias directas en texto/waypoints del día; si el día
  /// es de isla con varios días, devuelve primero los mencionados y luego el resto.
  List<Monument> getMonumentsForDay(int day) {
    final d = _dayByNum[day];
    if (d == null) return const [];
    final pool = getMonumentsForIsland(d.islandId);
    if (pool.isEmpty) return const [];

    final haystack = _normalizeForMatch(
      '${d.title} ${d.summary} ${d.itinerary.morning} ${d.itinerary.afternoon} '
      '${d.itinerary.evening} ${d.waypoints.map((w) => w.name).join(' ')}',
    );

    final matched = <Monument>[];
    for (final m in pool) {
      final tokens = _normalizeForMatch(m.name)
          .split(' ')
          .where((t) => t.length >= 5)
          .toList();
      final hit = tokens.any((t) => haystack.contains(t));
      if (hit) matched.add(m);
    }

    return matched.isNotEmpty ? List.unmodifiable(matched) : pool;
  }

  /// Días en los que se visita un monumento (cruce inverso monumento → días).
  List<ItineraryDay> getDaysForMonument(String monumentId) {
    final m = _monumentById[monumentId];
    if (m == null) return const [];
    final islandDays = getDaysForIsland(m.islandId);
    if (islandDays.length <= 1) return islandDays;

    final tokens = _normalizeForMatch(m.name)
        .split(' ')
        .where((t) => t.length >= 5)
        .toList();

    final direct = islandDays.where((d) {
      final hay = _normalizeForMatch(
        '${d.title} ${d.summary} ${d.itinerary.morning} ${d.itinerary.afternoon} '
        '${d.itinerary.evening} ${d.waypoints.map((w) => w.name).join(' ')}',
      );
      return tokens.any((t) => hay.contains(t));
    }).toList();

    return direct.isNotEmpty ? List.unmodifiable(direct) : islandDays;
  }

  // ---- Consultas de transporte ----
  CarRental? getCarRentalForIsland(String islandId) {
    final resolved = switch (islandId) {
      'delos' => 'mykonos',
      'koufonisia' => 'naxos',
      'kimolos' => 'milos',
      _ => islandId,
    };
    return _carByIslandId[resolved];
  }

  DayTransports getTransportsForDay(int day) {
    final d = _dayByNum[day];
    final car = d != null ? getCarRentalForIsland(d.islandId) : null;
    return DayTransports(
      flights: List.unmodifiable(_flightsByDay[day] ?? const []),
      ferries: List.unmodifiable(_ferriesByDay[day] ?? const []),
      carRental: car,
    );
  }

  // ---- Consultas de rutas OSRM ----
  RouteCollection? getRouteForDay(int day) => routes.days[day];

  RouteCollection? getRoutesForIsland(String islandId) => routes.islands[islandId];

  FerryRouteTrack? getFerryTrack(String ferryId) => routes.ferries[ferryId];

  static String _normalizeForMatch(String input) {
    return input
        .toLowerCase()
        .replaceAll(RegExp(r'[áàäâ]'), 'a')
        .replaceAll(RegExp(r'[éèëê]'), 'e')
        .replaceAll(RegExp(r'[íìïî]'), 'i')
        .replaceAll(RegExp(r'[óòöô]'), 'o')
        .replaceAll(RegExp(r'[úùüû]'), 'u')
        .replaceAll('ñ', 'n');
  }
}
