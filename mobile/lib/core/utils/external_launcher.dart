import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Utilidades para abrir enlaces externos oficiales y navegación GPS en Google Maps.
abstract final class ExternalLauncher {
  /// Abre una URL web en el navegador o app nativa (Booking, Blue Star, Avis, etc.).
  static Future<void> openUrl(BuildContext context, String rawUrl) async {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null || (!uri.hasScheme)) {
      _showError(context, 'Enlace no válido: $rawUrl');
      return;
    }
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && context.mounted) {
        _showError(context, 'No se pudo abrir el enlace externo.');
      }
    } catch (_) {
      if (context.mounted) {
        _showError(context, 'Error al abrir el enlace externo.');
      }
    }
  }

  /// Abre Google Maps en modo navegación paso a paso (coche `'d'` o a pie `'w'`).
  static Future<void> openGoogleMapsNavigation({
    required BuildContext context,
    required double lat,
    required double lng,
    bool walking = false,
  }) async {
    final mode = walking ? 'w' : 'd';
    final navUri = Uri.parse('google.navigation:q=$lat,$lng&mode=$mode');
    final webFallback = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=${walking ? 'walking' : 'driving'}',
    );
    try {
      if (await canLaunchUrl(navUri)) {
        final ok = await launchUrl(navUri, mode: LaunchMode.externalApplication);
        if (ok) return;
      }
      final ok = await launchUrl(webFallback, mode: LaunchMode.externalApplication);
      if (!ok && context.mounted) {
        _showError(context, 'No se pudo abrir Google Maps.');
      }
    } catch (_) {
      try {
        await launchUrl(webFallback, mode: LaunchMode.externalApplication);
      } catch (_) {
        if (context.mounted) {
          _showError(context, 'No se pudo abrir Google Maps.');
        }
      }
    }
  }

  /// Abre una URL multi-parada ya verificada de Google Maps (`gmapsUrl` del JSON).
  static Future<void> openGoogleMapsUrl(
    BuildContext context,
    String gmapsUrl, {
    double? fallbackLat,
    double? fallbackLng,
  }) async {
    if (gmapsUrl.trim().isNotEmpty) {
      await openUrl(context, gmapsUrl);
      return;
    }
    if (fallbackLat != null && fallbackLng != null) {
      await openGoogleMapsNavigation(
        context: context,
        lat: fallbackLat,
        lng: fallbackLng,
      );
      return;
    }
    _showError(context, 'Ruta de Google Maps no disponible.');
  }

  static void _showError(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }
}
