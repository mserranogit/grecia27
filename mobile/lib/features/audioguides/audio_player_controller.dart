import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/models/audio_guide.dart';
import '../../data/repositories/audio_guide_repository.dart';

const String _kAudioBaseUrlKey = 'egeo_audio_base_url';
const List<double> kAudioSpeeds = <double>[0.9, 1.0, 1.15, 1.25];

/// Repositorio de los 9 catálogos y 61 guiones empaquetados offline.
final audioGuideRepositoryProvider = FutureProvider<AudioGuideRepository>((ref) {
  return AudioGuideRepository.loadFromAssets();
});

/// URL base remota para streaming y descarga offline (editable a dominio Coolify propio).
class AudioBaseUrlNotifier extends Notifier<String> {
  @override
  String build() {
    _loadSaved();
    return AudioGuideRepository.defaultRemoteBaseUrl;
  }

  Future<void> _loadSaved() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_kAudioBaseUrlKey);
      if (saved != null && saved.trim().isNotEmpty) {
        state = _normalize(saved);
      }
    } catch (_) {}
  }

  Future<void> setUrl(String url) async {
    final cleaned = url.trim().isEmpty
        ? AudioGuideRepository.defaultRemoteBaseUrl
        : _normalize(url);
    state = cleaned;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kAudioBaseUrlKey, cleaned);
    } catch (_) {}
  }

  String _normalize(String url) {
    var trimmed = url.trim();
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }
}

final audioBaseUrlProvider =
    NotifierProvider<AudioBaseUrlNotifier, String>(AudioBaseUrlNotifier.new);

/// Estado de archivos descargados localmente para escucha 100 % offline.
class AudioDownloadsState {
  const AudioDownloadsState({
    this.downloadedIds = const <String>{},
    this.activeDownloads = const <String>{},
    this.islandProgress = const <String, double>{},
    this.localBytes = 0,
    this.baseDirPath,
    this.lastError,
  });

  final Set<String> downloadedIds;
  final Set<String> activeDownloads;
  final Map<String, double> islandProgress;
  final int localBytes;
  final String? baseDirPath;
  final String? lastError;

  bool isDownloaded(String trackId) => downloadedIds.contains(trackId);
  bool isDownloading(String trackId) => activeDownloads.contains(trackId);

  String get formattedLocalMb =>
      '${(localBytes / 1024 / 1024).toStringAsFixed(1).replaceAll('.', ',')} MB';

  AudioDownloadsState copyWith({
    Set<String>? downloadedIds,
    Set<String>? activeDownloads,
    Map<String, double>? islandProgress,
    int? localBytes,
    String? baseDirPath,
    String? lastError,
    bool clearError = false,
  }) {
    return AudioDownloadsState(
      downloadedIds: downloadedIds ?? this.downloadedIds,
      activeDownloads: activeDownloads ?? this.activeDownloads,
      islandProgress: islandProgress ?? this.islandProgress,
      localBytes: localBytes ?? this.localBytes,
      baseDirPath: baseDirPath ?? this.baseDirPath,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }
}

class AudioDownloadsNotifier extends Notifier<AudioDownloadsState> {
  @override
  AudioDownloadsState build() {
    Future.microtask(refresh);
    return const AudioDownloadsState();
  }

  Future<Directory?> _getAudioRootDir() async {
    try {
      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory('${docs.path}${Platform.pathSeparator}guias');
      if (!dir.existsSync()) {
        dir.createSync(recursive: true);
      }
      return dir;
    } catch (_) {
      return null;
    }
  }

  Future<File?> localFileFor(AudioTrack track) async {
    final root = await _getAudioRootDir();
    if (root == null) return null;
    final rel = track.relativeFromGuias.replaceAll('/', Platform.pathSeparator);
    return File('${root.path}${Platform.pathSeparator}$rel');
  }

  Future<void> refresh() async {
    final root = await _getAudioRootDir();
    if (root == null) return;
    final repo = await ref.read(audioGuideRepositoryProvider.future);
    final ids = <String>{};
    var bytes = 0;

    for (final track in repo.allTracks) {
      final rel = track.relativeFromGuias.replaceAll('/', Platform.pathSeparator);
      final file = File('${root.path}${Platform.pathSeparator}$rel');
      if (file.existsSync()) {
        final len = file.lengthSync();
        if (len > 0) {
          ids.add(track.trackId);
          bytes += len;
        }
      }
    }

    state = state.copyWith(
      downloadedIds: ids,
      localBytes: bytes,
      baseDirPath: root.path,
      clearError: true,
    );
  }

