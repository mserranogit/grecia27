import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/egeo_tokens.dart';
import 'audio_player_controller.dart';
import 'audio_player_sheet.dart';

/// Barra persistente de reproducción colocada bajo el contenido principal
/// sin tapar nunca la Bottom Navigation Bar ni los botones táctiles.
class AudioMiniPlayer extends ConsumerWidget {
  const AudioMiniPlayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playback = ref.watch(audioPlayerProvider);
    final track = playback.currentTrack;
    if (track == null) return const SizedBox.shrink();

    final egeo = context.egeo;
    final notifier = ref.read(audioPlayerProvider.notifier);

    return Material(
      color: egeo.brandGradientStart,
      elevation: 10,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Barra fina de progreso
            LinearProgressIndicator(
              value: playback.isLoading ? null : playback.progress,
              minHeight: 3,
              backgroundColor: Colors.white24,
              valueColor: AlwaysStoppedAnimation<Color>(egeo.turquoise),
            ),
            InkWell(
              onTap: () => showAudioPlayerSheet(context),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: egeo.turquoise.withValues(alpha: 0.28),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.headphones_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            track.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            '${track.islandName} · ${AudioPlaybackState.formatDuration(playback.position)} / ${track.formattedDuration}'
                            '${playback.isOfflineSource ? ' · Offline' : ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFFD6E4F0),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: playback.isPlaying ? 'Pausar' : 'Reproducir',
                      onPressed: notifier.togglePlayPause,
                      icon: Icon(
                        playback.isPlaying
                            ? Icons.pause_circle_filled_rounded
                            : Icons.play_circle_filled_rounded,
                        color: Colors.white,
                        size: 34,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Siguiente pista',
                      onPressed: () => notifier.playNext(),
                      icon: const Icon(Icons.skip_next_rounded, color: Colors.white70, size: 24),
                    ),
                    IconButton(
                      tooltip: 'Cerrar reproductor',
                      onPressed: notifier.stopAndClose,
                      icon: const Icon(Icons.close_rounded, color: Colors.white70, size: 21),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
