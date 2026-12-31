import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/egeo_tokens.dart';
import '../../core/widgets/egeo_widgets.dart';
import '../../data/models/audio_guide.dart';
import '../../data/repositories/audio_guide_repository.dart';
import '../drawer/egeo_drawer.dart';
import 'audio_player_controller.dart';
import 'audio_player_sheet.dart';

/// Pantalla completa de Audioguías (Fase 7):
/// - 9 islas, 61 pistas en español, 100 % navegables y guiones legibles offline.
/// - Reproducción por streaming o descarga offline por isla / por pista.
class AudioguidesPage extends ConsumerStatefulWidget {
  const AudioguidesPage({super.key, this.initialIslandId});

  final String? initialIslandId;

  @override
  ConsumerState<AudioguidesPage> createState() => _AudioguidesPageState();
}

class _AudioguidesPageState extends ConsumerState<AudioguidesPage> {
  late String _selectedIsland = widget.initialIslandId ?? 'all';
  final TextEditingController _searchController = TextEditingController();
  String _searchText = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _showServerDialog(BuildContext context) async {
    final current = ref.read(audioBaseUrlProvider);
    final controller = TextEditingController(text: current);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Origen de audios M4A'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Por defecto usa el repositorio oficial en GitHub. Si quieres reproducir desde tu web en Coolify, escribe la URL acabada en /guias.',
              style: TextStyle(fontSize: 13.5),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: 'URL base',
                hintText: 'https://tu-dominio.com/guias',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              ref.read(audioBaseUrlProvider.notifier).setUrl(
                    AudioGuideRepository.defaultRemoteBaseUrl,
                  );
              Navigator.of(ctx).pop();
            },
            child: const Text('Restaurar'),
          ),
          FilledButton(
            onPressed: () {
              ref.read(audioBaseUrlProvider.notifier).setUrl(controller.text);
              Navigator.of(ctx).pop();
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repoAsync = ref.watch(audioGuideRepositoryProvider);
    final downloads = ref.watch(audioDownloadsProvider);
    final playback = ref.watch(audioPlayerProvider);
    final egeo = context.egeo;
    final theme = Theme.of(context);

    return Scaffold(
      drawer: const EgeoDrawer(),
      appBar: AppBar(
        title: const Text('Audioguías Offline'),
        actions: [
          if (!(repoAsync.value?.allAudiosBundled ?? false))
            IconButton(
              tooltip: 'Configurar servidor de audios',
              icon: const Icon(Icons.settings_rounded),
              onPressed: () => _showServerDialog(context),
            ),
        ],
      ),
      body: repoAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Error al cargar catálogos de audioguías:\n$err'),
          ),
        ),
        data: (repo) {
          final normSearch = AudioGuideRepository.normalizeSearch(_searchText);
          final visibleCatalogs = repo.catalogs.where((cat) {
            if (_selectedIsland == 'all') return true;
            if (_selectedIsland == 'paros') {
              return cat.islandId == 'paros' || cat.islandId == 'antiparos';
            }
            return cat.islandId == _selectedIsland;
          }).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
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
                        Icon(Icons.headphones_rounded, color: Color(0xFFFCD34D), size: 22),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'AUDIOGUÍAS EN ESPAÑOL',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.7,
                              color: Color(0xFFFCD34D),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${repo.allTracks.length} pistas · ${repo.formattedTotalMinutes}',
                      style: const TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      repo.allAudiosBundled
                          ? 'Todos los audios (${repo.formattedTotalSizeMb}) y guiones están incluidos dentro de la app. Funcionan 100 % offline en modo avión.'
                          : 'Todos los guiones están disponibles 100 % offline. Descarga cada isla (${repo.formattedTotalSizeMb} en total) para escucharlas sin cobertura.',
                      style: const TextStyle(fontSize: 13.5, color: Color(0xFFE2E8F0), height: 1.38),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        SeniorBadge(
                          label: repo.allAudiosBundled
                              ? '100 % offline en la app'
                              : '${downloads.downloadedIds.length}/${repo.allTracks.length} offline',
                          variant: SeniorBadgeVariant.seniorDiscount,
                          compact: true,
                        ),
                        if (!repo.allAudiosBundled && downloads.localBytes > 0)
                          SeniorBadge(
                            label: downloads.formattedLocalMb,
                            variant: SeniorBadgeVariant.info,
                            compact: true,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              if (downloads.lastError != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: egeo.coralBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: egeo.coral),
                  ),
                  child: Text(downloads.lastError!, style: TextStyle(color: egeo.coral, fontSize: 13)),
                ),
                const SizedBox(height: 12),
              ],

              // Buscador rápido
              TextField(
                controller: _searchController,
                onChanged: (v) => setState(() => _searchText = v),
                decoration: InputDecoration(
                  hintText: 'Buscar isla o monumento…',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchText.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchText = '');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: egeo.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(EgeoMetrics.radiusMd),
                    borderSide: BorderSide(color: egeo.surfaceBorder),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Chips filtro de islas
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text('Todas (${repo.allTracks.length})'),
                        selected: _selectedIsland == 'all',
                        onSelected: (_) => setState(() => _selectedIsland = 'all'),
                      ),
                    ),
                    for (final cat in repo.catalogs)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(cat.islandName.replaceAll(' (UNESCO)', '')),
                          selected: _selectedIsland == cat.islandId,
                          onSelected: (_) => setState(() => _selectedIsland = cat.islandId),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Secciones por isla
              for (final cat in visibleCatalogs) ...[
                Builder(
                  builder: (context) {
                    final filteredTracks = cat.tracks.where((t) {
                      if (normSearch.isEmpty) return true;
                      return AudioGuideRepository.normalizeSearch(t.title).contains(normSearch) ||
                          AudioGuideRepository.normalizeSearch(cat.islandName).contains(normSearch);
                    }).toList();
                    if (filteredTracks.isEmpty) return const SizedBox.shrink();

                    final islandBundled = cat.tracks.every(repo.isAudioBundled);
                    final downloadedCount = cat.tracks
                        .where((t) => repo.isAudioBundled(t) || downloads.isDownloaded(t.trackId))
                        .length;
                    final allDownloaded = downloadedCount == cat.tracks.length;
                    final progress = downloads.islandProgress[cat.islandId];

                    return Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: egeo.surface,
                        borderRadius: BorderRadius.circular(EgeoMetrics.radiusLg),
                        border: Border.all(color: egeo.surfaceBorder, width: egeo.borderWidth),
                        boxShadow: egeo.cardShadow,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      cat.islandName,
                                      style: theme.textTheme.titleLarge,
                                    ),
                                    Text(
                                      '${cat.tracks.length} pistas · ${cat.formattedMinutes} · ${cat.formattedSizeMb}',
                                      style: theme.textTheme.bodySmall?.copyWith(color: egeo.textMuted),
                                    ),
                                  ],
                                ),
                              ),
                              if (islandBundled)
                                const SeniorBadge(
                                  label: 'Offline',
                                  variant: SeniorBadgeVariant.seniorDiscount,
                                  icon: Icons.offline_pin_rounded,
                                  compact: true,
                                )
                              else if (progress != null)
                                SizedBox(
                                  width: 28,
                                  height: 28,
                                  child: CircularProgressIndicator(value: progress, strokeWidth: 3),
                                )
                              else if (allDownloaded)
                                IconButton(
                                  tooltip: 'Borrar audios offline de ${cat.islandName}',
                                  icon: Icon(Icons.offline_pin_rounded, color: egeo.senior, size: 28),
                                  onPressed: () => ref.read(audioDownloadsProvider.notifier).deleteIsland(cat),
                                )
                              else
                                TextButton.icon(
                                  onPressed: () => ref.read(audioDownloadsProvider.notifier).downloadIsland(cat),
                                  icon: const Icon(Icons.download_for_offline_outlined, size: 20),
                                  label: const Text('Bajar'),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          for (final tr in filteredTracks)
                            _TrackRow(
                              track: tr,
                              isCurrent: playback.currentTrack?.trackId == tr.trackId,
                              isPlaying: playback.currentTrack?.trackId == tr.trackId && playback.isPlaying,
                              isBundled: repo.isAudioBundled(tr),
                              isDownloaded: downloads.isDownloaded(tr.trackId),
                              isDownloading: downloads.isDownloading(tr.trackId),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _TrackRow extends ConsumerWidget {
  const _TrackRow({
    required this.track,
    required this.isCurrent,
    required this.isPlaying,
    required this.isBundled,
    required this.isDownloaded,
    required this.isDownloading,
  });

  final AudioTrack track;
  final bool isCurrent;
  final bool isPlaying;
  final bool isBundled;
  final bool isDownloaded;
  final bool isDownloading;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final egeo = context.egeo;
    final theme = Theme.of(context);
    final player = ref.read(audioPlayerProvider.notifier);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: track.isHistory
            ? egeo.accent.withValues(alpha: egeo.isDark ? 0.18 : 0.08)
            : egeo.surfaceSubtle,
        borderRadius: BorderRadius.circular(EgeoMetrics.radiusMd),
        border: Border.all(
          color: isCurrent ? egeo.accent : egeo.surfaceBorder,
          width: isCurrent ? 1.8 : 0.9,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          InkWell(
            onTap: () => player.toggleOrPlayTrack(track),
            borderRadius: BorderRadius.circular(99),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isPlaying ? egeo.gold : egeo.accent,
                shape: BoxShape.circle,
              ),
              child: Icon(
                isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                color: Colors.white,
                size: 26,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    SeniorBadge(
                      label: track.isHistory ? 'Historia' : (track.part != null ? 'Parte ${track.part}' : 'Monumento'),
                      variant: track.isHistory ? SeniorBadgeVariant.recommended : SeniorBadgeVariant.info,
                      compact: true,
                    ),
                    if (isBundled || isDownloaded)
                      const SeniorBadge(
                        label: 'Offline',
                        variant: SeniorBadgeVariant.seniorDiscount,
                        compact: true,
                      ),
                    if (track.dayNumbers.isNotEmpty)
                      InkWell(
                        onTap: () => context.push('/days/${track.dayNumbers.first}'),
                        child: SeniorBadge(
                          label: 'Día ${track.dayNumbers.first}',
                          compact: true,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  track.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(height: 1.25),
                ),
                const SizedBox(height: 2),
                Text(
                  '${track.formattedDuration} · ${track.formattedSizeMb}',
                  style: theme.textTheme.bodySmall?.copyWith(color: egeo.textMuted),
                ),
              ],
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Leer guion offline',
                onPressed: () => showAudioScriptSheet(context, track),
                icon: Icon(Icons.article_outlined, color: egeo.accent, size: 22),
              ),
              if (!isBundled && isDownloading)
                const Padding(
                  padding: EdgeInsets.all(8),
                  child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                )
              else if (!isBundled && !isDownloaded)
                IconButton(
                  tooltip: 'Descargar offline',
                  onPressed: () => ref.read(audioDownloadsProvider.notifier).downloadTrack(track),
                  icon: Icon(Icons.download_rounded, color: egeo.textMuted, size: 21),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
