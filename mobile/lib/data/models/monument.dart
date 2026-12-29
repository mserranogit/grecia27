import 'accommodation.dart';
import 'geo_point.dart';

class Monument {
  const Monument({
    required this.id,
    required this.island,
    required this.islandId,
    required this.name,
    required this.desc,
    required this.location,
    required this.coords,
    required this.hours,
    required this.priceGeneral,
    required this.priceSenior,
    required this.seasonBadge,
    required this.accessibility,
    required this.link,
  });

  factory Monument.fromJson({
    required String islandName,
    required int index,
    required Map<String, dynamic> json,
  }) {
    final islId = islandNameToId(islandName);
    final slug = '${islId}_$index';
    return Monument(
      id: slug,
      island: islandName,
      islandId: islId,
      name: json['name'] as String? ?? '',
      desc: json['desc'] as String? ?? '',
      location: json['location'] as String? ?? '',
      coords: json['coords'] != null
          ? GeoPoint.fromJson(json['coords'] as List<dynamic>)
          : null,
      hours: json['hours'] as String? ?? '',
      priceGeneral: json['priceGeneral'] as String? ?? '',
      priceSenior: json['priceSenior'] as String? ?? '',
      seasonBadge: json['seasonBadge'] as String? ?? '',
      accessibility: json['accessibility'] as String? ?? 'moderate',
      link: json['link'] as String? ?? '',
    );
  }

  final String id;
  final String island;
  final String islandId;
  final String name;
  final String desc;
  final String location;
  final GeoPoint? coords;
  final String hours;
  final String priceGeneral;
  final String priceSenior;
  final String seasonBadge;
  final String accessibility;
  final String link;

  bool get isFree => priceGeneral.toLowerCase().contains('gratis');
  bool get hasMayDiscount =>
      seasonBadge.toLowerCase().contains('-50%') ||
      priceSenior.toLowerCase().contains('-50%');
}

class MonumentGroup {
  const MonumentGroup({
    required this.island,
    required this.islandId,
    required this.sites,
  });

  factory MonumentGroup.fromJson(Map<String, dynamic> json) {
    final islandName = json['island'] as String? ?? '';
    final rawSites = (json['sites'] as List<dynamic>?) ?? const [];
    final sites = <Monument>[];
    for (var i = 0; i < rawSites.length; i++) {
      sites.add(
        Monument.fromJson(
          islandName: islandName,
          index: i,
          json: rawSites[i] as Map<String, dynamic>,
        ),
      );
    }
    return MonumentGroup(
      island: islandName,
      islandId: islandNameToId(islandName),
      sites: List.unmodifiable(sites),
    );
  }

  final String island;
  final String islandId;
  final List<Monument> sites;
}
