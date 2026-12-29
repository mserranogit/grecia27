import 'geo_point.dart';

enum RouteMode {
  driving,
  foot,
  sea,
  air;

  static RouteMode fromString(String value) => switch (value.toLowerCase()) {
        'foot' => RouteMode.foot,
        'sea' => RouteMode.sea,
        'air' => RouteMode.air,
        _ => RouteMode.driving,
      };
}

class RouteSegment {
  RouteSegment({
    required this.from,
    required this.to,
    required this.fromCoords,
    required this.toCoords,
    required this.mode,
    required this.polyline,
    required this.distanceKm,
    required this.durationMin,
    required this.source,
  });

  factory RouteSegment.fromJson(Map<String, dynamic> json) {
    return RouteSegment(
      from: json['from'] as String? ?? '',
      to: json['to'] as String? ?? '',
      fromCoords: GeoPoint.fromJson(json['fromCoords'] as List<dynamic>),
      toCoords: GeoPoint.fromJson(json['toCoords'] as List<dynamic>),
      mode: RouteMode.fromString(json['mode'] as String? ?? 'driving'),
      polyline: json['polyline'] as String? ?? '',
      distanceKm: (json['distanceKm'] as num?)?.toDouble() ?? 0.0,
      durationMin: (json['durationMin'] as num?)?.toDouble() ?? 0.0,
      source: json['source'] as String? ?? 'osrm',
    );
  }

  final String from;
  final String to;
  final GeoPoint fromCoords;
  final GeoPoint toCoords;
  final RouteMode mode;
  final String polyline;
  final double distanceKm;
  final double durationMin;
  final String source;

  List<GeoPoint>? _decodedCache;

  /// Puntos decodificados en caché para renderizar polilíneas reales sin recalcular.
  List<GeoPoint> get points =>
      _decodedCache ??= polyline.isEmpty ? [fromCoords, toCoords] : decodePolyline5(polyline);
}

class RouteCollection {
  const RouteCollection({
    required this.totalDrivingKm,
    required this.totalDrivingMin,
    required this.totalFootKm,
    required this.totalFootMin,
    required this.osrmSegments,
    required this.fallbackSegments,
    required this.segments,
  });

  factory RouteCollection.fromJson(Map<String, dynamic> json) {
    return RouteCollection(
      totalDrivingKm: (json['totalDrivingKm'] as num?)?.toDouble() ?? 0.0,
      totalDrivingMin: (json['totalDrivingMin'] as num?)?.toDouble() ?? 0.0,
      totalFootKm: (json['totalFootKm'] as num?)?.toDouble() ?? 0.0,
      totalFootMin: (json['totalFootMin'] as num?)?.toDouble() ?? 0.0,
      osrmSegments: (json['osrmSegments'] as num?)?.toInt() ?? 0,
      fallbackSegments: (json['fallbackSegments'] as num?)?.toInt() ?? 0,
      segments: ((json['segments'] as List<dynamic>?) ?? const [])
          .map((e) => RouteSegment.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  final double totalDrivingKm;
  final double totalDrivingMin;
  final double totalFootKm;
  final double totalFootMin;
  final int osrmSegments;
  final int fallbackSegments;
  final List<RouteSegment> segments;
}

class FerryRouteTrack {
  FerryRouteTrack({
    required this.id,
    required this.route,
    required this.from,
    required this.to,
    required this.polyline,
    required this.distanceKm,
    required this.durationMin,
  });

  factory FerryRouteTrack.fromJson(Map<String, dynamic> json) {
    return FerryRouteTrack(
      id: json['id'] as String? ?? '',
      route: json['route'] as String? ?? '',
      from: json['from'] as String? ?? '',
      to: json['to'] as String? ?? '',
      polyline: json['polyline'] as String? ?? '',
      distanceKm: (json['distanceKm'] as num?)?.toDouble() ?? 0.0,
      durationMin: (json['durationMin'] as num?)?.toDouble() ?? 0.0,
    );
  }

  final String id;
  final String route;
  final String from;
  final String to;
  final String polyline;
  final double distanceKm;
  final double durationMin;

  List<GeoPoint>? _decodedCache;
  List<GeoPoint> get points => _decodedCache ??= decodePolyline5(polyline);
}

class OsrmRoutesBundle {
  const OsrmRoutesBundle({
    required this.days,
    required this.islands,
    required this.ferries,
    required this.osrmSegmentsTotal,
    required this.fallbackSegmentsTotal,
  });

  factory OsrmRoutesBundle.fromJson(Map<String, dynamic> json) {
    final stats = (json['stats'] as Map<String, dynamic>?) ?? const {};
    final rawDays = (json['days'] as Map<String, dynamic>?) ?? const {};
    final rawIslands = (json['islands'] as Map<String, dynamic>?) ?? const {};
    final rawFerries = (json['ferries'] as Map<String, dynamic>?) ?? const {};

    final days = <int, RouteCollection>{};
    for (final entry in rawDays.entries) {
      final numKey = int.tryParse(entry.key);
      if (numKey != null) {
        days[numKey] = RouteCollection.fromJson(entry.value as Map<String, dynamic>);
      }
    }

    final islands = <String, RouteCollection>{};
    for (final entry in rawIslands.entries) {
      islands[entry.key] = RouteCollection.fromJson(entry.value as Map<String, dynamic>);
    }

    final ferries = <String, FerryRouteTrack>{};
    for (final entry in rawFerries.entries) {
      ferries[entry.key] = FerryRouteTrack.fromJson(entry.value as Map<String, dynamic>);
    }

    return OsrmRoutesBundle(
      days: Map.unmodifiable(days),
      islands: Map.unmodifiable(islands),
      ferries: Map.unmodifiable(ferries),
      osrmSegmentsTotal: (stats['osrmSegments'] as num?)?.toInt() ?? 0,
      fallbackSegmentsTotal: (stats['fallbackSegments'] as num?)?.toInt() ?? 0,
    );
  }

  final Map<int, RouteCollection> days;
  final Map<String, RouteCollection> islands;
  final Map<String, FerryRouteTrack> ferries;
  final int osrmSegmentsTotal;
  final int fallbackSegmentsTotal;
}