  Future<bool> downloadTrack(AudioTrack track) async {
    if (state.isDownloading(track.trackId)) return false;
    final baseUrl = ref.read(audioBaseUrlProvider);
    final url = '$baseUrl/${track.relativeFromGuias}';
    final file = await localFileFor(track);
    if (file == null) return false;

    state = state.copyWith(
      activeDownloads: {...state.activeDownloads, track.trackId},
      clearError: true,
    );

    try {
      final resp = await http.get(Uri.parse(url));
      if (resp.statusCode != 200 || resp.bodyBytes.isEmpty) {
        throw HttpException('HTTP ${resp.statusCode} al descargar ${track.audioFile}');
      }
      if (!file.parent.existsSync()) {
        file.parent.createSync(recursive: true);
      }
      final tmp = File('${file.path}.part');
      await tmp.writeAsBytes(resp.bodyBytes, flush: true);
      if (file.existsSync()) file.deleteSync();
      tmp.renameSync(file.path);

      final updated = Set<String>.from(state.downloadedIds)..add(track.trackId);
      final stillDownloading = Set<String>.from(state.activeDownloads)..remove(track.trackId);
      state = state.copyWith(
        downloadedIds: updated,
        activeDownloads: stillDownloading,
        localBytes: state.localBytes + resp.bodyBytes.length,
      );
      return true;
    } catch (e) {
      final stillDownloading = Set<String>.from(state.activeDownloads)..remove(track.trackId);
      state = state.copyWith(
        activeDownloads: stillDownloading,
        lastError: 'No se pudo descargar "${track.title}". Revisa conexión o URL.',
      );
      return false;
    }
  }

  Future<void> downloadIsland(AudioIslandCatalog catalog) async {
    final pending = catalog.tracks.where((t) => !state.isDownloaded(t.trackId)).toList();
    if (pending.isEmpty) return;

    var done = 0;
    state = state.copyWith(
      islandProgress: {...state.islandProgress, catalog.islandId: 0.01},
      clearError: true,
    );

    for (final track in pending) {
      await downloadTrack(track);
      done++;
      state = state.copyWith(
        islandProgress: {
          ...state.islandProgress,
          catalog.islandId: done / pending.length,
        },
      );
    }

    final prog = Map<String, double>.from(state.islandProgress)..remove(catalog.islandId);
    state = state.copyWith(islandProgress: prog);
  }

  Future<void> deleteTrack(AudioTrack track) async {
    final file = await localFileFor(track);
    if (file != null && file.existsSync()) {
      file.deleteSync();
    }
    await refresh();
  }

  Future<void> deleteIsland(AudioIslandCatalog catalog) async {
    for (final track in catalog.tracks) {
      final file = await localFileFor(track);
      if (file != null && file.existsSync()) {
        file.deleteSync();
      }
    }
    await refresh();
  }
}

final audioDownloadsProvider =
    NotifierProvider<AudioDownloadsNotifier, AudioDownloadsState>(
  AudioDownloadsNotifier.new,
);

/// Estado reactivo del reproductor global de audioguías.
class AudioPlaybackState {
  const AudioPlaybackState({
    this.currentTrack,
    this.isPlaying = false,
    this.isLoading = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.speed = 1.0,
    this.isOfflineSource = false,
    this.errorMessage,
  });

  final AudioTrack? currentTrack;
  final bool isPlaying;
  final bool isLoading;
  final Duration position;
  final Duration duration;
  final double speed;
  final bool isOfflineSource;
  final String? errorMessage;

  bool get hasTrack => currentTrack != null;

  double get progress {
    if (duration.inMilliseconds <= 0) return 0.0;
    return (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);
  }

