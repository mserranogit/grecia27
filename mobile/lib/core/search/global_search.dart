import '../../data/repositories/trip_repository.dart';

/// Categorías de resultados del buscador global rápido.
enum SearchCategory {
  day('Días'),
  island('Islas'),
  accommodation('Alojamientos'),
  monument('Monumentos'),
  transport('Transporte'),
  resource('Recomendaciones y Webs');

  const SearchCategory(this.label);

  final String label;
}

/// Resultado individual enlazable en 1 toque a su destino.
class SearchResult {
  const SearchResult({
    required this.category,
    required this.id,
    required this.title,
    required this.subtitle,
    this.badge,
    required this.routePath,
    required this.score,
  });

  final SearchCategory category;
  final String id;
  final String title;
  final String subtitle;
  final String? badge;

  /// Ruta de navegación cruzada (compatible con `go_router` en Fase 3).
  final String routePath;
  final int score;
}

/// Normaliza texto eliminando tildes, diacríticos y mayúsculas.
String normalizeSearchText(String input) {
  return input
      .toLowerCase()
      .replaceAll(RegExp(r'[áàäâã]'), 'a')
      .replaceAll(RegExp(r'[éèëê]'), 'e')
      .replaceAll(RegExp(r'[íìïî]'), 'i')
      .replaceAll(RegExp(r'[óòöôõ]'), 'o')
      .replaceAll(RegExp(r'[úùüû]'), 'u')
      .replaceAll('ñ', 'n')
      .replaceAll('ç', 'c')
      .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

class _SearchEntry {
  const _SearchEntry({
    required this.category,
    required this.id,
    required this.title,
    required this.subtitle,
    this.badge,
    required this.routePath,
    required this.normalizedTitle,
    required this.normalizedBody,
  });

  final SearchCategory category;
  final String id;
  final String title;
  final String subtitle;
  final String? badge;
  final String routePath;
  final String normalizedTitle;
  final String normalizedBody;
}

/// Motor de búsqueda instantáneo 100 % en memoria y tolerante a tildes.
class GlobalSearchEngine {
  GlobalSearchEngine(TripRepository repo) : _entries = _indexRepository(repo);

  final List<_SearchEntry> _entries;

  static List<_SearchEntry> _indexRepository(TripRepository repo) {
    final entries = <_SearchEntry>[];

    for (final d in repo.days) {
      final title = 'Día ${d.day} · ${d.title}';
      final body = [
        'dia ${d.day}',
        d.date,
        d.island,
        d.summary,
        d.itinerary.morning,
        d.itinerary.afternoon,
        d.itinerary.evening,
        d.accommodation,
        d.seniorTip,
        d.waypoints.map((w) => w.name).join(' '),
      ].join(' ');
      entries.add(
        _SearchEntry(
          category: SearchCategory.day,
          id: 'day-${d.day}',
          title: title,
          subtitle: '${d.date} · ${d.island}',
          badge: d.hasMaySeniorDiscount ? '-50% 65+' : 'Día ${d.day}',
          routePath: '/days/${d.day}',
          normalizedTitle: normalizeSearchText(title),
          normalizedBody: normalizeSearchText(body),
        ),
      );
    }

    for (final isl in repo.islands) {
      final body = [
        isl.name,
        isl.description,
        isl.highlights.join(' '),
        isl.hotel,
        isl.carRent,
        isl.justification.monuments,
        isl.justification.beaches,
      ].join(' ');
      entries.add(
        _SearchEntry(
          category: SearchCategory.island,
          id: isl.id,
          title: isl.name,
          subtitle: '${isl.daysCount} · ${isl.totalKm}',
          badge: isl.justification.badge,
          routePath: '/islands/${isl.id}',
          normalizedTitle: normalizeSearchText(isl.name),
          normalizedBody: normalizeSearchText(body),
        ),
      );
    }

    for (final acc in repo.accommodations) {
      final title = '${acc.island} · ${acc.name} / ${acc.optionB.name}';
      final body = [
        acc.island,
        acc.name,
        acc.optionB.name,
        acc.location,
        acc.highlights,
        acc.verdict,
        'booking hotel apartamento',
      ].join(' ');
      entries.add(
        _SearchEntry(
          category: SearchCategory.accommodation,
          id: acc.id,
          title: title,
          subtitle: 'A: ${acc.priceNight} · B: ${acc.optionB.priceNight} (${acc.nightsCount}n)',
          badge: 'A/B',
          routePath: '/accommodations/${acc.id}',
          normalizedTitle: normalizeSearchText(title),
          normalizedBody: normalizeSearchText(body),
        ),
      );
    }

    for (final m in repo.allMonuments) {
      final body = [m.name, m.island, m.location, m.desc, m.hours, m.seasonBadge].join(' ');
      entries.add(
        _SearchEntry(
          category: SearchCategory.monument,
          id: m.id,
          title: m.name,
          subtitle: '${m.island} · ${m.priceSenior}',
          badge: m.isFree
              ? 'Gratis'
              : m.hasMayDiscount
                  ? '-50% Mayo'
                  : null,
          routePath: '/monuments/${m.id}',
          normalizedTitle: normalizeSearchText(m.name),
          normalizedBody: normalizeSearchText(body),
        ),
      );
    }

    for (final fl in repo.flights) {
      final body = [fl.route, fl.airline, fl.dayLabel, fl.note, fl.origin.code, fl.dest.code].join(' ');
      entries.add(
        _SearchEntry(
          category: SearchCategory.transport,
          id: fl.id,
          title: 'Vuelo · ${fl.route}',
          subtitle: '${fl.dayLabel} · ${fl.airline}',
          badge: fl.price.split(' ').take(2).join(' '),
          routePath: '/transport/flights/${fl.id}',
          normalizedTitle: normalizeSearchText('vuelo ${fl.route} ${fl.airline}'),
          normalizedBody: normalizeSearchText(body),
        ),
      );
    }

    for (final fe in repo.ferries) {
      final body = [fe.route, fe.operator, fe.dayLabel, fe.seniorNote, fe.schedule].join(' ');
      entries.add(
        _SearchEntry(
          category: SearchCategory.transport,
          id: fe.id,
          title: 'Ferry · ${fe.route}',
          subtitle: '${fe.dayLabel} · ${fe.operator}',
          badge: fe.duration,
          routePath: '/transport/ferries/${fe.id}',
          normalizedTitle: normalizeSearchText('ferry ${fe.route} ${fe.operator}'),
          normalizedBody: normalizeSearchText(body),
        ),
      );
    }

    for (final car in repo.carRentalData.rentals) {
      final title = 'Coche ${car.island} · ${car.provider}';
      final body = [car.island, car.provider, car.carType, car.office, car.seniorTerms, 'scdw alquiler'].join(' ');
      entries.add(
        _SearchEntry(
          category: SearchCategory.transport,
          id: 'car-${car.islandId}',
          title: title,
          subtitle: '${car.days} días · ${car.cost}',
          badge: 'SCDW',
          routePath: '/transport/cars/${car.islandId}',
          normalizedTitle: normalizeSearchText(title),
          normalizedBody: normalizeSearchText(body),
        ),
      );
    }

    for (var i = 0; i < repo.config.resources.length; i++) {
      final r = repo.config.resources[i];
      final body = [r.title, r.category, r.subtitle, r.description].join(' ');
      entries.add(
        _SearchEntry(
          category: SearchCategory.resource,
          id: 'res-$i',
          title: r.title,
          subtitle: '${r.category} · ${r.description}',
          badge: 'Web',
          routePath: '/recommendations/resources',
          normalizedTitle: normalizeSearchText('${r.title} ${r.category}'),
          normalizedBody: normalizeSearchText(body),
        ),
      );
    }

    return List.unmodifiable(entries);
  }

  /// Devuelve resultados planos ordenados por relevancia.
  List<SearchResult> search(String query, {int limit = 40}) {
    final normalizedQuery = normalizeSearchText(query);
    if (normalizedQuery.isEmpty) return const [];

    final tokens = normalizedQuery.split(' ').where((t) => t.isNotEmpty).toList();
    final hits = <SearchResult>[];

    for (final entry in _entries) {
      var allMatch = true;
      var score = 0;

      for (final token in tokens) {
        final inTitle = entry.normalizedTitle.contains(token);
        final inBody = entry.normalizedBody.contains(token);
        if (!inTitle && !inBody) {
          allMatch = false;
          break;
        }
        if (entry.normalizedTitle == token) {
          score += 120;
        } else if (entry.normalizedTitle.startsWith(token)) {
          score += 80;
        } else if (inTitle) {
          score += 50;
        } else {
          score += 15;
        }
      }

      if (!allMatch) continue;
      if (entry.normalizedTitle.contains(normalizedQuery)) {
        score += 40;
      }

      hits.add(
        SearchResult(
          category: entry.category,
          id: entry.id,
          title: entry.title,
          subtitle: entry.subtitle,
          badge: entry.badge,
          routePath: entry.routePath,
          score: score,
        ),
      );
    }

    hits.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      return a.category.index.compareTo(b.category.index);
    });

    return hits.length > limit ? hits.sublist(0, limit) : hits;
  }

  /// Devuelve resultados agrupados por categoría manteniendo el orden de relevancia.
  Map<SearchCategory, List<SearchResult>> searchGrouped(
    String query, {
    int limitPerCategory = 8,
  }) {
    final flat = search(query, limit: 120);
    final grouped = <SearchCategory, List<SearchResult>>{};
    for (final item in flat) {
      final bucket = grouped.putIfAbsent(item.category, () => []);
      if (bucket.length < limitPerCategory) {
        bucket.add(item);
      }
    }
    return grouped;
  }
}
