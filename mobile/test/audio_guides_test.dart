import 'package:flutter_test/flutter_test.dart';
import 'package:grecia2027_mobile/data/repositories/audio_guide_repository.dart';
import 'package:grecia2027_mobile/data/repositories/trip_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AudioGuideRepository audioRepo;
  late TripRepository tripRepo;

  setUpAll(() async {
    audioRepo = await AudioGuideRepository.loadFromAssets();
    tripRepo = await TripRepository.loadFromAssets();
  });

  test('Carga los 9 catálogos y 61 pistas de audioguía', () {
    expect(audioRepo.catalogs.length, 9);
    expect(audioRepo.allTracks.length, 61);
    expect(audioRepo.allTracks.where((t) => t.isHistory).length, 9);
    expect(audioRepo.allAudiosBundled, isTrue);
  });

  test('Cubre el 100% de los 50 monumentos del itinerario v3.0', () {
    expect(tripRepo.allMonuments.length, 50);
    for (final m in tripRepo.allMonuments) {
      final tracks = audioRepo.tracksForMonument(m.id);
      expect(tracks, isNotEmpty, reason: 'Falta audioguía para ${m.id} (${m.name})');
    }
  });

  test('Paros incluye también las pistas y la historia de Antíparos', () {
    final parosTracks = audioRepo.tracksForIsland('paros');
    expect(parosTracks.length, 11);
    final histories = audioRepo.historyTracksForIsland('paros');
    expect(histories.length, 2);
  });

  test('Extrae guiones limpios sin sección de notas prácticas', () async {
    final first = audioRepo.allTracks.first;
    final script = await audioRepo.loadScriptText(first);
    expect(script, isNotEmpty);
    expect(script.contains('Notas prácticas'), isFalse);
    expect(script.contains('## Guion de narración'), isFalse);
  });
}
