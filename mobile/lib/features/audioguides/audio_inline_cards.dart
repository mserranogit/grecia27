import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/egeo_tokens.dart';
import '../../core/widgets/egeo_widgets.dart';
import '../../data/models/audio_guide.dart';
import 'audio_player_controller.dart';
import 'audio_player_sheet.dart';

/// Bloque de audioguía listo para usar dentro de `MonumentDetailPage`.
class MonumentAudioGuideBox extends ConsumerWidget {
  const MonumentAudioGuideBox({super.key, required this.monumentId});

  final String monumentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repoAsync = ref.watch(audioGuideRepositoryProvider);
    final playback = ref.watch(audioPlayerProvider);
    final downloads = ref.watch(audioDownloadsProvider);
    final egeo = context.egeo;
    final theme = Theme.of(context);

    return repoAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (repo) {
        final tracks = repo.tracksForMonument(monumentId);
        if (tracks.isEmpty) return const SizedBox.shrink();

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: egeo.surface,
            borderRadius: BorderRadius.circular(EgeoMetrics.radiusMd),
            border: Border.all(color: egeo.turquoise.withValues(alpha: 0.55), width: 1.3),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.headphones_rounded, color: egeo.turquoise, size: 24),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tracks.length > 1
                          ? 'Audioguías en español (${tracks.length} partes)'
                          : 'Audioguía en español',
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                  const SeniorBadge(
                    label: 'Guion offline',
                    variant: SeniorBadgeVariant.seniorDiscount,
                    compact: true,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              for (final tr in tracks) ...[
                _InlineTrackRow(
                  track: tr,
                  isPlaying: playback.currentTrack?.trackId == tr.trackId && playback.isPlaying,
                  isBundled: repo.isAudioBundled(tr),
                  isDownloaded: downloads.isDownloaded(tr.trackId),
                  isDownloading: downloads.isDownloading(tr.trackId),
                ),
                if (tr != tracks.last) const SizedBox(height: 8),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// Banner compacto de audioguías dentro de `IslandDetailPage`.
class IslandAudioGuideBanner extends ConsumerWidget {
  const IslandAudioGuideBanner({super.key, required this.islandId});

  final String islandId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repoAsync = ref.watch(audioGuideRepositoryProvider);
    final playback = ref.watch(audioPlayerProvider);
    final egeo = context.egeo;
    final theme = Theme.of(context);

    return repoAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (repo) {
        final tracks = repo.tracksForIsland(islandId);
        if (tracks.isEmpty) return const SizedBox.shrink();
        final histories = repo.historyTracksForIsland(islandId);
        final totalMin = tracks.fold<double>(0.0, (a, t) => a + t.durationSeconds) / 60.0;
        final label = islandId == 'paros' ? 'Paros y Antíparos' : tracks.first.islandName;

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: egeo.accent.withValues(alpha: egeo.isDark ? 0.16 : 0.08),
            borderRadius: BorderRadius.circular(EgeoMetrics.radiusMd),
            border: Border.all(color: egeo.accent.withValues(alpha: 0.35)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.headphones_rounded, color: egeo.accent, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Audioguías de $label',
                      style: theme.textTheme.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    '${tracks.length} · ${totalMin.toStringAsFixed(0)} min',
                    style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final h in histories)
                    PrimaryActionButton(
                      label: islandId == 'paros'
                          ? 'Historia ${h.islandName} (${h.formattedDuration})'
                          : 'Historia general (${h.formattedDuration})',
                      icon: playback.currentTrack?.trackId == h.trackId && playback.isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      onPressed: () => ref.read(audioPlayerProvider.notifier).toggleOrPlayTrack(h),
                    ),
                  OutlinedButton.icon(
                    onPressed: () => context.push('/audioguides?island=$islandId'),
                    icon: const Icon(Icons.library_music_rounded, size: 18),
                    label: const Text('Ver todas'),
                    style: OutlinedButton.styleFrom(minimumSize: const Size(48, 46)),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Franja compacta de pistas recomendadas para el día en `DayDetailPage`.
class DayAudioGuideStrip extends ConsumerWidget {
  const DayAudioGuideStrip({super.key, required this.dayNumber});

  final int dayNumber;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repoAsync = ref.watch(audioGuideRepositoryProvider);
    final playback = ref.watch(audioPlayerProvider);
    final egeo = context.egeo;
    final theme = Theme.of(context);

    return repoAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (repo) {
        final tracks = repo.tracksForDay(dayNumber);
        if (tracks.isEmpty) return const SizedBox.shrink();

        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: egeo.accent.withValues(alpha: egeo.isDark ? 0.16 : 0.08),
            borderRadius: BorderRadius.circular(EgeoMetrics.radiusMd),
            border: Border.all(color: egeo.accent.withValues(alpha: 0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.headphones_rounded, color: egeo.accent, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Audioguías del Día $dayNumber (${tracks.length})',
                      style: theme.textTheme.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.push('/audioguides'),
                    child: const Text('Todas'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final tr in tracks)
                    ActionChip(
                      avatar: Icon(
                        playback.currentTrack?.trackId == tr.trackId && playback.isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        size: 18,
                      ),
                      label: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 210),
                        child: Text(
                          tr.isHistory
                              ? 'Historia · ${tr.islandName}'
                              : tr.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      onPressed: () => ref.read(audioPlayerProvider.notifier).toggleOrPlayTrack(tr),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _InlineTrackRow extends ConsumerWidget {
  const _InlineTrackRow({
    required this.track,
    required this.isPlaying,
    required this.isBundled,
    required this.isDownloaded,
    required this.isDownloading,
  });

  final AudioTrack track;
  final bool isPlaying;
  final bool isBundled;
  final bool isDownloaded;
  final bool isDownloading;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final egeo = context.egeo;
    return Row(
      children: [
        Expanded(
          child: PrimaryActionButton(
            label: isPlaying
                ? 'Pausar (${track.formattedDuration})'
                : track.part != null
                    ? 'Escuchar parte ${track.part} (${track.formattedDuration})'
                    : 'Escuchar (${track.formattedDuration})',
            icon: isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
            onPressed: () => ref.read(audioPlayerProvider.notifier).toggleOrPlayTrack(track),
          ),
        ),
        const SizedBox(width: 6),
        IconButton.outlined(
          tooltip: 'Leer guion offline',
          onPressed: () => showAudioScriptSheet(context, track),
          icon: Icon(Icons.article_outlined, color: egeo.accent),
        ),
        if (isBundled || isDownloaded)
          Padding(
            padding: const EdgeInsets.all(6),
            child: Icon(Icons.offline_pin_rounded, color: egeo.senior, size: 22),
          )
        else if (isDownloading)
          const Padding(
            padding: EdgeInsets.all(8),
            child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
          )
        else
          IconButton.outlined(
            tooltip: 'Guardar offline (${track.formattedSizeMb})',
            onPressed: () => ref.read(audioDownloadsProvider.notifier).downloadTrack(track),
            icon: Icon(Icons.download_rounded, color: egeo.textMain),
          ),
      ],
    );
  }
}
