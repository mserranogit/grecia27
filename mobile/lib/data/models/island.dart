import 'geo_point.dart';

class IslandJustification {
  const IslandJustification({
    required this.badge,
    required this.days,
    required this.nights,
    required this.monuments,
    required this.beaches,
    required this.activities,
    required this.whyDays,
  });

  factory IslandJustification.fromJson(Map<String, dynamic> json) {
    return IslandJustification(
      badge: json['badge'] as String? ?? '',
      days: json['days'] as int? ?? 0,
      nights: json['nights'] as int? ?? 0,
      monuments: json['monuments'] as String? ?? '',
      beaches: json['beaches'] as String? ?? '',
      activities: json['activities'] as String? ?? '',
      whyDays: json['whyDays'] as String? ?? '',
    );
  }

  final String badge;
  final int days;
  final int nights;
  final String monuments;
  final String beaches;
  final String activities;
  final String whyDays;
}

class Island {
  const Island({
    required this.id,
    required this.name,
    required this.daysCount,
    required this.mapCenter,
    required this.zoom,
    required this.totalKm,
    required this.totalDrivingTime,
    required this.description,
    required this.highlights,
    required this.hotel,
    required this.carRent,
    required this.gmapsQuery,
    required this.justification,
  });

  factory Island.fromJson(Map<String, dynamic> json) {
    return Island(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      daysCount: json['daysCount'] as String? ?? '',
      mapCenter: GeoPoint.fromJson(json['mapCenter'] as List<dynamic>),
      zoom: (json['zoom'] as num?)?.toDouble() ?? 11.0,
      totalKm: json['totalKm'] as String? ?? '',
      totalDrivingTime: json['totalDrivingTime'] as String? ?? '',
      description: json['description'] as String? ?? '',
      highlights: ((json['highlights'] as List<dynamic>?) ?? const [])
          .map((e) => e.toString())
          .toList(growable: false),
      hotel: json['hotel'] as String? ?? '',
      carRent: json['carRent'] as String? ?? '',
      gmapsQuery: json['gmapsQuery'] as String? ?? '',
      justification: IslandJustification.fromJson(
        (json['justification'] as Map<String, dynamic>?) ?? const {},
      ),
    );
  }

  final String id;
  final String name;
  final String daysCount;
  final GeoPoint mapCenter;
  final double zoom;
  final String totalKm;
  final String totalDrivingTime;
  final String description;
  final List<String> highlights;
  final String hotel;
  final String carRent;
  final String gmapsQuery;
  final IslandJustification justification;
}
