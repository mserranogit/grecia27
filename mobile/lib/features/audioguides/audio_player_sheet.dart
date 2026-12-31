import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/egeo_tokens.dart';
import '../../core/widgets/egeo_widgets.dart';
import '../../data/models/audio_guide.dart';
import 'audio_player_controller.dart';

/// Abre la hoja modal del reproductor completo (controles + guion offline).
Future<void> showAudioPlayerSheet(BuildContext context, {bool startOnScript = false}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _AudioPlayerSheet(startOnScript: startOnScript),
  );
}

/// Abre directamente el lector offline del guion de una pista concreta.
Future<void> showAudioScriptSheet(BuildContext context, AudioTrack track) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _ScriptOnlySheet(track: track),
  );
}

class _AudioPlayerSheet extends ConsumerStatefulWidget {
  const _AudioPlayerSheet({required this.startOnScript});

  final bool startOnScript;

  @override
  ConsumerState<_AudioPlayerSheet> createState() => _AudioPlayerSheetState();
}

class _AudioPlayerSheetState extends ConsumerState<_AudioPlayerSheet> {
  late bool _showScript = widget.startOnScript;

  @override
  Widget build(BuildContext context) {
    final playback = ref.watch(audioPlayerProvider);
    final downloads = ref.watch(audioDownloadsProvider);
    final track = playback.currentTrack;
    final egeo = context.egeo;
    final theme = Theme.of(context);

    if (track == null) {
      return const SizedBox.shrink();
    }

    final notifier = ref.read(audioPlayerProvider.notifier);
    final dlNotifier = ref.read(audioDownloadsProvider.notifier);
    final isBundled = ref.watch(audioGuideRepositoryProvider).value?.isAudioBundled(track) ?? false;
    final isDownloaded = isBundled || downloads.isDownloaded(track.trackId);
    final isDownloading = downloads.isDownloading(track.trackId);

    return DraggableScrollableSheet(
      initialChildSize: 0.86,
      minChildSize: 0.55,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: egeo.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: egeo.surfaceBorder,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment(value: false, icon: Icon(Icons.headphones_rounded), label: Text('Reproductor')),
                          ButtonSegment(value: true, icon: Icon(Icons.article_rounded), label: Text('Guion')),
                        ],
                        selected: {_showScript},
                        onSelectionChanged: (s) => setState(() => _showScript = s.first),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Cerrar',
                      icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 30),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _showScript
                    ? _ScriptBody(track: track, scrollController: scrollController)
                    : ListView(
                        controller: scrollController,
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                        children: [
                          Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [egeo.brandGradientStart, egeo.brandGradientEnd],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: Column(
                              children: [
                                Container(
                                  width: 72,
                                  height: 72,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.16),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.headphones_rounded, size: 38, color: Colors.white),
                                ),
                                const SizedBox(height: 14),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  alignment: WrapAlignment.center,
                                  children: [
                                    SeniorBadge(label: track.islandName, compact: true),
                                    SeniorBadge(
                                      label: track.isHistory ? 'Historia general' : 'Monumento',
                                      variant: SeniorBadgeVariant.info,
                                      compact: true,
                                    ),
                                    if (isDownloaded)
                                      const SeniorBadge(
                                        label: 'Offline listo',
                                        variant: SeniorBadgeVariant.seniorDiscount,
                                        compact: true,
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  track.title,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    height: 1.25,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 22),

                          if (playback.errorMessage != null) ...[
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: egeo.coralBg,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: egeo.coral),
                              ),
                              child: Text(
                                playback.errorMessage!,
                                style: TextStyle(color: egeo.coral, fontWeight: FontWeight.w600),
                              ),
                            ),
                            const SizedBox(height: 14),
                          ],

                          // Barra de progreso
                          Slider(
                            value: playback.progress,
                            onChanged: (val) {
                              final targetMs = (val * playback.duration.inMilliseconds).round();
                              notifier.seek(Duration(milliseconds: targetMs));
                            },
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  AudioPlaybackState.formatDuration(playback.position),
                                  style: theme.textTheme.bodySmall,
                                ),
                                Text(
                                  playback.duration.inSeconds > 0
                                      ? AudioPlaybackState.formatDuration(playback.duration)
                                      : track.formattedDuration,
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),

