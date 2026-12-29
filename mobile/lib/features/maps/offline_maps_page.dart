import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/egeo_tokens.dart';
import '../../core/widgets/egeo_widgets.dart';
import '../drawer/egeo_drawer.dart';
import 'aegean_osm_map.dart';
import 'osm_tile_cache.dart';

/// Gestor de descarga y caché offline de mapas OpenStreetMap para las 8 zonas insulares.
class OfflineMapsPage extends ConsumerStatefulWidget {
  const OfflineMapsPage({super.key});

  @override
  ConsumerState<OfflineMapsPage> createState() => _OfflineMapsPageState();
}

class _OfflineMapsPageState extends ConsumerState<OfflineMapsPage> {
  final Map<String, RegionCacheStats> _stats = {};
  final Map<String, double> _progress = {};
  String? _activeRegionId;
  bool _downloadingAll = false;
  DownloadCancelToken? _cancelToken;
  bool _loadingStats = true;
  int _totalBytes = 0;

  @override
  void initState() {
    super.initState();
    _refreshStats();
  }

  Future<void> _refreshStats() async {
    final service = ref.read(osmTileCacheServiceProvider);
    final updated = <String, RegionCacheStats>{};
    for (final region in kGreciaOfflineRegions) {
      updated[region.id] = await service.getRegionStats(region);
    }
    final total = await service.getTotalCacheBytes();
    if (!mounted) return;
    setState(() {
      _stats
        ..clear()
        ..addAll(updated);
      _totalBytes = total;
      _loadingStats = false;
    });
  }

  Future<void> _downloadSingle(IslandOfflineRegion region) async {
    if (_activeRegionId != null) return;
    final token = DownloadCancelToken();
    setState(() {
      _cancelToken = token;
      _activeRegionId = region.id;
      _progress[region.id] = 0;
    });

    final service = ref.read(osmTileCacheServiceProvider);
    final result = await service.downloadRegion(
      region,
      cancelToken: token,
      onProgress: (done, total) {
        if (!mounted) return;
        setState(() {
          _progress[region.id] = total == 0 ? 0 : done / total;
        });
      },
    );

    final totalBytes = await service.getTotalCacheBytes();
    if (!mounted) return;
    setState(() {
      _stats[region.id] = result;
      _totalBytes = totalBytes;
      _activeRegionId = null;
      _progress.remove(region.id);
      _cancelToken = null;
    });
  }

  Future<void> _downloadAll() async {
    if (_activeRegionId != null) return;
    final token = DownloadCancelToken();
    setState(() {
      _downloadingAll = true;
      _cancelToken = token;
    });

    final service = ref.read(osmTileCacheServiceProvider);
    for (final region in kGreciaOfflineRegions) {
      if (token.isCancelled || !mounted) break;
      final current = _stats[region.id];
      if (current != null && current.isComplete) continue;

      setState(() {
        _activeRegionId = region.id;
        _progress[region.id] = 0;
      });
      final result = await service.downloadRegion(
        region,
        cancelToken: token,
        onProgress: (done, total) {
          if (!mounted) return;
          setState(() => _progress[region.id] = total == 0 ? 0 : done / total);
        },
      );
      if (!mounted) return;
      setState(() {
        _stats[region.id] = result;
        _progress.remove(region.id);
      });
    }

    final totalBytes = await service.getTotalCacheBytes();
    if (!mounted) return;
    setState(() {
      _totalBytes = totalBytes;
      _activeRegionId = null;
      _downloadingAll = false;
      _cancelToken = null;
    });
  }

  Future<void> _deleteRegion(IslandOfflineRegion region) async {
    final service = ref.read(osmTileCacheServiceProvider);
    await service.deleteRegion(region);
    await _refreshStats();
  }