  static String formatDuration(Duration d) {
    final total = d.inSeconds.clamp(0, 86400);
    final m = total ~/ 60;
    final s = total % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  AudioPlaybackState copyWith({
    AudioTrack? currentTrack,
    bool clearTrack = false,
    bool? isPlaying,
    bool? isLoading,
    Duration? position,
    Duration? duration,
    double? speed,
    bool? isOfflineSource,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AudioPlaybackState(
      currentTrack: clearTrack ? null : (currentTrack ?? this.currentTrack),
      isPlaying: isPlaying ?? this.isPlaying,
      isLoading: isLoading ?? this.isLoading,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      speed: speed ?? this.speed,
      isOfflineSource: isOfflineSource ?? this.isOfflineSource,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class AudioPlayerNotifier extends Notifier<AudioPlaybackState> {
  AudioPlayer? _player;
  final List<StreamSubscription<dynamic>> _subs = <StreamSubscription<dynamic>>[];

  @override
  AudioPlaybackState build() {
    ref.onDispose(() {
      for (final s in _subs) {
        s.cancel();
      }
      _subs.clear();
      _player?.dispose();
      _player = null;
    });
    return const AudioPlaybackState();
  }

  AudioPlayer _ensurePlayer() {
    if (_player != null) return _player!;
    final p = AudioPlayer();
    _subs.add(
      p.playerStateStream.listen((ps) {
        final playing = ps.playing && ps.processingState != ProcessingState.completed;
        final loading = ps.processingState == ProcessingState.loading ||
            ps.processingState == ProcessingState.buffering;
        state = state.copyWith(isPlaying: playing, isLoading: loading);
        if (ps.processingState == ProcessingState.completed) {
          unawaited(playNext(sameIslandOnly: true));
        }
      }),
    );
    _subs.add(
      p.positionStream.listen((pos) {
        state = state.copyWith(position: pos);
      }),
    );
    _subs.add(
      p.durationStream.listen((dur) {
        if (dur != null) {
          state = state.copyWith(duration: dur);
        }
      }),
    );
    _player = p;
    return p;
  }

  Future<void> toggleOrPlayTrack(AudioTrack track) async {
    if (state.currentTrack?.trackId == track.trackId) {
      await togglePlayPause();
      return;
    }

    state = state.copyWith(
      currentTrack: track,
      isLoading: true,
      position: Duration.zero,
      duration: Duration(milliseconds: (track.durationSeconds * 1000).round()),
      clearError: true,
    );

    try {
      final player = _ensurePlayer();
      final repo = await ref.read(audioGuideRepositoryProvider.future);

      if (repo.isAudioBundled(track)) {
        // Prioridad 1: audio M4A empaquetado directamente dentro del APK (100 % offline).
        await player.setAsset(track.audioAssetPath);
        state = state.copyWith(isOfflineSource: true);
      } else {
        final downloads = ref.read(audioDownloadsProvider.notifier);
        final localFile = await downloads.localFileFor(track);
        final hasLocal = localFile != null && localFile.existsSync() && localFile.lengthSync() > 0;

        if (hasLocal) {
          await player.setFilePath(localFile.path);
          state = state.copyWith(isOfflineSource: true);
        } else {
          final baseUrl = ref.read(audioBaseUrlProvider);
          final remoteUrl = '$baseUrl/${track.relativeFromGuias}';
          await player.setUrl(remoteUrl);
          state = state.copyWith(isOfflineSource: false);
        }
      }

      await player.setSpeed(state.speed);
      await player.play();
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        isPlaying: false,
        errorMessage: 'No se pudo reproducir el audio en este dispositivo.',
      );
    }
  }

  Future<void> togglePlayPause() async {
    final player = _player;
    if (player == null || state.currentTrack == null) return;
    if (player.playing) {
      await player.pause();
    } else {
      await player.play();
    }
  }

  Future<void> seek(Duration position) async {
    final player = _player;
    if (player == null) return;
    await player.seek(position);
  }

  Future<void> seekBy(Duration delta) async {
    final targetMs = (state.position.inMilliseconds + delta.inMilliseconds)
        .clamp(0, state.duration.inMilliseconds > 0 ? state.duration.inMilliseconds : 86400000);
    await seek(Duration(milliseconds: targetMs));
  }

  Future<void> cycleSpeed() async {
    final idx = kAudioSpeeds.indexWhere((s) => (s - state.speed).abs() < 0.01);
    final next = kAudioSpeeds[(idx + 1) % kAudioSpeeds.length];
    state = state.copyWith(speed: next);
    await _player?.setSpeed(next);
  }

  Future<void> playNext({bool sameIslandOnly = false}) async {
    final current = state.currentTrack;
    if (current == null) return;
    final repo = await ref.read(audioGuideRepositoryProvider.future);
    final idx = repo.indexOfTrack(current.trackId);
    if (idx < 0 || idx >= repo.allTracks.length - 1) return;
    final next = repo.allTracks[idx + 1];
    if (sameIslandOnly && next.islandId != current.islandId) return;
    await toggleOrPlayTrack(next);
  }

  Future<void> playPrev() async {
    final current = state.currentTrack;
    if (current == null) return;
    if (state.position.inSeconds > 4) {
      await seek(Duration.zero);
      return;
    }
    final repo = await ref.read(audioGuideRepositoryProvider.future);
    final idx = repo.indexOfTrack(current.trackId);
    if (idx <= 0) {
      await seek(Duration.zero);
      return;
    }
    await toggleOrPlayTrack(repo.allTracks[idx - 1]);
  }

  Future<void> stopAndClose() async {
    await _player?.stop();
    state = const AudioPlaybackState();
  }
}

final audioPlayerProvider =
    NotifierProvider<AudioPlayerNotifier, AudioPlaybackState>(
  AudioPlayerNotifier.new,
);
