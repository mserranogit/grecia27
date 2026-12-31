import 'dart:convert';

import 'package:flutter/services.dart' show AssetManifest, rootBundle;

import '../models/audio_guide.dart';

/// Repositorio offline de catálogos, guiones y audios M4A empaquetados (9 islas, 61 pistas).
class AudioGuideRepository {
  AudioGuideRepository._(
    this.catalogs, {
    required this.bundledAudioPaths,
  }) {
    for (final cat in catalogs) {
      _byIsland[cat.islandId] = cat.tracks;
      for (final t in cat.tracks) {
        allTracks.add(t);
        _byId[t.trackId] = t;
        final mid = t.monumentId;
        if (mid != null && mid.isNotEmpty) {
          _byMonument.putIfAbsent(mid, () => <AudioTrack>[]).add(t);
        }
        for (final d in t.dayNumbers) {
          _byDay.putIfAbsent(d, () => <AudioTrack>[]).add(t);
        }
      }
    }
  }

  static const List<String> islandOrder = <String>[
    'mykonos',
    'delos',
    'syros',
    'paros',
    'antiparos',
    'naxos',
    'koufonisia',
    'milos',
    'kimolos',
  ];

  /// URL base por defecto (funciona al instante; el usuario puede cambiarla a su servidor Coolify).
  static const String defaultRemoteBaseUrl =
      'https://raw.githubusercontent.com/mserranogit/grecia27/main/guias';

  final List<AudioIslandCatalog> catalogs;
  final Set<String> bundledAudioPaths;
  final List<AudioTrack> allTracks = <AudioTrack>[];
  final Map<String, AudioTrack> _byId = <String, AudioTrack>{};
  final Map<String, List<AudioTrack>> _byIsland = <String, List<AudioTrack>>{};
  final Map<String, List<AudioTrack>> _byMonument = <String, List<AudioTrack>>{};
  final Map<int, List<AudioTrack>> _byDay = <int, List<AudioTrack>>{};

  double get totalDurationSeconds =>
      allTracks.fold<double>(0.0, (acc, t) => acc + t.durationSeconds);

  int get totalSizeBytes =>
      allTracks.fold<int>(0, (acc, t) => acc + t.sizeBytes);

  String get formattedTotalMinutes =>
      '${(totalDurationSeconds / 60.0).toStringAsFixed(1).replaceAll('.', ',')} min';

  String get formattedTotalSizeMb =>
      '${(totalSizeBytes / 1024 / 1024).toStringAsFixed(1).replaceAll('.', ',')} MB';

  AudioTrack? getTrack(String trackId) => _byId[trackId];

  List<AudioTrack> tracksForIsland(String islandId) {
    if (islandId == 'paros') {
      return <AudioTrack>[
        ...?_byIsland['paros'],
        ...?_byIsland['antiparos'],
      ];
    }
    return _byIsland[islandId] ?? const <AudioTrack>[];
  }

  List<AudioTrack> exactTracksForIsland(String islandId) =>
      _byIsland[islandId] ?? const <AudioTrack>[];

  List<AudioTrack> historyTracksForIsland(String islandId) {
    final ids = islandId == 'paros' ? const ['paros', 'antiparos'] : [islandId];
    return <AudioTrack>[
      for (final id in ids)
        ...(_byIsland[id] ?? const <AudioTrack>[]).where((t) => t.isHistory),
    ];
  }

  List<AudioTrack> tracksForMonument(String monumentId) =>
      _byMonument[monumentId] ?? const <AudioTrack>[];

  List<AudioTrack> tracksForDay(int dayNumber) =>
      _byDay[dayNumber] ?? const <AudioTrack>[];

  int indexOfTrack(String trackId) =>
      allTracks.indexWhere((t) => t.trackId == trackId);

  bool isAudioBundled(AudioTrack track) =>
      bundledAudioPaths.contains(track.audioAssetPath);

  int get bundledCount => allTracks.where(isAudioBundled).length;

  bool get allAudiosBundled =>
      allTracks.isNotEmpty && bundledCount == allTracks.length;

  /// Extrae limpiamente la sección hablada de un guion Markdown empaquetado.
  static String extractNarrationFromMarkdown(String raw) {
    const marker = '## Guion de narración';
    var content = raw;
    if (content.contains(marker)) {
      content = content.split(marker)[1];
    }
    final splitParts = content.split(RegExp(r'\r?\n---\s*\r?\n|\r?\n##\s+'));
    content = splitParts.first.trim();
    content = content
        .replaceAllMapped(RegExp(r'\*\*([^*]+)\*\*'), (m) => m.group(1) ?? '')
        .replaceAllMapped(RegExp(r'\*([^*]+)\*'), (m) => m.group(1) ?? '')
        .replaceAllMapped(RegExp(r'`([^`]+)`'), (m) => m.group(1) ?? '')
        .trim();
    return content;
  }

  Future<String> loadScriptText(AudioTrack track) async {
    final raw = await rootBundle.loadString(track.scriptAssetPath);
    return extractNarrationFromMarkdown(raw);
  }

  static Future<AudioGuideRepository> loadFromAssets() async {
    final catalogs = <AudioIslandCatalog>[];
    for (final id in islandOrder) {
      final raw = await rootBundle.loadString('assets/guias/catalogo_$id.json');
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      catalogs.add(AudioIslandCatalog.fromJson(decoded));
    }

    final bundled = <String>{};
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      for (final asset in manifest.listAssets()) {
        if (asset.startsWith('assets/guias/') &&
            (asset.endsWith('.m4a') || asset.endsWith('.mp3'))) {
          bundled.add(asset);
        }
      }
    } catch (_) {
      // Si el manifest no está disponible en algún entorno aislado, se asume vacío.
    }

    return AudioGuideRepository._(catalogs, bundledAudioPaths: bundled);
  }

  static String normalizeSearch(String input) {
    return input
        .toLowerCase()
        .replaceAll(RegExp(r'[áàäâ]'), 'a')
        .replaceAll(RegExp(r'[éèëê]'), 'e')
        .replaceAll(RegExp(r'[íìïî]'), 'i')
        .replaceAll(RegExp(r'[óòöô]'), 'o')
        .replaceAll(RegExp(r'[úùüû]'), 'u')
        .replaceAll('ñ', 'n');
  }
}
