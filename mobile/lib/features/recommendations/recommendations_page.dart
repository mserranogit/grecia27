import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme/egeo_tokens.dart';
import '../../core/utils/external_launcher.dart';
import '../../core/widgets/egeo_widgets.dart';
import '../../data/repositories/trip_repository.dart';
import '../drawer/egeo_drawer.dart';

class _AlternativeOption {
  const _AlternativeOption({
    required this.code,
    required this.title,
    required this.costBadge,
    required this.summary,
    required this.verdict,
    required this.isAlert,
    this.relatedRoute,
    this.relatedLabel,
  });

  final String code;
  final String title;
  final String costBadge;
  final String summary;
  final String verdict;
  final bool isAlert;
  final String? relatedRoute;
  final String? relatedLabel;
}

const _alternatives = [
  _AlternativeOption(
    code: 'A',
    title: 'Añadir Sifnos (1 noche menos en Syros)',
    costBadge: '+45–90 €',
    summary: 'Famosa por su gastronomía, alfarería y el Monasterio de Chrissopigi sobre el mar.',
    verdict: 'Añade otro cambio de hotel dejando 1 noche en Syros y 1 en Sifnos. Mejor para otro viaje.',
    isAlert: false,
    relatedRoute: '/islands/syros',
    relatedLabel: 'Ver Syros',
  ),
  _AlternativeOption(
    code: 'B',
    title: 'Excursión a Bodrum (Turquía) desde Kos',
    costBadge: '+130–165 €',
    summary: 'Ferry 25–35 min. Castillo de San Pedro (22 €) y Mausoleo de Halicarnaso (5 €).',
    verdict: 'Obligatorio PASAPORTE español en vigor (mín. 6 meses). El DNI NO sirve.',
    isAlert: true,
    relatedRoute: '/islands/kos',
    relatedLabel: 'Ver Kos',
  ),
  _AlternativeOption(
    code: 'C',
    title: 'Prasonisi + Monte Ataviros (Día 21)',
    costBadge: '+~10 € gas.',
    summary: 'Istmo de arena donde se unen Egeo y Mediterráneo, y templo de Zeus Atabirio (+50 km / 1h).',
    verdict: 'Prasonisi es muy llana y accesible; la subida a Ataviros tiene curvas estrechas.',
    isAlert: false,
    relatedRoute: '/days/21',
    relatedLabel: 'Ver Día 21',
  ),
  _AlternativeOption(
    code: 'D',
    title: 'Volcán activo de Nisyros (cráter Stefanos)',
    costBadge: '+55–85 €',
    summary: 'Ferry desde Kos/Kardamena (30–40 min) + acceso al cráter con fumarolas activas.',
    verdict: 'Calor y azufre en el cráter; evitar si hay asma o poca estabilidad.',
    isAlert: true,
    relatedRoute: '/islands/kos',
    relatedLabel: 'Ver Kos',
  ),
  _AlternativeOption(
    code: 'E',
    title: 'Termas de Kallithea + Siete Manantiales',
    costBadge: '5 € / GRATIS',
    summary: 'Epta Piges (gratis, pinar y lago) + Kallithea Springs (5 €/pax, mayo–octubre).',
    verdict: 'El túnel de Epta Piges tiene agua fría; existe sendero exterior gratuito alternativo.',
    isAlert: false,
    relatedRoute: '/islands/rodas',
    relatedLabel: 'Ver Rodas',
  ),
];

