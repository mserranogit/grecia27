import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/search/global_search.dart';
import '../data/repositories/trip_repository.dart';
import 'theme/egeo_tokens.dart';

const String _kThemeModeKey = 'egeo_theme_mode';

/// Reloj inyectable (facilita probar la tarjeta «Hoy en el viaje» en cualquier fecha).
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Repositorio central cargado 100 % offline desde `assets/data/`.
final tripRepositoryProvider = FutureProvider<TripRepository>((ref) {
  return TripRepository.loadFromAssets();
});

/// Motor de búsqueda global en memoria (disponible tras cargar el repositorio).
final searchEngineProvider = Provider<GlobalSearchEngine?>((ref) {
  final repo = ref.watch(tripRepositoryProvider).value;
  if (repo == null) return null;
  return GlobalSearchEngine(repo);
});

/// Notifier para alternar y persistir el tema (Egeo Claro / Modo Sol / Oscuro).
class ThemeModeNotifier extends Notifier<EgeoThemeMode> {
  @override
  EgeoThemeMode build() {
    _loadSaved();
    return EgeoThemeMode.light;
  }

  Future<void> _loadSaved() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_kThemeModeKey);
      if (saved == null) return;
      final match = EgeoThemeMode.values.where((m) => m.name == saved).firstOrNull;
      if (match != null && match != state) {
        state = match;
      }
    } catch (_) {
      // En tests sin canal nativo de SharedPreferences mantenemos Egeo Claro.
    }
  }

  Future<void> setMode(EgeoThemeMode mode) async {
    state = mode;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kThemeModeKey, mode.name);
    } catch (_) {
      // Ignorar fallo de persistencia en entornos sin canal nativo.
    }
  }

  Future<void> toggleSunContrast() {
    final next = state == EgeoThemeMode.highContrastSun
        ? EgeoThemeMode.light
        : EgeoThemeMode.highContrastSun;
    return setMode(next);
  }
}

final themeModeProvider =
    NotifierProvider<ThemeModeNotifier, EgeoThemeMode>(ThemeModeNotifier.new);
