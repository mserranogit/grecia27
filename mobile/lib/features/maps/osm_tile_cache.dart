import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

/// Definición geográfica de una región de isla descargable para uso 100 % offline.
class IslandOfflineRegion {
  const IslandOfflineRegion({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.minLat,
    required this.maxLat,
    required this.minLng,
    required this.maxLng,
    required this.minZoom,
    required this.maxZoom,
  });

  final String id;
  final String name;
  final String subtitle;
  final double minLat;
  final double maxLat;
  final double minLng;
  final double maxLng;
  final int minZoom;
  final int maxZoom;

  /// Enumera todos los tiles `(z, x, y)` dentro del rectángulo de la isla.
  List<(int z, int x, int y)> enumerateTiles() {
    final result = <(int, int, int)>[];
    for (var z = minZoom; z <= maxZoom; z++) {
      final xMin = _lngToTileX(minLng, z);
      final xMax = _lngToTileX(maxLng, z);
      final yMin = _latToTileY(maxLat, z); // Norte tiene menor Y
      final yMax = _latToTileY(minLat, z);
      for (var x = xMin; x <= xMax; x++) {
        for (var y = yMin; y <= yMax; y++) {
          result.add((z, x, y));
        }
      }
    }
    return result;
  }

  int get estimatedTileCount => enumerateTiles().length;

  /// Estimación aproximada en MB (media ~20 KB por tile OSM estándar).
  double get estimatedSizeMb => (estimatedTileCount * 20.0) / 1024.0;

  static int _lngToTileX(double lng, int zoom) {
    final n = math.pow(2, zoom).toInt();
    return ((lng + 180.0) / 360.0 * n).floor().clamp(0, n - 1);
  }

  static int _latToTileY(double lat, int zoom) {
    final n = math.pow(2, zoom).toInt();
    final rad = lat * math.pi / 180.0;
    final y = ((1.0 - math.log(math.tan(rad) + 1.0 / math.cos(rad)) / math.pi) / 2.0 * n)
        .floor();
    return y.clamp(0, n - 1);
  }
}

/// Regiones predefinidas de las 8 áreas insulares (cubriendo las 9 islas del viaje).
const List<IslandOfflineRegion> kGreciaOfflineRegions = [
  IslandOfflineRegion(
    id: 'mykonos',
    name: 'Mykonos',
    subtitle: 'Chora, Tourlos, Ano Mera y playas',
    minLat: 37.39,
    maxLat: 37.51,
    minLng: 25.27,
    maxLng: 25.49,
    minZoom: 11,
    maxZoom: 14,
  ),
  IslandOfflineRegion(
    id: 'delos',
    name: 'Delos (UNESCO)',
    subtitle: 'Recinto arqueológico y puerto',
    minLat: 37.37,
    maxLat: 37.42,
    minLng: 25.24,
    maxLng: 25.29,
    minZoom: 12,
    maxZoom: 15,
  ),
  IslandOfflineRegion(
    id: 'syros',
    name: 'Syros',
    subtitle: 'Ermoupoli, Ano Syros y Kini',
    minLat: 37.37,
    maxLat: 37.50,
    minLng: 24.85,
    maxLng: 24.98,
    minZoom: 11,
    maxZoom: 14,
  ),
  IslandOfflineRegion(
    id: 'paros',
    name: 'Paros y Antíparos',
    subtitle: 'Parikia, Naoussa, Lefkes y Antíparos',
    minLat: 36.96,
    maxLat: 37.16,
    minLng: 25.00,
    maxLng: 25.29,
    minZoom: 10,
    maxZoom: 13,
  ),
  IslandOfflineRegion(
    id: 'naxos',
    name: 'Naxos',
    subtitle: 'Chora, interior, Halki y costa oeste',
    minLat: 36.92,
    maxLat: 37.21,
    minLng: 25.32,
    maxLng: 25.62,
    minZoom: 10,
    maxZoom: 13,
  ),
  IslandOfflineRegion(
    id: 'milos',
    name: 'Milos',
    subtitle: 'Adamas, Plaka, Sarakiniko y Kleftiko',
    minLat: 36.63,
    maxLat: 36.79,
    minLng: 24.30,
    maxLng: 24.57,
    minZoom: 10,
    maxZoom: 13,
  ),
  IslandOfflineRegion(
    id: 'koufonisia',
    name: 'Koufonisia',
    subtitle: 'Ano Koufonisi, Pori, Piscina y cuevas',
    minLat: 36.91,
    maxLat: 36.97,
    minLng: 25.56,
    maxLng: 25.65,
    minZoom: 11,
    maxZoom: 14,
  ),
  IslandOfflineRegion(
    id: 'kimolos',
    name: 'Kimolos',
    subtitle: 'Psathi, Chorio, Ellinika, Skiadi y Prassa',
    minLat: 36.76,
    maxLat: 36.84,
    minLng: 24.51,
    maxLng: 24.62,
    minZoom: 11,
    maxZoom: 14,
  ),
];

