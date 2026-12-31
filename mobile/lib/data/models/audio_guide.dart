/// Modelos inmutables para el módulo compartido de Audioguías (Fase 7).
library;

class AudioTrack {
  const AudioTrack({
    required this.trackId,
    required this.order,
    required this.type,
    required this.islandId,
    required this.islandName,
    required this.title,
    required this.scriptPath,
    required this.audioFile,
    required this.audioPath,
    required this.dayNumbers,
    required this.durationSeconds,
    required this.sizeBytes,
    this.monumentId,
    this.part,
    this.voice = 'es-ES-ElviraNeural',
    this.rate = '-5%',
    this.status = 'audio_ready',
  });

  final String trackId;
  final int order;
  final String type; // 'history' | 'monument'
  final String islandId;
  final String islandName;
  final String? monumentId;
  final String? part;
  final List<int> dayNumbers;
  final String title;
  final String scriptPath; // p.ej. "guias/mykonos/texto/00_historia_general_mykonos.md"
  final String audioFile;
  final String audioPath; // p.ej. "guias/mykonos/audio/mykonos_00_historia.m4a"
  final double durationSeconds;
  final int sizeBytes;
  final String voice;
  final String rate;
  final String status;

  bool get isHistory => type == 'history';

  /// Ruta del guion empaquetado en `mobile/assets/`.
  String get scriptAssetPath => 'assets/$scriptPath';

  /// Ruta del audio M4A empaquetado en `mobile/assets/` para reproducción 100 % offline.
  String get audioAssetPath => 'assets/$audioPath';

  /// Ruta relativa tras `guias/` para construir URLs remotas o rutas locales.
  String get relativeFromGuias =>
      audioPath.startsWith('guias/') ? audioPath.substring('guias/'.length) : audioPath;

  String get formattedDuration {
    final total = durationSeconds.round().clamp(0, 86400);
    final m = total ~/ 60;
    final s = total % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  String get formattedSizeMb => '${(sizeBytes / 1024 / 1024).toStringAsFixed(1).replaceAll('.', ',')} MB';

  factory AudioTrack.fromJson(
    Map<String, dynamic> json, {
    required String islandId,
    required String islandName,
  }) {
    final rawDays = (json['dayNumbers'] as List<dynamic>? ?? const []);
    final estMin = (json['estimatedMinutes'] as num?)?.toDouble() ?? 0.0;
    final durSec = (json['durationSeconds'] as num?)?.toDouble() ?? (estMin * 60.0);

    return AudioTrack(
      trackId: json['trackId'] as String? ?? '',
      order: (json['order'] as num?)?.toInt() ?? 0,
      type: json['type'] as String? ?? 'monument',
      islandId: islandId,
      islandName: islandName,
      monumentId: json['monumentId'] as String?,
      part: json['part'] as String?,
      dayNumbers: rawDays.map((e) => (e as num).toInt()).toList(growable: false),
      title: json['title'] as String? ?? '',
      scriptPath: json['scriptPath'] as String? ?? '',
      audioFile: json['audioFile'] as String? ?? '',
      audioPath: json['audioPath'] as String? ?? '',
      durationSeconds: durSec,
      sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
      voice: json['voice'] as String? ?? 'es-ES-ElviraNeural',
      rate: json['rate'] as String? ?? '-5%',
      status: json['status'] as String? ?? 'audio_ready',
    );
  }
}

class AudioIslandCatalog {
  const AudioIslandCatalog({
    required this.islandId,
    required this.islandName,
    required this.tracks,
    required this.totalDurationSeconds,
    required this.totalSizeBytes,
  });

  final String islandId;
  final String islandName;
  final List<AudioTrack> tracks;
  final double totalDurationSeconds;
  final int totalSizeBytes;

  double get totalMinutes => totalDurationSeconds / 60.0;
  String get formattedMinutes => '${totalMinutes.toStringAsFixed(1).replaceAll('.', ',')} min';
  String get formattedSizeMb => '${(totalSizeBytes / 1024 / 1024).toStringAsFixed(1).replaceAll('.', ',')} MB';

  factory AudioIslandCatalog.fromJson(Map<String, dynamic> json) {
    final islandId = json['islandId'] as String? ?? '';
    final islandName = json['islandName'] as String? ?? islandId;
    final rawTracks = (json['tracks'] as List<dynamic>? ?? const []);
    final tracks = rawTracks
        .map((e) => AudioTrack.fromJson(
              e as Map<String, dynamic>,
              islandId: islandId,
              islandName: islandName,
            ))
        .toList(growable: false);

    final totalSec = (json['totalDurationSeconds'] as num?)?.toDouble() ??
        tracks.fold<double>(0.0, (acc, t) => acc + t.durationSeconds);
    final totalBytes = (json['totalSizeBytes'] as num?)?.toInt() ??
        tracks.fold<int>(0, (acc, t) => acc + t.sizeBytes);

    return AudioIslandCatalog(
      islandId: islandId,
      islandName: islandName,
      tracks: tracks,
      totalDurationSeconds: totalSec,
      totalSizeBytes: totalBytes,
    );
  }
}
