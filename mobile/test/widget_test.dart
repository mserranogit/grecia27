import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grecia2027_mobile/app/providers.dart';
import 'package:grecia2027_mobile/data/repositories/trip_repository.dart';
import 'package:grecia2027_mobile/main.dart';

void main() {
  late TripRepository repo;

  setUpAll(() async {
    repo = await TripRepository.loadFromAssets(
      loader: (name) => File('assets/data/$name').readAsString(),
    );
  });

  testWidgets('Home renders with offline repo and big tiles', (WidgetTester tester) async {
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

    expect(find.text('Grecia 2027'), findsOneWidget);
    expect(find.text('Faltan 14 días para Mykonos'), findsOneWidget);
    expect(find.text('Días'), findsOneWidget);
    expect(find.text('Islas'), findsOneWidget);
    expect(find.text('Alojamientos'), findsOneWidget);
    expect(find.text('Desplazamientos'), findsOneWidget);
  });
}