/// Estado actual en disco de una región offline.
class RegionCacheStats {
  const RegionCacheStats({
    required this.totalTiles,
    required this.cachedTiles,
    required this.sizeBytes,
  });

  final int totalTiles;
  final int cachedTiles;
  final int sizeBytes;

  double get sizeMb => sizeBytes / (1024.0 * 1024.0);
  double get ratio => totalTiles == 0 ? 0.0 : cachedTiles / totalTiles;
  bool get isComplete => totalTiles > 0 && cachedTiles >= totalTiles;
  bool get isPartial => cachedTiles > 0 && cachedTiles < totalTiles;
}

class DownloadCancelToken {
  bool _cancelled = false;
  bool get isCancelled => _cancelled;
  void cancel() => _cancelled = true;
}

/// Servicio persistente en disco para almacenar y descargar tiles de OpenStreetMap.
class OsmTileCacheService {
  static const String osmUrlTemplate = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const String userAgent = 'Grecia2027Mobile/1.0 (https://github.com/mserranogit/grecia27)';

  Directory? _cacheDir;

  Future<Directory> _ensureCacheDir() async {
    if (_cacheDir != null) return _cacheDir!;
    final support = await getApplicationSupportDirectory();
    final dir = Directory('${support.path}${Platform.pathSeparator}osm_tiles');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    _cacheDir = dir;
    return dir;
  }

  Future<File> tileFile(int z, int x, int y) async {
    final base = await _ensureCacheDir();
    return File(
      '${base.path}${Platform.pathSeparator}$z${Platform.pathSeparator}$x${Platform.pathSeparator}$y.png',
    );
  }

  Future<Uint8List?> readCachedTile(int z, int x, int y) async {
    try {
      final f = await tileFile(z, x, y);
      if (await f.exists()) {
        final bytes = await f.readAsBytes();
        if (bytes.length > 100) return bytes;
      }
    } catch (_) {}
    return null;
  }

  Future<void> writeCachedTile(int z, int x, int y, Uint8List bytes) async {
    try {
      final f = await tileFile(z, x, y);
      if (!await f.parent.exists()) {
        await f.parent.create(recursive: true);
      }
      await f.writeAsBytes(bytes, flush: false);
    } catch (_) {}
  }

  Future<RegionCacheStats> getRegionStats(IslandOfflineRegion region) async {
    final tiles = region.enumerateTiles();
    var cached = 0;
    var bytes = 0;
    final base = await _ensureCacheDir();
    for (final (z, x, y) in tiles) {
      final f = File(
        '${base.path}${Platform.pathSeparator}$z${Platform.pathSeparator}$x${Platform.pathSeparator}$y.png',
      );
      if (f.existsSync()) {
        cached++;
        bytes += f.lengthSync();
      }
    }
    return RegionCacheStats(
      totalTiles: tiles.length,
      cachedTiles: cached,
      sizeBytes: bytes,
    );
  }

  Future<int> getTotalCacheBytes() async {
    final base = await _ensureCacheDir();
    if (!await base.exists()) return 0;
    var total = 0;
    await for (final entity in base.list(recursive: true, followLinks: false)) {
      if (entity is File) {
        total += await entity.length();
      }
    }
    return total;
  }

  Future<void> deleteRegion(IslandOfflineRegion region) async {
    final base = await _ensureCacheDir();
    for (final (z, x, y) in region.enumerateTiles()) {
      final f = File(
        '${base.path}${Platform.pathSeparator}$z${Platform.pathSeparator}$x${Platform.pathSeparator}$y.png',
      );
      if (await f.exists()) {
        await f.delete();
      }
    }
  }

  Future<void> clearAll() async {
    final base = await _ensureCacheDir();
    if (await base.exists()) {
      await base.delete(recursive: true);
      await base.create(recursive: true);
    }
  }

