import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grecia2027_mobile/app/providers.dart';
import 'package:grecia2027_mobile/core/utils/today_trip_helper.dart';
import 'package:grecia2027_mobile/data/repositories/trip_repository.dart';
import 'package:grecia2027_mobile/main.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late TripRepository repo;

  setUpAll(() async {
    repo = await TripRepository.loadFromAssets(
      loader: (name) => File('assets/data/$name').readAsString(),
    );
  });

  test('computeTodayTripStatus handles before, during and after trip', () {
    final start = DateTime(2027, 5, 24);
    final end = DateTime(2027, 6, 10);

    final before = computeTodayTripStatus(
      now: DateTime(2027, 5, 14),
      startDate: start,
      endDate: end,
      totalDays: 18,
    );
    expect(before.phase, TripTimelinePhase.beforeTrip);
    expect(before.daysUntilStart, 10);

    final day2 = computeTodayTripStatus(
      now: DateTime(2027, 5, 25),
      startDate: start,
      endDate: end,
      totalDays: 18,
    );
    expect(day2.phase, TripTimelinePhase.duringTrip);
    expect(day2.currentDayNumber, 2);

    final day18 = computeTodayTripStatus(
      now: DateTime(2027, 6, 10),
      startDate: start,
      endDate: end,
      totalDays: 18,
    );
    expect(day18.phase, TripTimelinePhase.duringTrip);
    expect(day18.currentDayNumber, 18);

    final after = computeTodayTripStatus(
      now: DateTime(2027, 7, 1),
      startDate: start,
      endDate: end,
      totalDays: 18,
    );
    expect(after.phase, TripTimelinePhase.afterTrip);
  });

  testWidgets('Home shows live Today card during trip and navigates to Day 2', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tripRepositoryProvider.overrideWith((ref) async => repo),
          clockProvider.overrideWithValue(() => DateTime(2027, 5, 25)),
        ],
        child: const Grecia2027App(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('HOY EN EL VIAJE · DÍA 2'), findsOneWidget);
    expect(find.textContaining('Delos'), findsWidgets);
    expect(find.text('Navegar hoy en Google Maps'), findsOneWidget);

    await tester.tap(find.text('Ver día'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Día 2 ·'), findsWidgets);
    expect(find.textContaining('Delos'), findsWidgets);
  });

  testWidgets('Drawer opens, expands days and navigates cleanly', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tripRepositoryProvider.overrideWith((ref) async => repo),
          clockProvider.overrideWithValue(() => DateTime(2027, 5, 10)),
        ],
        child: const Grecia2027App(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    expect(find.text('Gestor de Mapas Offline'), findsOneWidget);

    await tester.tap(find.text('Programa diario'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Drawer).first, const Offset(0, -250));
    await tester.pumpAndSettle();
    await tester.tap(find.text('D1 · Mykonos'));
    await tester.pumpAndSettle();
    expect(find.text('Día 1 · Mykonos'), findsWidgets);
  });

  testWidgets('Global Search finds results and navigates in 1 tap', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tripRepositoryProvider.overrideWith((ref) async => repo),
          clockProvider.overrideWithValue(() => DateTime(2027, 5, 10)),
        ],
        child: const Grecia2027App(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Buscador global'));
    await tester.pumpAndSettle();
    expect(find.text('Búsquedas rápidas'), findsOneWidget);

    await tester.tap(find.text('Día 15'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Milos'), findsWidgets);

    await tester.tap(find.byIcon(Icons.chevron_right_rounded).first);
    await tester.pumpAndSettle();
    expect(find.text('Día 15 · Milos'), findsWidgets);
  });
}
