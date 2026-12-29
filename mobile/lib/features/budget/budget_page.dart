import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme/egeo_tokens.dart';
import '../../core/widgets/egeo_widgets.dart';
import '../../data/models/models.dart';
import '../drawer/egeo_drawer.dart';

/// Presupuesto Global v2.0 comparando Opción A (apartamentos) vs Opción B (hoteles),
/// con tabla compacta móvil y desglose de condiciones senior UE 65+.
class BudgetPage extends ConsumerWidget {
  const BudgetPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repoAsync = ref.watch(tripRepositoryProvider);

    return Scaffold(
      drawer: const EgeoDrawer(),
      appBar: AppBar(
        title: const Text('Presupuesto v2.0'),
        actions: [
          IconButton(
            tooltip: 'Buscador global',
            icon: const Icon(Icons.search_rounded),
            onPressed: () => context.push('/search'),
          ),
        ],
      ),
      body: repoAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error: $err')),
        data: (repo) {
          final b = repo.budget;
          final egeo = context.egeo;
          final theme = Theme.of(context);

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              // Tarjetas comparativas Base A vs B
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [egeo.brandGradientStart, egeo.brandGradientEnd],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(EgeoMetrics.radiusMd),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('OPCIÓN A · APTOS.', style: TextStyle(fontFamily: 'Outfit', fontSize: 11.5, fontWeight: FontWeight.w800, color: Color(0xFF86EFAC))),
                          const SizedBox(height: 6),
                          Text(b.baseOptionA.totalTwoPax, style: const TextStyle(fontFamily: 'Outfit', fontSize: 23, fontWeight: FontWeight.w800, color: Colors.white)),
                          Text('${b.baseOptionA.totalPerPax}/pax base', style: const TextStyle(fontSize: 12, color: Color(0xFFE2E8F0))),
                          const SizedBox(height: 6),
                          Text('Real est.: ${b.realOptionA.totalTwoPax}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFFFCD34D))),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: egeo.surface,
                        borderRadius: BorderRadius.circular(EgeoMetrics.radiusMd),
                        border: Border.all(color: egeo.gold, width: egeo.isHighContrast ? 2.0 : 1.4),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('OPCIÓN B · HOTELES', style: TextStyle(fontFamily: 'Outfit', fontSize: 11.5, fontWeight: FontWeight.w800, color: egeo.goldFg)),
                          const SizedBox(height: 6),
                          Text(b.baseOptionB.totalTwoPax, style: TextStyle(fontFamily: 'Outfit', fontSize: 23, fontWeight: FontWeight.w800, color: egeo.textMain)),
                          Text('${b.baseOptionB.totalPerPax}/pax base', style: theme.textTheme.bodySmall),
                          const SizedBox(height: 6),
                          Text('Real est.: ${b.realOptionB.totalTwoPax}', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: egeo.goldFg)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: egeo.seniorBg,
                  borderRadius: BorderRadius.circular(EgeoMetrics.radiusMd),
                  border: Border.all(color: egeo.seniorBorder),
                ),
                child: Text(
                  b.generalFareNote,
                  style: theme.textTheme.bodySmall?.copyWith(color: egeo.seniorFg, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 18),
              Text('Desglose por partidas (2 pax)', style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              CompactDataTable<BudgetBreakdownItem>(
                columns: [
                  CompactTableColumn(
                    header: 'Partida',
                    flex: 4,
                    cellBuilder: (c, item) => Text(
                      '${item.icon} ${item.concept}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(c).textTheme.bodySmall?.copyWith(
                            color: c.egeo.textMain,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                  CompactTableColumn(
                    header: 'Op. A',
                    flex: 2,
                    alignment: Alignment.centerRight,
                    cellBuilder: (c, item) => Text(
                      item.amountA,
                      textAlign: TextAlign.right,
                      style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w800),
                    ),
                  ),
                  CompactTableColumn(
                    header: 'Op. B',
                    flex: 2,
                    alignment: Alignment.centerRight,
                    cellBuilder: (c, item) => Text(
                      item.amountB,
                      textAlign: TextAlign.right,
                      style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w700, color: c.egeo.goldFg),
                    ),
                  ),
                ],
                items: b.items,
                showChevron: false,
              ),
              const SizedBox(height: 18),
              ExpandableSummaryCard(
                title: 'Condiciones Senior y Tasa Climática',
                summary: b.seniorConditions.holder,
                leadingIcon: Icons.verified_user_rounded,
                expandedText:
                    'Monumentos: ${b.seniorConditions.monuments}\n\n'
                    'Ferris: ${b.seniorConditions.ferries}\n\n'
                    'Coches: ${b.seniorConditions.carRentals}\n\n'
                    'Tasa climática: ${b.seniorConditions.climateTax}',
              ),
            ],
          );
        },
      ),
    );
  }
}