                          // Controles grandes táctiles
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              IconButton(
                                tooltip: 'Pista anterior',
                                iconSize: 32,
                                onPressed: notifier.playPrev,
                                icon: const Icon(Icons.skip_previous_rounded),
                              ),
                              IconButton(
                                tooltip: 'Retroceder 15 s',
                                iconSize: 32,
                                onPressed: () => notifier.seekBy(const Duration(seconds: -15)),
                                icon: const Icon(Icons.replay_10_rounded),
                              ),
                              SizedBox(
                                width: 70,
                                height: 70,
                                child: FilledButton(
                                  onPressed: notifier.togglePlayPause,
                                  style: FilledButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                    shape: const CircleBorder(),
                                    backgroundColor: egeo.accent,
                                  ),
                                  child: Icon(
                                    playback.isPlaying
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                    size: 40,
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Avanzar 15 s',
                                iconSize: 32,
                                onPressed: () => notifier.seekBy(const Duration(seconds: 15)),
                                icon: const Icon(Icons.forward_10_rounded),
                              ),
                              IconButton(
                                tooltip: 'Pista siguiente',
                                iconSize: 32,
                                onPressed: () => notifier.playNext(),
                                icon: const Icon(Icons.skip_next_rounded),
                              ),
                            ],
                          ),
                          const SizedBox(height: 22),

                          // Velocidad y descarga offline
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            alignment: WrapAlignment.center,
                            children: [
                              OutlinedButton.icon(
                                onPressed: notifier.cycleSpeed,
                                icon: const Icon(Icons.speed_rounded),
                                label: Text('Velocidad ${playback.speed}×'),
                                style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
                              ),
                              if (isBundled)
                                Chip(
                                  avatar: Icon(Icons.offline_pin_rounded, color: egeo.senior, size: 20),
                                  label: Text('Incluido offline (${track.formattedSizeMb})'),
                                )
                              else if (isDownloading)
                                OutlinedButton.icon(
                                  onPressed: null,
                                  icon: const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  ),
                                  label: const Text('Descargando…'),
                                )
                              else if (isDownloaded)
                                OutlinedButton.icon(
                                  onPressed: () => dlNotifier.deleteTrack(track),
                                  icon: Icon(Icons.offline_pin_rounded, color: egeo.senior),
                                  label: Text('Offline (${track.formattedSizeMb})'),
                                  style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
                                )
                              else
                                OutlinedButton.icon(
                                  onPressed: () => dlNotifier.downloadTrack(track),
                                  icon: const Icon(Icons.download_for_offline_outlined),
                                  label: Text('Guardar offline (${track.formattedSizeMb})'),
                                  style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
                                ),
                            ],
                          ),
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ScriptOnlySheet extends ConsumerWidget {
  const _ScriptOnlySheet({required this.track});

  final AudioTrack track;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final egeo = context.egeo;
    final theme = Theme.of(context);
    final player = ref.read(audioPlayerProvider.notifier);

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: egeo.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: egeo.surfaceBorder,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${track.islandName} · Guion offline',
                            style: theme.textTheme.labelMedium?.copyWith(color: egeo.accent),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            track.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Cerrar',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: egeo.surfaceBorder),
              Expanded(child: _ScriptBody(track: track, scrollController: scrollController)),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: PrimaryActionButton(
                    label: 'Escuchar audioguía (${track.formattedDuration})',
                    icon: Icons.headphones_rounded,
                    expanded: true,
                    onPressed: () {
                      Navigator.of(context).pop();
                      player.toggleOrPlayTrack(track);
                    },
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ScriptBody extends ConsumerWidget {
  const _ScriptBody({required this.track, required this.scrollController});

  final AudioTrack track;
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repoAsync = ref.watch(audioGuideRepositoryProvider);
    final egeo = context.egeo;

    return repoAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Error al cargar guion: $err')),
      data: (repo) => FutureBuilder<String>(
        future: repo.loadScriptText(track),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('No se pudo leer el guion: ${snapshot.error}'),
              ),
            );
          }
          final text = snapshot.data ?? '';
          final paragraphs = text.split(RegExp(r'\r?\n\s*\r?\n'));
          return ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
            children: [
              for (final p in paragraphs)
                if (p.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Text(
                      p.replaceAll(RegExp(r'\s+'), ' ').trim(),
                      style: TextStyle(
                        fontFamily: 'PlusJakartaSans',
                        fontSize: 16,
                        height: 1.65,
                        color: egeo.textMain,
                      ),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}
