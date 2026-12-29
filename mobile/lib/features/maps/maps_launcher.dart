import 'package:material_ui/material_ui.dart';

import '../../core/utils/external_launcher.dart';
import '../../data/models/models.dart';

/// Lanzador dedicado de Google Maps para navegación paso a paso en coche o a pie,
/// así como rutas multi-parada verificadas desde los JSON del viaje.
abstract final class MapsLauncher {
  /// Inicia navegación hacia un punto concreto en Google Maps (coche o a pie).
  static Future<void> navigateToPoint({
    required BuildContext context,
    required GeoPoint point,
    bool walking = false,
  }) {
    return ExternalLauncher.openGoogleMapsNavigation(
      context: context,
      lat: point.lat,
      lng: point.lng,
      walking: walking,
    );
  }

  /// Abre la ruta completa de un día en Google Maps (prioriza `gmapsUrl` verificado).
  static Future<void> openDayRoute({
    required BuildContext context,
    required ItineraryDay day,
  }) {
    if (day.gmapsUrl.trim().isNotEmpty) {
      return ExternalLauncher.openGoogleMapsUrl(
        context,
        day.gmapsUrl,
        fallbackLat: day.mapCenter.lat,
        fallbackLng: day.mapCenter.lng,
      );
    }
    return openMultiStopRoute(
      context: context,
      points: day.waypoints.map((w) => w.coords).toList(),
    );
  }

  /// Abre el circuito completo de una isla en Google Maps.
  static Future<void> openIslandRoute({
    required BuildContext context,
    required Island island,
  }) {
    return ExternalLauncher.openGoogleMapsUrl(
      context,
      island.gmapsQuery,
      fallbackLat: island.mapCenter.lat,
      fallbackLng: island.mapCenter.lng,
    );
  }

  /// Abre una ruta multi-parada construida a partir de coordenadas.
  static Future<void> openMultiStopRoute({
    required BuildContext context,
    required List<GeoPoint> points,
    bool walking = false,
  }) {
    if (points.isEmpty) return Future.value();
    if (points.length == 1) {
      return navigateToPoint(
        context: context,
        point: points.first,
        walking: walking,
      );
    }
    final mode = walking ? 'walking' : 'driving';
    final origin = '${points.first.lat},${points.first.lng}';
    final dest = '${points.last.lat},${points.last.lng}';
    final middle = points.length > 2
        ? points
            .sublist(1, points.length - 1)
            .take(8)
            .map((p) => '${p.lat},${p.lng}')
            .join('|')
        : '';
    final url = StringBuffer(
      'https://www.google.com/maps/dir/?api=1&origin=$origin&destination=$dest&travelmode=$mode',
    );
    if (middle.isNotEmpty) {
      url.write('&waypoints=${Uri.encodeQueryComponent(middle)}');
    }
    return ExternalLauncher.openUrl(context, url.toString());
  }
}
