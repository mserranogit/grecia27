import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grecia2027_mobile/app/providers.dart';
import 'package:grecia2027_mobile/app/theme/egeo_theme.dart';
import 'package:grecia2027_mobile/data/repositories/trip_repository.dart';
import 'package:grecia2027_mobile/features/accommodations/accommodations_page.dart';
import 'package:grecia2027_mobile/features/budget/budget_page.dart';
import 'package:grecia2027_mobile/features/daily/daily_list_page.dart';
import 'package:grecia2027_mobile/features/monuments/monuments_page.dart';
import 'package:grecia2027_mobile/features/recommendations/recommendations_page.dart';
import 'package:grecia2027_mobile/features/transport/transport_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late TripRepository repo;

  setUpAll(() async {
    repo = await TripRepository.loadFromAssets(
      loader: (name) => File('assets/data/$name').readAsString(),
    );
  });

  Widget wrap(Widget child) => ProviderScope(
        overrides: [
          tripRepositoryProvider.overrideWith((ref) async => repo),
        ],
        child: MaterialApp(
          theme: EgeoTheme.light(),
          home: child,
        ),
      );

  testWidgets('DailyListPage switches between Tarjetas and Tabla views', (tester) async {
    await tester.pumpWidget(wrap(const DailyListPage()));
    await tester.pumpAndSettle();
    expect(find.text('Programa diario (18 días)'), findsOneWidget);

    await tester.tap(find.text('Tabla'));
    await tester.pumpAndSettle();
    expect(find.text('D1'), findsOneWidget);
    expect(find.text('Isla'), findsOneWidget);
  });

  testWidgets('AccommodationsPage shows Option A vs B table', (tester) async {
    await tester.pumpWidget(wrap(const AccommodationsPage()));
    await tester.pumpAndSettle();
    expect(find.text('Alojamientos (A/B)'), findsOneWidget);

    await tester.tap(find.text('Tabla A/B'));
    await tester.pumpAndSettle();
    expect(find.text('Opción A'), findsOneWidget);
    expect(find.text('Opción B'), findsOneWidget);
  });

  testWidgets('TransportPage switches flights, ferries and cars', (tester) async {
    await tester.pumpWidget(wrap(const TransportPage()));
    await tester.pumpAndSettle();
    expect(find.text('Ferris (8)'), findsOneWidget);

    await tester.tap(find.text('Vuelos (2)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('MAD'), findsWidgets);

    await tester.tap(find.text('Coches (17d)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('68 años OK'), findsOneWidget);
  });

  testWidgets('MonumentsPage filters by Gratis and switches to Tabla', (tester) async {
    await tester.pumpWidget(wrap(const MonumentsPage()));
    await tester.pumpAndSettle();
    expect(find.text('Monumentos y Guías'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Gratis'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tabla'));
    await tester.pumpAndSettle();
    expect(find.text('Monumento'), findsOneWidget);
  });

  testWidgets('BudgetPage shows both Option A and Option B totals', (tester) async {
    await tester.pumpWidget(wrap(const BudgetPage()));
    await tester.pumpAndSettle();
    expect(find.text('4.576 €'), findsOneWidget);
    expect(find.text('4.967 €'), findsOneWidget);
  });

  testWidgets('RecommendationsPage switches between Auditoría, Alt. A–E and Webs', (tester) async {
    await tester.pumpWidget(wrap(const RecommendationsPage()));
    await tester.pumpAndSettle();
    expect(find.text('Entradas y Descuento UE 65+'), findsOneWidget);

    await tester.tap(find.text('Alt. A–C'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Alternativa A'), findsOneWidget);

    await tester.tap(find.text('Webs'));
    await tester.pumpAndSettle();
    expect(find.text('Vuelos'), findsOneWidget);
  });
}
