import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_marker_cluster/flutter_map_marker_cluster.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/egeo_tokens.dart';
import '../../core/widgets/egeo_widgets.dart';
import '../../data/models/models.dart';
import 'maps_launcher.dart';
import 'osm_tile_cache.dart';

/// Provider global del servicio de caché offline OSM.
final osmTileCacheServiceProvider = Provider<OsmTileCacheService>(
  (ref) => OsmTileCacheService(),
);

/// Tipología visual de cada marcador en los mapas OSM.
enum MapMarkerKind {
  airport('Aeropuerto', Icons.flight_rounded, Color(0xFF4338CA)),
  port('Puerto', Icons.directions_boat_rounded, Color(0xFF0096C7)),
  hotel('Alojamiento', Icons.hotel_rounded, Color(0xFF6D28D9)),
  monument('Monumento', Icons.account_balance_rounded, Color(0xFF0A2540)),
  beach('Playa / Vista', Icons.beach_access_rounded, Color(0xFF0F766E)),
  village('Pueblo / Zona', Icons.location_city_rounded, Color(0xFFB27A29)),
  island('Isla', Icons.landscape_rounded, Color(0xFF0077B6)),
  other('Parada', Icons.place_rounded, Color(0xFFE63946));

  const MapMarkerKind(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;

  static MapMarkerKind fromWaypointType(String type) => switch (type.toLowerCase()) {
        'airport' => MapMarkerKind.airport,
        'port' => MapMarkerKind.port,
        'hotel' => MapMarkerKind.hotel,
        'monument' => MapMarkerKind.monument,
        'beach' => MapMarkerKind.beach,
        'village' || 'town' => MapMarkerKind.village,
        _ => MapMarkerKind.other,
      };
}

/// Marcador enriquecido para `AegeanOsmMap` con enlace interno y navegación Google Maps.
class MapPointMarker {
  const MapPointMarker({
    required this.title,
    required this.point,
    required this.kind,
    this.subtitle,
    this.badge,
    this.routePath,
    this.orderNumber,
    this.walking = false,
  });

  final String title;
  final GeoPoint point;
  final MapMarkerKind kind;
  final String? subtitle;
  final String? badge;
  final String? routePath;
  final int? orderNumber;
  final bool walking;
}

/// Componente reutilizable OpenStreetMap con rutas reales OSRM diferenciadas
/// (coche / a pie / ferry / vuelo), marcadores tipados, bottom sheet táctil y
/// controles grandes (centrar, zoom +/-, pantalla completa y aviso GPS).
class AegeanOsmMap extends ConsumerStatefulWidget {
  const AegeanOsmMap({
    super.key,
    required this.markers,
    this.routeSegments = const [],
    this.extraPolylines = const [],
    this.initialCenter,
    this.initialZoom = 11.5,
    this.title = 'Mapa OSM',
    this.enableClustering = false,
    this.showFullscreenButton = true,
    this.showLegend = true,
    this.useNetworkTiles = true,
    this.minHeight,
    this.onOpenExternalRoute,
  });

  final List<MapPointMarker> markers;
  final List<RouteSegment> routeSegments;
  final List<Polyline> extraPolylines;
  final GeoPoint? initialCenter;
  final double initialZoom;
  final String title;
  final bool enableClustering;
  final bool showFullscreenButton;
  final bool showLegend;

  /// Permite desactivar tiles de red en tests unitarios/widgets.
  final bool useNetworkTiles;
  final double? minHeight;
  final VoidCallback? onOpenExternalRoute;

  @override
  ConsumerState<AegeanOsmMap> createState() => _AegeanOsmMapState();
}

class _AegeanOsmMapState extends ConsumerState<AegeanOsmMap> {
  final MapController _mapController = MapController();
  late CachedOsmTileProvider _tileProvider;

  @override
  void initState() {
    super.initState();
    _tileProvider = CachedOsmTileProvider(
      cacheService: ref.read(osmTileCacheServiceProvider),
    );
  }

