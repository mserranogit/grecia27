import 'geo_point.dart';

class DayItineraryBlocks {
  const DayItineraryBlocks({
    required this.morning,
    required this.afternoon,
    required this.evening,
  });

  factory DayItineraryBlocks.fromJson(Map<String, dynamic> json) {
    return DayItineraryBlocks(
      morning: json['morning'] as String? ?? '',
      afternoon: json['afternoon'] as String? ?? '',
      evening: json['evening'] as String? ?? '',
    );
  }

  final String morning;
  final String afternoon;
  final String evening;
}

class DayOptions {
  const DayOptions({required this.a, required this.b});

  factory DayOptions.fromJson(Map<String, dynamic> json) {
    return DayOptions(
      a: json['a'] as String? ?? '',
      b: json['b'] as String? ?? '',
    );
  }

  final String a;
  final String b;
}

class DayLogistics {
  const DayLogistics({required this.type, required this.details});

  factory DayLogistics.fromJson(Map<String, dynamic> json) {
    return DayLogistics(
      type: json['type'] as String? ?? '',
      details: ((json['details'] as List<dynamic>?) ?? const [])
          .map((e) => e.toString())
          .toList(growable: false),
    );
  }

  final String type;
  final List<String> details;
}

class DayWaypoint {
  const DayWaypoint({
    required this.name,
    required this.type,
    required this.coords,
    required this.desc,
  });

  factory DayWaypoint.fromJson(Map<String, dynamic> json) {
    return DayWaypoint(
      name: json['name'] as String? ?? '',
      type: json['type'] as String? ?? 'other',
      coords: GeoPoint.fromJson(json['coords'] as List<dynamic>),
      desc: json['desc'] as String? ?? '',
    );
  }

  final String name;
  final String type;
  final GeoPoint coords;
  final String desc;
}

class AltLink {
  const AltLink({required this.id, required this.label});

  factory AltLink.fromJson(Map<String, dynamic> json) {
    return AltLink(
      id: json['id'] as String? ?? '',
      label: json['label'] as String? ?? '',
    );
  }

  final String id;
  final String label;
}

class ItineraryDay {
  const ItineraryDay({
    required this.day,
    required this.date,
    required this.title,
    required this.island,
    required this.islandId,
    required this.summary,
    required this.itinerary,
    required this.options,
    required this.logistics,
    required this.mapCenter,
    required this.zoom,
    required this.waypoints,
    required this.routeCoords,
    required this.gmapsUrl,
    required this.seniorTag,
    required this.accommodation,
    required this.seniorTip,
    required this.altLinks,
  });

  factory ItineraryDay.fromJson(Map<String, dynamic> json) {
    return ItineraryDay(
      day: json['day'] as int,
      date: json['date'] as String? ?? '',
      title: json['title'] as String? ?? '',
      island: json['island'] as String? ?? '',
      islandId: json['islandId'] as String? ?? '',
      summary: json['summary'] as String? ?? '',
      itinerary: DayItineraryBlocks.fromJson(
        (json['itinerary'] as Map<String, dynamic>?) ?? const {},
      ),
      options: DayOptions.fromJson(
        (json['options'] as Map<String, dynamic>?) ?? const {},
      ),
      logistics: DayLogistics.fromJson(
        (json['logistics'] as Map<String, dynamic>?) ?? const {},
      ),
      mapCenter: GeoPoint.fromJson(json['mapCenter'] as List<dynamic>),
      zoom: (json['zoom'] as num?)?.toDouble() ?? 12.0,
      waypoints: ((json['waypoints'] as List<dynamic>?) ?? const [])
          .map((e) => DayWaypoint.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      routeCoords: ((json['routeCoords'] as List<dynamic>?) ?? const [])
          .map((e) => GeoPoint.fromJson(e as List<dynamic>))
          .toList(growable: false),
      gmapsUrl: json['gmapsUrl'] as String? ?? '',
      seniorTag: json['seniorTag'] as String? ?? '',
      accommodation: json['accommodation'] as String? ?? '',
      seniorTip: json['seniorTip'] as String? ?? '',
      altLinks: ((json['altLinks'] as List<dynamic>?) ?? const [])
          .map((e) => AltLink.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  final int day;
  final String date;
  final String title;
  final String island;
  final String islandId;
  final String summary;
  final DayItineraryBlocks itinerary;
  final DayOptions options;
  final DayLogistics logistics;
  final GeoPoint mapCenter;
  final double zoom;
  final List<DayWaypoint> waypoints;
  final List<GeoPoint> routeCoords;
  final String gmapsUrl;
  final String seniorTag;
  final String accommodation;
  final String seniorTip;
  final List<AltLink> altLinks;

  bool get hasMaySeniorDiscount => seniorTag.toLowerCase().contains('mayo');
}