  @override
  void dispose() {
    _cancelToken?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final egeo = context.egeo;
    final theme = Theme.of(context);
    final completedCount = _stats.values.where((s) => s.isComplete).length;
    final totalMb = _totalBytes / (1024.0 * 1024.0);
    final estimatedTotalMb = kGreciaOfflineRegions.fold<double>(
      0.0,
      (sum, r) => sum + r.estimatedSizeMb,
    );

    return Scaffold(
      drawer: const EgeoDrawer(),
      appBar: AppBar(title: const Text('Gestor de Mapas Offline')),
      body: _loadingStats
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Cabecera resumen
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [egeo.brandGradientStart, egeo.brandGradientEnd],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(EgeoMetrics.radiusLg),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.offline_pin_rounded, color: Color(0xFF86EFAC), size: 22),
                          SizedBox(width: 8),
                          Text(
                            'MAPAS OSM SIN CONEXIÓN',
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                              color: Color(0xFF86EFAC),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '$completedCount de ${kGreciaOfflineRegions.length} islas listas',
                        style: const TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Espacio ocupado: ${totalMb.toStringAsFixed(1)} MB (est. completo ~${estimatedTotalMb.toStringAsFixed(0)} MB). Descárgalas en casa con Wi-Fi.',
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: Color(0xFFE2E8F0),
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (_activeRegionId != null)
                        PrimaryActionButton(
                          label: 'Cancelar descarga',
                          icon: Icons.stop_circle_rounded,
                          style: PrimaryActionStyle.outlined,
                          expanded: true,
                          onPressed: () => _cancelToken?.cancel(),
                        )
                      else
                        PrimaryActionButton(
                          label: 'Descargar todas las islas (Wi-Fi)',
                          icon: Icons.download_for_offline_rounded,
                          style: PrimaryActionStyle.accent,
                          expanded: true,
                          onPressed: _downloadAll,
                        ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),
                for (final region in kGreciaOfflineRegions) ...[
                  _RegionCard(
                    region: region,
                    stats: _stats[region.id],
                    progress: _progress[region.id],
                    isBusy: _activeRegionId != null || _downloadingAll,
                    onDownload: () => _downloadSingle(region),
                    onDelete: () => _deleteRegion(region),
                  ),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 6),
                Text(
                  'Nota: Los trazados de carreteras y senderos (rutas_osrm.json) ya están incluidos dentro de la app al 100 % incluso sin descargar tiles.',
                  style: theme.textTheme.bodySmall?.copyWith(color: egeo.textMuted),
                ),
              ],
            ),
    );
  }
}

class _RegionCard extends StatelessWidget {
  const _RegionCard({
    required this.region,
    required this.stats,
    required this.progress,
    required this.isBusy,
    required this.onDownload,
    required this.onDelete,
  });

  final IslandOfflineRegion region;
  final RegionCacheStats? stats;
  final double? progress;
  final bool isBusy;
  final VoidCallback onDownload;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final egeo = context.egeo;
    final theme = Theme.of(context);
    final isComplete = stats?.isComplete ?? false;
    final isPartial = stats?.isPartial ?? false;

    final badge = isComplete
        ? const SeniorBadge(
            label: 'Lista offline',
            variant: SeniorBadgeVariant.seniorDiscount,
            icon: Icons.check_circle_rounded,
            compact: true,
          )
        : isPartial
            ? SeniorBadge(
                label: '${((stats?.ratio ?? 0) * 100).round()}%',
                variant: SeniorBadgeVariant.recommended,
                compact: true,
              )
            : const SeniorBadge(
                label: 'Pendiente',
                variant: SeniorBadgeVariant.juneStandard,
                compact: true,
              );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: egeo.surface,
        borderRadius: BorderRadius.circular(EgeoMetrics.radiusMd),
        border: Border.all(color: egeo.surfaceBorder, width: egeo.borderWidth),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(region.name, style: theme.textTheme.titleMedium),
              ),
              badge,
            ],
          ),
          const SizedBox(height: 3),
          Text(region.subtitle, style: theme.textTheme.bodySmall),
          const SizedBox(height: 6),
          Text(
            'Zoom ${region.minZoom}–${region.maxZoom} · ${stats?.cachedTiles ?? 0}/${region.estimatedTileCount} tiles · ~${region.estimatedSizeMb.toStringAsFixed(1)} MB',
            style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
          ),
          if (progress != null) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: egeo.surfaceSubtle,
                color: egeo.accent,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: isBusy ? null : onDownload,
                  icon: Icon(
                    isComplete ? Icons.refresh_rounded : Icons.download_rounded,
                    size: 20,
                  ),
                  label: Text(isComplete ? 'Actualizar' : 'Descargar'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
              ),
              if ((stats?.cachedTiles ?? 0) > 0) ...[
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Borrar caché de ${region.name}',
                  onPressed: isBusy ? null : onDelete,
                  icon: Icon(Icons.delete_outline_rounded, color: egeo.coral),
                  style: IconButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    side: BorderSide(color: egeo.surfaceBorder),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
