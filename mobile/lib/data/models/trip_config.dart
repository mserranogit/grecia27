class OfficialResource {
  const OfficialResource({
    required this.category,
    required this.title,
    required this.subtitle,
    required this.url,
    required this.description,
  });

  final String category;
  final String title;
  final String subtitle;
  final String url;
  final String description;
}

class TripConfig {
  const TripConfig({
    required this.version,
    required this.title,
    required this.subtitle,
    required this.startDate,
    required this.endDate,
    required this.datesText,
    required this.totalDays,
    required this.totalNoches,
    required this.travelersLabel,
    required this.driverAge,
    required this.monumentBenefit,
    required this.ferryBenefit,
    required this.carBenefit,
    required this.resources,
  });

  factory TripConfig.fromJson(Map<String, dynamic> json) {
    final viaje = (json['viaje'] as Map<String, dynamic>?) ?? const {};
    final fechas = (viaje['fechas'] as Map<String, dynamic>?) ?? const {};
    final viajeros = (viaje['viajeros'] as Map<String, dynamic>?) ?? const {};
    final conductor = (viajeros['conductor'] as Map<String, dynamic>?) ?? const {};
    final beneficios = (conductor['beneficios'] as Map<String, dynamic>?) ?? const {};
    final tripInfo = (json['tripInfo'] as Map<String, dynamic>?) ?? const {};
    final rawRecursos = (json['recursosYWebs'] as Map<String, dynamic>?) ?? const {};

    final resources = <OfficialResource>[];
    final categoryLabels = <String, String>{
      'vuelos': 'Vuelos',
      'ferris': 'Ferris',
      'alojamientos': 'Alojamientos',
      'cochesAlquiler': 'Coches de alquiler',
      'monumentosYCultura': 'Monumentos y Cultura',
      'turismoOficialIslas': 'Turismo oficial',
      'cartografiaYClima': 'Mapas y clima',
    };

    for (final entry in categoryLabels.entries) {
      final list = rawRecursos[entry.key];
      if (list is! List) continue;
      for (final item in list) {
        if (item is! Map<String, dynamic>) continue;
        final title = (item['proveedor'] ??
                item['naviera'] ??
                item['portal'] ??
                item['empresa'] ??
                item['entidad'] ??
                item['servicio'] ??
                '')
            .toString();
        final subtitle = (item['tipo'] ?? item['isla'] ?? '').toString();
        final desc = (item['uso'] ?? item['descripcion'] ?? '').toString();
        final url = (item['url'] ?? '').toString();
        if (title.isEmpty || url.isEmpty) continue;
        resources.add(
          OfficialResource(
            category: entry.value,
            title: title,
            subtitle: subtitle,
            url: url,
            description: desc,
          ),
        );
      }
    }

    return TripConfig(
      version: viaje['version'] as String? ?? '2.0',
      title: viaje['titulo'] as String? ?? (tripInfo['title'] as String? ?? 'Grecia 2027'),
      subtitle: viaje['subtitulo'] as String? ?? (tripInfo['subtitle'] as String? ?? ''),
      startDate: DateTime.tryParse(fechas['inicio'] as String? ?? '') ?? DateTime(2027, 5, 24),
      endDate: DateTime.tryParse(fechas['fin'] as String? ?? '') ?? DateTime(2027, 6, 14),
      datesText: fechas['texto'] as String? ?? (tripInfo['dates'] as String? ?? ''),
      totalDays: (fechas['totalDias'] as num?)?.toInt() ?? 22,
      totalNoches: (fechas['totalNoches'] as num?)?.toInt() ?? 21,
      travelersLabel: tripInfo['travelers'] as String? ?? (viajeros['tipo'] as String? ?? ''),
      driverAge: (conductor['edad'] as num?)?.toInt() ?? 68,
      monumentBenefit: beneficios['monumentos'] as String? ?? '',
      ferryBenefit: beneficios['ferris'] as String? ?? '',
      carBenefit: beneficios['alquilerVehiculo'] as String? ?? '',
      resources: List.unmodifiable(resources),
    );
  }

  final String version;
  final String title;
  final String subtitle;
  final DateTime startDate;
  final DateTime endDate;
  final String datesText;
  final int totalDays;
  final int totalNoches;
  final String travelersLabel;
  final int driverAge;
  final String monumentBenefit;
  final String ferryBenefit;
  final String carBenefit;
  final List<OfficialResource> resources;
}
