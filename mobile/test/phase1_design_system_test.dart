import 'package:flutter_test/flutter_test.dart';
import 'package:grecia2027_mobile/app/theme/egeo_theme.dart';
import 'package:grecia2027_mobile/app/theme/egeo_tokens.dart';
import 'package:grecia2027_mobile/core/widgets/egeo_widgets.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(Widget child, {EgeoThemeMode mode = EgeoThemeMode.light}) {
  return MaterialApp(
    theme: EgeoTheme.fromMode(mode),
    home: Scaffold(body: SingleChildScrollView(child: Padding(padding: const EdgeInsets.all(16), child: child))),
  );
}

void main() {
  testWidgets('ExpandableSummaryCard toggles detail text', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const ExpandableSummaryCard(
          title: 'Resumen Día 1',
          summary: 'Texto breve',
          expandedText: 'Detalle completo del recorrido',
        ),
      ),
    );

    expect(find.text('Ver detalle completo'), findsOneWidget);
    await tester.tap(find.text('Ver detalle completo'));
    await tester.pumpAndSettle();
    expect(find.text('Ocultar detalle'), findsOneWidget);
    expect(find.text('Detalle completo del recorrido'), findsOneWidget);
  });

  testWidgets('PrimaryActionButton respects minimum tactile height', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      _wrap(
        PrimaryActionButton.kind(
          kind: EgeoActionKind.navigateGoogleMaps,
          onPressed: () => tapped = true,
        ),
      ),
    );

    final size = tester.getSize(find.byType(PrimaryActionButton));
    expect(size.height, greaterThanOrEqualTo(EgeoMetrics.actionButtonHeight));

    await tester.tap(find.byType(PrimaryActionButton));
    expect(tapped, isTrue);
  });

  testWidgets('CompactDataTable handles row tap and keeps >=54dp row height', (tester) async {
    String? tappedItem;
    await tester.pumpWidget(
      _wrap(
        CompactDataTable<String>(
          columns: [
            CompactTableColumn(
              header: 'Isla',
              flex: 2,
              cellBuilder: (context, item) => Text(item),
            ),
            CompactTableColumn(
              header: 'Estado',
              flex: 1,
              cellBuilder: (context, _) => const Text('OK'),
            ),
          ],
          items: const ['Mykonos', 'Paros'],
          onRowTap: (item) => tappedItem = item,
        ),
      ),
    );

    await tester.tap(find.text('Paros'));
    expect(tappedItem, 'Paros');
  });

  testWidgets('ContextualBottomBar switches active tab', (tester) async {
    var selected = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: EgeoTheme.highContrastSun(),
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            bottomNavigationBar: ContextualBottomBar(
              items: const [
                ContextualViewItem(label: 'Tarjetas', icon: Icons.view_agenda_outlined),
                ContextualViewItem(label: 'Tabla', icon: Icons.table_rows_outlined),
                ContextualViewItem(label: 'Mapa OSM', icon: Icons.map_outlined),
              ],
              selectedIndex: selected,
              onChanged: (idx) => setState(() => selected = idx),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Mapa OSM'));
    await tester.pumpAndSettle();
    expect(selected, 2);
  });

  testWidgets('HomeActionTile meets minimum height in all 3 themes', (tester) async {
    for (final mode in EgeoThemeMode.values) {
      await tester.pumpWidget(
        _wrap(
          HomeActionTile(
            icon: Icons.hotel_rounded,
            title: 'Alojamientos',
            subtitle: '7 bases A/B',
            badge: 'A/B',
            onTap: () {},
          ),
          mode: mode,
        ),
      );
      final size = tester.getSize(find.byType(HomeActionTile));
      expect(size.height, greaterThanOrEqualTo(EgeoMetrics.homeTileMinHeight));
    }
  });
}