  LatLng get _computedCenter {
    if (widget.initialCenter != null) {
      return LatLng(widget.initialCenter!.lat, widget.initialCenter!.lng);
    }
    if (widget.markers.isNotEmpty) {
      final first = widget.markers.first.point;
      return LatLng(first.lat, first.lng);
    }
    return const LatLng(37.06, 25.4);
  }

  List<LatLng> _allPoints() {
    final pts = <LatLng>[];
    for (final m in widget.markers) {
      pts.add(LatLng(m.point.lat, m.point.lng));
    }
    for (final s in widget.routeSegments) {
      if (s.mode == RouteMode.air) continue; // Evitar alejar el zoom hasta Madrid
      for (final p in s.points) {
        pts.add(LatLng(p.lat, p.lng));
      }
    }
    return pts;
  }

  void _fitBounds() {
    final pts = _allPoints();
    if (pts.isEmpty) return;
    if (pts.length == 1) {
      _mapController.move(pts.first, 13.5);
      return;
    }
    final bounds = LatLngBounds.fromPoints(pts);
    try {
      _mapController.fitCamera(
        CameraFit.bounds(
          bounds: bounds,
          padding: const EdgeInsets.all(42),
          maxZoom: 15.0,
        ),
      );
    } catch (_) {
      _mapController.move(bounds.center, widget.initialZoom);
    }
  }

  void _zoomBy(double delta) {
    final cam = _mapController.camera;
    final next = (cam.zoom + delta).clamp(5.0, 18.0);
    _mapController.move(cam.center, next);
  }