  /// Descarga los tiles faltantes de una región con pausa respetuosa para OSM.
  Future<RegionCacheStats> downloadRegion(
    IslandOfflineRegion region, {
    void Function(int done, int total)? onProgress,
    DownloadCancelToken? cancelToken,
  }) async {
    final tiles = region.enumerateTiles();
    final total = tiles.length;
    var done = 0;
    var cached = 0;
    var totalBytes = 0;
    final client = http.Client();
    final base = await _ensureCacheDir();

    try {
      for (final (z, x, y) in tiles) {
        if (cancelToken?.isCancelled ?? false) break;

        final file = File(
          '${base.path}${Platform.pathSeparator}$z${Platform.pathSeparator}$x${Platform.pathSeparator}$y.png',
        );
        if (file.existsSync()) {
          final len = file.lengthSync();
          if (len > 100) {
            cached++;
            totalBytes += len;
            done++;
            onProgress?.call(done, total);
            continue;
          }
        }

        final url = Uri.parse('https://tile.openstreetmap.org/$z/$x/$y.png');
        try {
          final resp = await client.get(url, headers: {'User-Agent': userAgent}).timeout(
                const Duration(seconds: 12),
              );
          if (resp.statusCode == 200 && resp.bodyBytes.length > 100) {
            if (!file.parent.existsSync()) {
              file.parent.createSync(recursive: true);
            }
            await file.writeAsBytes(resp.bodyBytes, flush: false);
            cached++;
            totalBytes += resp.bodyBytes.length;
          }
        } catch (_) {
          // Si un tile falla puntualmente, continuamos con el resto.
        }

        done++;
        onProgress?.call(done, total);
        await Future<void>.delayed(const Duration(milliseconds: 55));
      }
    } finally {
      client.close();
    }

    return RegionCacheStats(
      totalTiles: total,
      cachedTiles: cached,
      sizeBytes: totalBytes,
    );
  }
}

/// `TileProvider` personalizado para `flutter_map` que prioriza siempre el disco local
/// (modo avión) y guarda automáticamente los tiles descargados al navegar.
class CachedOsmTileProvider extends TileProvider {
  CachedOsmTileProvider({required this.cacheService});

  final OsmTileCacheService cacheService;
  final http.Client _client = http.Client();

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    return _CachedOsmImageProvider(
      z: coordinates.z.round(),
      x: coordinates.x.round(),
      y: coordinates.y.round(),
      cacheService: cacheService,
      client: _client,
    );
  }
}

class _CachedOsmImageProvider extends ImageProvider<_CachedOsmImageProvider> {
  const _CachedOsmImageProvider({
    required this.z,
    required this.x,
    required this.y,
    required this.cacheService,
    required this.client,
  });

  final int z;
  final int x;
  final int y;
  final OsmTileCacheService cacheService;
  final http.Client client;

  @override
  Future<_CachedOsmImageProvider> obtainKey(ImageConfiguration configuration) {
    return SynchronousFuture<_CachedOsmImageProvider>(this);
  }

  @override
  ImageStreamCompleter loadImage(
    _CachedOsmImageProvider key,
    ImageDecoderCallback decode,
  ) {
    return MultiFrameImageStreamCompleter(
      codec: _loadAsync(key, decode),
      scale: 1.0,
    );
  }

  Future<ui.Codec> _loadAsync(
    _CachedOsmImageProvider key,
    ImageDecoderCallback decode,
  ) async {
    // 1. Intentar caché local offline primero
    final cached = await cacheService.readCachedTile(key.z, key.x, key.y);
    if (cached != null) {
      final buffer = await ui.ImmutableBuffer.fromUint8List(cached);
      return decode(buffer);
    }

    // 2. Intentar descarga online y persistir en disco
    try {
      final uri = Uri.parse('https://tile.openstreetmap.org/${key.z}/${key.x}/${key.y}.png');
      final resp = await client
          .get(uri, headers: {'User-Agent': OsmTileCacheService.userAgent})
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode == 200 && resp.bodyBytes.length > 100) {
        unawaited(cacheService.writeCachedTile(key.z, key.x, key.y, resp.bodyBytes));
        final buffer = await ui.ImmutableBuffer.fromUint8List(resp.bodyBytes);
        return await decode(buffer);
      }
    } catch (_) {
      // Sin conexión: devolver tile transparente para mostrar la polilínea igualmente.
    }

    final buffer = await ui.ImmutableBuffer.fromUint8List(_transparentTilePng);
    return decode(buffer);
  }

  @override
  bool operator ==(Object other) =>
      other is _CachedOsmImageProvider &&
      other.z == z &&
      other.x == x &&
      other.y == y;

  @override
  int get hashCode => Object.hash(z, x, y);
}

// PNG 1x1 transparente válido (usado como fallback limpio si no hay red ni caché).
final Uint8List _transparentTilePng = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
  0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
  0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
  0x42, 0x60, 0x82,
]);
