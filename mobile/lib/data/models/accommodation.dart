import 'geo_point.dart';

class AccommodationOptionB {
  const AccommodationOptionB({
    required this.name,
    required this.stars,
    required this.rating,
    required this.breakfast,
    required this.parking,
    required this.priceNight,
    required this.subtotal,
    required this.climateTax,
    required this.totalWithTax,
    required this.diffVsA,
    required this.url,
  });

  factory AccommodationOptionB.fromJson(Map<String, dynamic> json) {
    return AccommodationOptionB(
      name: json['name'] as String? ?? '',
      stars: json['stars'] as String? ?? '',
      rating: json['rating'] as String? ?? '',
      breakfast: json['breakfast'] as String? ?? '',
      parking: json['parking'] as String? ?? '',
      priceNight: json['priceNight'] as String? ?? '',
      subtotal: (json['subtotal'] as num?)?.toInt() ?? 0,
      climateTax: (json['climateTax'] as num?)?.toInt() ?? 0,
      totalWithTax: json['totalWithTax'] as String? ?? '',
      diffVsA: json['diffVsA'] as String? ?? '',
      url: json['url'] as String? ?? '',
    );
  }

  final String name;
  final String stars;
  final String rating;
  final String breakfast;
  final String parking;
  final String priceNight;
  final int subtotal;
  final int climateTax;
  final String totalWithTax;
  final String diffVsA;
  final String url;
}

class Accommodation {
  const Accommodation({
    required this.id,
    required this.island,
    required this.islandId,
    required this.nightsCount,
    required this.nights,
    required this.name,
    required this.type,
    required this.rating,
    required this.priceNight,
    required this.subtotal,
    required this.climateTax,
    required this.priceTotal,
    required this.location,
    required this.coords,
    required this.highlights,
    required this.url,
    required this.optionB,
    required this.verdict,
  });

  factory Accommodation.fromJson(Map<String, dynamic> json) {
    final islandName = json['island'] as String? ?? '';
    return Accommodation(
      id: json['id'] as String? ?? '',
      island: islandName,
      islandId: islandNameToId(islandName),
      nightsCount: (json['nightsCount'] as num?)?.toInt() ?? 0,
      nights: json['nights'] as String? ?? '',
      name: json['name'] as String? ?? '',
      type: json['type'] as String? ?? '',
      rating: json['rating'] as String? ?? '',
      priceNight: json['priceNight'] as String? ?? '',
      subtotal: (json['subtotal'] as num?)?.toInt() ?? 0,
      climateTax: (json['climateTax'] as num?)?.toInt() ?? 0,
      priceTotal: json['priceTotal'] as String? ?? '',
      location: json['location'] as String? ?? '',
      coords: GeoPoint.fromJson(json['coords'] as List<dynamic>),
      highlights: json['highlights'] as String? ?? '',
      url: json['url'] as String? ?? '',
      optionB: AccommodationOptionB.fromJson(
        (json['optionB'] as Map<String, dynamic>?) ?? const {},
      ),
      verdict: json['verdict'] as String? ?? '',
    );
  }

  final String id;
  final String island;
  final String islandId;
  final int nightsCount;
  final String nights;
  final String name;
  final String type;
  final String rating;
  final String priceNight;
  final int subtotal;
  final int climateTax;
  final String priceTotal;
  final String location;
  final GeoPoint coords;
  final String highlights;
  final String url;
  final AccommodationOptionB optionB;
  final String verdict;
}

/// Normaliza el nombre de isla de los JSON al `islandId` canónico de `islas.json`.
String islandNameToId(String name) {
  final n = name.toLowerCase();
  if (n.contains('mykonos')) return 'mykonos';
  if (n.contains('delos')) return 'delos';
  if (n.contains('syros')) return 'syros';
  if (n.contains('antíparos') || n.contains('antiparos') || n.contains('paros')) {
    return 'paros';
  }
  if (n.contains('naxos')) return 'naxos';
  if (n.contains('koufonisi')) return 'koufonisia';
  if (n.contains('milos')) return 'milos';
  if (n.contains('kimolos')) return 'kimolos';
  return n.trim();
}
