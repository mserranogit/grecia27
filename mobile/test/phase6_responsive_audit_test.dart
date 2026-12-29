import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grecia2027_mobile/app/providers.dart';
import 'package:grecia2027_mobile/app/theme/egeo_theme.dart';
import 'package:grecia2027_mobile/data/repositories/trip_repository.dart';
import 'package:grecia2027_mobile/features/accommodations/accommodation_detail_page.dart';
import 'package:grecia2027_mobile/features/accommodations/accommodations_page.dart';
import 'package:grecia2027_mobile/features/budget/budget_page.dart';
import 'package:grecia2027_mobile/features/daily/daily_list_page.dart';
import 'package:grecia2027_mobile/features/daily/day_detail_page.dart';
import 'package:grecia2027_mobile/features/home/home_page.dart';
import 'package:grecia2027_mobile/features/islands/island_detail_page.dart';
import 'package:grecia2027_mobile/features/islands/islands_list_page.dart';
import 'package:grecia2027_mobile/features/monuments/monument_detail_page.dart';
import 'package:grecia2027_mobile/features/monuments/monuments_page.dart';
import 'package:grecia2027_mobile/features/recommendations/recommendations_page.dart';
import 'package:grecia2027_mobile/features/transport/transport_page.dart';
import 'package:material_ui/material_ui.dart';

/// Auditoría automática de desbordes (RenderFlex overflow) en pantalla Android estrecha
/// (360x780 lógico) y Modo Alto Contraste Sol.
void main() {
  late TripRepository repo;

  setUpAll(() async {
    repo = await TripRepository.loadFromAssets(
      loader: (name) => File('assets/data/$name').readAsString(),
    );
  });

  Widget wrap(Widget child, ThemeData theme) => ProviderScope(
        overrides: [
          tripRepositoryProvider.overrideWith((ref) async => repo),
          clockProvider.overrideWithValue(() => DateTime(2027, 5, 25)),
        ],
        child: MaterialApp(theme: theme, home: child),
      );

  final pages = <(String, Widget)>[
    ('HomePage', const HomePage()),
    ('DailyListPage', const DailyListPage()),
    ('DayDetailPage(2)', const DayDetailPage(dayNumber: 2)),
    ('IslandsListPage', const IslandsListPage()),
    ('IslandDetailPage(paros)', const IslandDetailPage(islandId: 'paros')),
    ('AccommodationsPage', const AccommodationsPage()),
    ('AccommodationDetailPage(acc-1)', const AccommodationDetailPage(accommodationId: 'acc-1')),
    ('TransportPage(ferries)', const TransportPage(initialTab: 'ferries')),
    ('TransportPage(flights)', const TransportPage(initialTab: 'flights')),
    ('TransportPage(cars)', const TransportPage(initialTab: 'cars')),
    ('MonumentsPage', const MonumentsPage()),
    ('MonumentDetailPage(delos_0)', const MonumentDetailPage(monumentId: 'delos_0')),
    ('BudgetPage', const BudgetPage()),
    ('RecommendationsPage', const RecommendationsPage()),
  ];

  testWidgets('No layout overflow at 360x780 in High Contrast Sun mode', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0; // 360x780 dp
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final failures = <String>[];
    for (final (name, widget) in pages) {
      await tester.pumpWidget(wrap(widget, EgeoTheme.highContrastSun()));
      await tester.pumpAndSettle();
      final err = tester.takeException();
      if (err != null) {
        failures.add('$name: $err');
      }
    }
    expect(failures, isEmpty, reason: failures.join('\n'));
  });
}