/// Recomendaciones, Auditoría Senior, Alternativas (A–E) y Directorio de Webs Oficiales.
class RecommendationsPage extends ConsumerStatefulWidget {
  const RecommendationsPage({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  ConsumerState<RecommendationsPage> createState() => _RecommendationsPageState();
}

class _RecommendationsPageState extends ConsumerState<RecommendationsPage> {
  late int _tabIndex;

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialTab.clamp(0, 2);
  }

  @override
  Widget build(BuildContext context) {
    final repoAsync = ref.watch(tripRepositoryProvider);

    return Scaffold(
      drawer: const EgeoDrawer(),
      appBar: AppBar(
        title: const Text('Recomendaciones y Webs'),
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
        data: (repo) => switch (_tabIndex) {
          0 => _buildAuditView(context, repo),
          1 => _buildAlternativesView(context),
          _ => _buildResourcesView(context, repo),
        },
      ),
      bottomNavigationBar: ContextualBottomBar(
        items: const [
          ContextualViewItem(label: 'Auditoría', icon: Icons.verified_outlined, selectedIcon: Icons.verified_rounded),
          ContextualViewItem(label: 'Alt. A–E', icon: Icons.star_outline_rounded, selectedIcon: Icons.star_rounded),
          ContextualViewItem(label: 'Webs', icon: Icons.public_outlined, selectedIcon: Icons.public_rounded),
        ],
        selectedIndex: _tabIndex,
        onChanged: (idx) => setState(() => _tabIndex = idx),
      ),
    );
  }

  Widget _buildAuditView(BuildContext context, TripRepository repo) {
    final cfg = repo.config;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        ExpandableSummaryCard(
          title: 'Entradas y Descuento UE 65+',
          summary: 'Reforma abril 2025: -50% en mayo (Días 1–8), tarifa general en junio (Días 9–22).',
          leadingIcon: Icons.account_balance_rounded,
          headerTrailing: const SeniorBadge(label: 'Verificado', variant: SeniorBadgeVariant.seniorDiscount, compact: true),
          expandedText: cfg.monumentBenefit,
          footer: ActionButtonRow(
            children: [
              PrimaryActionButton.kind(
                kind: EgeoActionKind.viewGuide,
                label: 'Ver monumentos',
                onPressed: () => context.push('/monuments'),
              ),
              PrimaryActionButton(
                label: 'tickets.hh.gr',
                icon: Icons.open_in_new_rounded,
                style: PrimaryActionStyle.outlined,
                onPressed: () => ExternalLauncher.openUrl(context, 'https://tickets.hh.gr/'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ExpandableSummaryCard(
          title: 'Coches de alquiler (68 años + SCDW)',
          summary: 'Avis, Hertz y Enterprise sin límite de edad ni recargo. Avance hasta 75 años.',
          leadingIcon: Icons.directions_car_rounded,
          headerTrailing: const SeniorBadge(label: '68 OK', variant: SeniorBadgeVariant.carNoSurcharge, compact: true),
          expandedText: cfg.carBenefit,
          footer: PrimaryActionButton.kind(
            kind: EgeoActionKind.viewRoute,
            label: 'Ver los 7 alquileres',
            expanded: true,
            onPressed: () => context.push('/transport?tab=cars'),
          ),
        ),
        const SizedBox(height: 12),
        ExpandableSummaryCard(
          title: 'Ferris y tarjeta gratuita Seasmiles',
          summary: 'Sin descuento nacional 65+ en Blue Star / SeaJets. Ahorra registrándote gratis.',
          leadingIcon: Icons.directions_boat_rounded,
          expandedText: cfg.ferryBenefit,
          footer: PrimaryActionButton.kind(
            kind: EgeoActionKind.viewRoute,
            label: 'Ver los 7 ferris',
            expanded: true,
            onPressed: () => context.push('/transport?tab=ferries'),
          ),
        ),
      ],
    );
  }

  Widget _buildAlternativesView(BuildContext context) {
    final egeo = context.egeo;
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      itemCount: _alternatives.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, idx) {
        final alt = _alternatives[idx];
        return ExpandableSummaryCard(
          title: 'Alternativa ${alt.code}: ${alt.title}',
          summary: alt.summary,
          leadingIcon: Icons.star_rounded,
          headerTrailing: SeniorBadge(
            label: alt.costBadge,
            variant: alt.isAlert
                ? SeniorBadgeVariant.alert
                : SeniorBadgeVariant.recommended,
            compact: true,
          ),
          initiallyExpanded: true,
          expandedChild: Text(
            alt.verdict,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: alt.isAlert ? egeo.coralFg : egeo.textMain,
                  fontWeight: FontWeight.w600,
                ),
          ),
          footer: alt.relatedRoute != null
              ? PrimaryActionButton.kind(
                  kind: EgeoActionKind.viewGuide,
                  label: alt.relatedLabel ?? 'Ver ficha',
                  expanded: true,
                  onPressed: () => context.push(alt.relatedRoute!),
                )
              : null,
        );
      },
    );
  }

  Widget _buildResourcesView(BuildContext context, TripRepository repo) {
    final grouped = <String, List<dynamic>>{};
    for (final r in repo.config.resources) {
      grouped.putIfAbsent(r.category, () => []).add(r);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        for (final entry in grouped.entries) ...[
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 8),
            child: Text(
              entry.key,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          for (final res in entry.value)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ExternalLinkButton(
                title: res.title as String,
                subtitle: (res.description as String).isNotEmpty
                    ? res.description as String
                    : res.url as String,
                icon: Icons.public_rounded,
                onTap: () => ExternalLauncher.openUrl(context, res.url as String),
              ),
            ),
        ],
      ],
    );
  }
}
