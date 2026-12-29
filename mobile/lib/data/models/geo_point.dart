/// Coordenada geográfica inmutable (`lat`, `lng`) compatible con JSON `[lat, lng]`.
class GeoPoint {
  const GeoPoint(this.lat, this.lng);

  factory GeoPoint.fromJson(List<dynamic> json) {
    return GeoPoint(
      (json[0] as num).toDouble(),
      (json[1] as num).toDouble(),
    );
  }

  final double lat;
  final double lng;

  @override
  String toString() => 'GeoPoint(${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)})';
}

/// Decodifica una cadena Google Polyline5 en una lista de [GeoPoint].
List<GeoPoint> decodePolyline5(String encoded) {
  final points = <GeoPoint>[];
  var index = 0;
  var lat = 0;
  var lng = 0;
  final len = encoded.length;

  while (index < len) {
    for (var coord = 0; coord < 2; coord++) {
      var shift = 0;
      var result = 0;
      while (true) {
        final b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1F) << shift;
        shift += 5;
        if (b < 0x20) break;
      }
      final delta = (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
      if (coord == 0) {
        lat += delta;
      } else {
        lng += delta;
      }
    }
    points.add(GeoPoint(lat / 1e5, lng / 1e5));
  }
  return points;
}