  void _openMarkerSheet(MapPointMarker marker) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: context.egeo.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        final egeo = sheetCtx.egeo;
        final theme = Theme.of(sheetCtx);
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: marker.kind.color.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(marker.kind.icon, color: marker.kind.color, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            marker.title,
                            style: theme.textTheme.titleLarge,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            marker.kind.label,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: marker.kind.color,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (marker.badge != null)
                      SeniorBadge(label: marker.badge!, compact: true),
                  ],
                ),
                if (marker.subtitle != null && marker.subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    marker.subtitle!,
                    style: theme.textTheme.bodyMedium?.copyWith(color: egeo.textMain),
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  'Coordenadas: ${marker.point.lat.toStringAsFixed(5)}, ${marker.point.lng.toStringAsFixed(5)}',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    if (marker.routePath != null) ...[
                      Expanded(
                        child: PrimaryActionButton(
                          label: 'Ver ficha',
                          icon: Icons.open_in_new_rounded,
                          style: PrimaryActionStyle.outlined,
                          onPressed: () {
                            Navigator.of(sheetCtx).pop();
                            context.push(marker.routePath!);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: PrimaryActionButton.kind(
                        kind: EgeoActionKind.navigateGoogleMaps,
                        label: marker.walking ? 'Ir a pie' : 'Google Maps',
                        onPressed: () {
                          Navigator.of(sheetCtx).pop();
                          MapsLauncher.navigateToPoint(
                            context: context,
                            point: marker.point,
                            walking: marker.walking,
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  List<Polyline> _buildPolylines() {
    final result = <Polyline>[...widget.extraPolylines];
    for (final seg in widget.routeSegments) {
      final pts = seg.points.map((p) => LatLng(p.lat, p.lng)).toList();
      if (pts.length < 2) continue;
      switch (seg.mode) {
        case RouteMode.driving:
          result.add(
            Polyline(
              points: pts,
              color: const Color(0xFF0077B6),
              strokeWidth: 4.6,
              borderStrokeWidth: 1.5,
              borderColor: Colors.white.withValues(alpha: 0.85),
            ),
          );
        case RouteMode.foot:
          result.add(
            Polyline(
              points: pts,
              color: const Color(0xFF15803D),
              strokeWidth: 3.8,
              pattern: StrokePattern.dashed(segments: const [8, 6]),
            ),
          );
        case RouteMode.sea:
          result.add(
            Polyline(
              points: pts,
              color: const Color(0xFF0096C7),
              strokeWidth: 3.2,
              pattern: StrokePattern.dotted(spacingFactor: 2.2),
            ),
          );
        case RouteMode.air:
          result.add(
            Polyline(
              points: pts,
              color: const Color(0xFF4338CA),
              strokeWidth: 2.4,
              pattern: StrokePattern.dashed(segments: const [10, 8]),
            ),
          );
      }
    }
    return result;
  }

  List<Marker> _buildMarkers() {
    return widget.markers.map((m) {
      return Marker(
        point: LatLng(m.point.lat, m.point.lng),
        width: 46,
        height: 46,
        alignment: Alignment.center,
        child: Semantics(
          button: true,
          label: '${m.title}. ${m.kind.label}',
          child: GestureDetector(
            onTap: () => _openMarkerSheet(m),
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: m.kind.color,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2.5),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x400A2540),
                        blurRadius: 6,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(m.kind.icon, color: Colors.white, size: 19),
                ),
                if (m.orderNumber != null)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      width: 20,
                      height: 20,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: EgeoPalette.gold,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      child: Text(
                        '${m.orderNumber}',
                        style: const TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: EgeoPalette.primary,
                          height: 1.0,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }).toList(growable: false);
  }

  void _openFullscreen() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FullscreenOsmMapPage(
          title: widget.title,
          markers: widget.markers,
          routeSegments: widget.routeSegments,
          extraPolylines: widget.extraPolylines,
          initialCenter: widget.initialCenter,
          initialZoom: widget.initialZoom,
          enableClustering: widget.enableClustering,
          onOpenExternalRoute: widget.onOpenExternalRoute,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final egeo = context.egeo;
    final markers = _buildMarkers();
    final polylines = _buildPolylines();
    final hasDriving = widget.routeSegments.any((s) => s.mode == RouteMode.driving);
    final hasFoot = widget.routeSegments.any((s) => s.mode == RouteMode.foot);
    final hasSea = widget.routeSegments.any((s) => s.mode == RouteMode.sea);

    final mapWidget = Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: _computedCenter,
            initialZoom: widget.initialZoom,
            minZoom: 5,
            maxZoom: 18,
            backgroundColor: egeo.isDark
                ? const Color(0xFF0D2137)
                : const Color(0xFFDCEBF5),
            onMapReady: () {
              if (_allPoints().length >= 2) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) _fitBounds();
                });
              }
            },
          ),
          children: [
            if (widget.useNetworkTiles)
              TileLayer(
                urlTemplate: OsmTileCacheService.osmUrlTemplate,
                userAgentPackageName: 'com.grecia2027.app',
                tileProvider: _tileProvider,
                maxNativeZoom: 18,
              ),
            if (polylines.isNotEmpty) PolylineLayer(polylines: polylines),
            if (widget.enableClustering && markers.length > 8)
              MarkerClusterLayerWidget(
                options: MarkerClusterLayerOptions(
                  maxClusterRadius: 48,
                  size: const Size(44, 44),
                  markers: markers,
                  builder: (context, clusterMarkers) => Container(
                    decoration: BoxDecoration(
                      color: EgeoPalette.primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2.5),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${clusterMarkers.length}',
                      style: const TextStyle(
                        fontFamily: 'Outfit',
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              )
            else
              MarkerLayer(markers: markers),
          ],
        ),

        // Atribución OpenStreetMap limpia y compacta
        Positioned(
          left: 8,
          bottom: 8,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: egeo.surface.withValues(alpha: 0.88),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '© OpenStreetMap',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: egeo.textMuted,
              ),
            ),
          ),
        ),

        // Controles táctiles grandes (derecha)
        Positioned(
          right: 12,
          top: 12,
          child: Column(
            children: [
              _MapControlButton(
                icon: Icons.add_rounded,
                tooltip: 'Acercar',
                onTap: () => _zoomBy(1),
              ),
              const SizedBox(height: 8),
              _MapControlButton(
                icon: Icons.remove_rounded,
                tooltip: 'Alejar',
                onTap: () => _zoomBy(-1),
              ),
              const SizedBox(height: 8),
              _MapControlButton(
                icon: Icons.fit_screen_rounded,
                tooltip: 'Centrar ruta',
                onTap: _fitBounds,
              ),
              if (widget.showFullscreenButton) ...[
                const SizedBox(height: 8),
                _MapControlButton(
                  icon: Icons.fullscreen_rounded,
                  tooltip: 'Pantalla completa',
                  onTap: _openFullscreen,
                ),
              ],
              const SizedBox(height: 8),
              _MapControlButton(
                icon: Icons.my_location_rounded,
                tooltip: 'Mi ubicación GPS',
                onTap: () {
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Para navegación GPS paso a paso en carretera, pulsa «Navegar en Google Maps».',
                        ),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                },
              ),
            ],
          ),
        ),

        // Leyenda compacta de tipos de línea (arriba izquierda)
        if (widget.showLegend && (hasDriving || hasFoot || hasSea))
          Positioned(
            left: 12,
            top: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: egeo.surface.withValues(alpha: 0.94),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: egeo.surfaceBorder,
                  width: egeo.borderWidth,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (hasDriving)
                    const _LegendItem(color: Color(0xFF0077B6), label: 'Coche', dashed: false),
                  if (hasFoot)
                    const _LegendItem(color: Color(0xFF15803D), label: 'A pie', dashed: true),
                  if (hasSea)
                    const _LegendItem(color: Color(0xFF0096C7), label: 'Ferry', dashed: true),
                ],
              ),
            ),
          ),
      ],
    );

    if (widget.minHeight != null) {
      return SizedBox(height: widget.minHeight, child: mapWidget);
    }
    return mapWidget;
  }
}

