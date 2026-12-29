class BudgetTotalBlock {
  const BudgetTotalBlock({
    required this.totalTwoPax,
    required this.totalPerPax,
    required this.description,
    this.range,
    this.diffVsA,
  });

  factory BudgetTotalBlock.fromJson(Map<String, dynamic> json) {
    return BudgetTotalBlock(
      totalTwoPax: json['totalDosPersonas'] as String? ?? '',
      totalPerPax: json['totalPorPersona'] as String? ?? '',
      description: json['descripcion'] as String? ?? '',
      range: json['rango'] as String?,
      diffVsA: json['diferenciaVsA'] as String?,
    );
  }

  final String totalTwoPax;
  final String totalPerPax;
  final String description;
  final String? range;
  final String? diffVsA;
}

class BudgetBreakdownItem {
  const BudgetBreakdownItem({
    required this.id,
    required this.icon,
    required this.concept,
    required this.scope,
    required this.amountA,
    required this.amountB,
    required this.perPax,
    required this.status,
  });

  factory BudgetBreakdownItem.fromJson(Map<String, dynamic> json) {
    return BudgetBreakdownItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      icon: json['icon'] as String? ?? '💶',
      concept: json['concept'] as String? ?? '',
      scope: json['scope'] as String? ?? '',
      amountA: json['amount'] as String? ?? '',
      amountB: json['amountB'] as String? ?? (json['amount'] as String? ?? ''),
      perPax: json['perPax'] as String? ?? '',
      status: json['status'] as String? ?? '',
    );
  }

  final int id;
  final String icon;
  final String concept;
  final String scope;
  final String amountA;
  final String amountB;
  final String perPax;
  final String status;
}

class BudgetSeniorConditions {
  const BudgetSeniorConditions({
    required this.holder,
    required this.monuments,
    required this.ferries,
    required this.carRentals,
    required this.climateTax,
  });

  factory BudgetSeniorConditions.fromJson(Map<String, dynamic> json) {
    return BudgetSeniorConditions(
      holder: json['titular'] as String? ?? '',
      monuments: json['monumentos'] as String? ?? '',
      ferries: json['ferris'] as String? ?? '',
      carRentals: json['alquilerVehiculos'] as String? ?? '',
      climateTax: json['tasaClimatica'] as String? ?? '',
    );
  }

  final String holder;
  final String monuments;
  final String ferries;
  final String carRentals;
  final String climateTax;
}

class BudgetData {
  const BudgetData({
    required this.version,
    required this.title,
    required this.subtitle,
    required this.baseOptionA,
    required this.baseOptionB,
    required this.realOptionA,
    required this.realOptionB,
    required this.generalFareNote,
    required this.seniorConditions,
    required this.items,
  });

  factory BudgetData.fromJson(Map<String, dynamic> json) {
    final resumen = (json['resumen'] as Map<String, dynamic>?) ?? const {};
    final cuadro = (json['auditCuadro8'] as Map<String, dynamic>?) ?? const {};
    final general =
        (resumen['presupuestoTarifaGeneral'] as Map<String, dynamic>?) ?? const {};

    return BudgetData(
      version: resumen['version'] as String? ?? '2.0',
      title: resumen['titulo'] as String? ?? '',
      subtitle: resumen['subtitulo'] as String? ?? '',
      baseOptionA: BudgetTotalBlock.fromJson(
        (resumen['presupuestoBase'] as Map<String, dynamic>?) ?? const {},
      ),
      baseOptionB: BudgetTotalBlock.fromJson(
        (resumen['presupuestoBaseOpcionB'] as Map<String, dynamic>?) ?? const {},
      ),
      realOptionA: BudgetTotalBlock.fromJson(
        (resumen['presupuestoTotalRealEstimado'] as Map<String, dynamic>?) ?? const {},
      ),
      realOptionB: BudgetTotalBlock.fromJson(
        (resumen['presupuestoTotalRealOpcionB'] as Map<String, dynamic>?) ?? const {},
      ),
      generalFareNote: general['diferenciaSenior'] as String? ?? '',
      seniorConditions: BudgetSeniorConditions.fromJson(
        (json['condicionesSenior'] as Map<String, dynamic>?) ?? const {},
      ),
      items: ((cuadro['items'] as List<dynamic>?) ?? const [])
          .map((e) => BudgetBreakdownItem.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  final String version;
  final String title;
  final String subtitle;
  final BudgetTotalBlock baseOptionA;
  final BudgetTotalBlock baseOptionB;
  final BudgetTotalBlock realOptionA;
  final BudgetTotalBlock realOptionB;
  final String generalFareNote;
  final BudgetSeniorConditions seniorConditions;
  final List<BudgetBreakdownItem> items;
}