class _MapControlButton extends StatelessWidget {
  const _MapControlButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final egeo = context.egeo;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: egeo.surface,
        elevation: egeo.useShadows ? 3 : 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: egeo.surfaceBorder,
            width: egeo.isHighContrast ? 1.8 : 1.0,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Icon(icon, color: egeo.textMain, size: 24),
          ),
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.color,
    required this.label,
    required this.dashed,
  });

  final Color color;
  final String label;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 18,
            height: 4,
            decoration: BoxDecoration(
              color: dashed ? Colors.transparent : color,
              borderRadius: BorderRadius.circular(2),
              border: dashed ? Border(bottom: BorderSide(color: color, width: 3)) : null,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'PlusJakartaSans',
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: context.egeo.textMain,
            ),
          ),
        ],
      ),
    );
  }
}

/// Vista de mapa OSM a pantalla completa con botón opcional directo a Google Maps.
class FullscreenOsmMapPage extends StatelessWidget {
  const FullscreenOsmMapPage({
    super.key,
    required this.title,
    required this.markers,
    required this.routeSegments,
    required this.extraPolylines,
    this.initialCenter,
    this.initialZoom = 11.5,
    this.enableClustering = false,
    this.onOpenExternalRoute,
  });

  final String title;
  final List<MapPointMarker> markers;
  final List<RouteSegment> routeSegments;
  final List<Polyline> extraPolylines;
  final GeoPoint? initialCenter;
  final double initialZoom;
  final bool enableClustering;
  final VoidCallback? onOpenExternalRoute;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: AegeanOsmMap(
        title: title,
        markers: markers,
        routeSegments: routeSegments,
        extraPolylines: extraPolylines,
        initialCenter: initialCenter,
        initialZoom: initialZoom,
        enableClustering: enableClustering,
        showFullscreenButton: false,
      ),
      bottomNavigationBar: onOpenExternalRoute != null
          ? SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: PrimaryActionButton.kind(
                  kind: EgeoActionKind.navigateGoogleMaps,
                  label: 'Navegar en Google Maps',
                  expanded: true,
                  onPressed: onOpenExternalRoute!,
                ),
              ),
            )
          : null,
    );
  }
}
