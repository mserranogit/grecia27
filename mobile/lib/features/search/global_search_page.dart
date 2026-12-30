import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme/egeo_tokens.dart';
import '../../core/search/global_search.dart';
import '../../core/widgets/egeo_widgets.dart';

/// Buscador global rápido (1 toque desde Home o Drawer), tolerante a tildes,
/// con resultados agrupados y salto directo a cualquier entidad del viaje.
class GlobalSearchPage extends ConsumerStatefulWidget {
  const GlobalSearchPage({super.key});

  @override
  ConsumerState<GlobalSearchPage> createState() => _GlobalSearchPageState();
}

class _GlobalSearchPageState extends ConsumerState<GlobalSearchPage> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';

  static const _suggestions = [
    'Delos',
    'Día 15',
    'Naoussa',
    'Avis',
    'Blue Star',
    'Kimolos',
    'Antíparos',
    'Booking',
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _applyQuery(String value) {
    _controller.text = value;
    _controller.selection = TextSelection.collapsed(offset: value.length);
    setState(() => _query = value);
  }

  IconData _categoryIcon(SearchCategory category) => switch (category) {
        SearchCategory.day => Icons.calendar_today_rounded,
        SearchCategory.island => Icons.landscape_rounded,
        SearchCategory.accommodation => Icons.hotel_rounded,
        SearchCategory.monument => Icons.account_balance_rounded,
        SearchCategory.transport => Icons.directions_boat_rounded,
        SearchCategory.resource => Icons.public_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final egeo = context.egeo;
    final theme = Theme.of(context);
    final engine = ref.watch(searchEngineProvider);

    final grouped = (engine != null && _query.trim().isNotEmpty)
        ? engine.searchGrouped(_query)
        : const <SearchCategory, List<SearchResult>>{};

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: 12),
          child: TextField(
            controller: _controller,
            autofocus: true,
            style: const TextStyle(color: Colors.white, fontSize: 16),
            cursorColor: const Color(0xFFFCD34D),
            decoration: InputDecoration(
              hintText: 'Buscar día, isla, monumento, ferry…',
              hintStyle: const TextStyle(color: Color(0xFFCBD5E1)),
              border: InputBorder.none,
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      tooltip: 'Limpiar',
                      icon: const Icon(Icons.close_rounded, color: Colors.white),
                      onPressed: () => _applyQuery(''),
                    )
                  : null,
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
      ),
      body: engine == null
          ? const Center(child: CircularProgressIndicator())
          : _query.trim().isEmpty
              ? ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text('Búsquedas rápidas', style: theme.textTheme.titleLarge),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final s in _suggestions)
                          ActionChip(
                            label: Text(
                              s,
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            backgroundColor: egeo.surface,
                            side: BorderSide(
                              color: egeo.surfaceBorder,
                              width: egeo.borderWidth,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            onPressed: () => _applyQuery(s),
                          ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Text(
                      'Encuentra en 1 toque cualquiera de los 18 días, 9 islas cicládicas, 5 alojamientos (A y B), 2 vuelos, 8 ferris, 5 alquileres de coche, 50 monumentos/parajes o webs oficiales. Funciona 100 % sin conexión y no distingue tildes.',
                      style: theme.textTheme.bodyMedium?.copyWith(color: egeo.textMuted),
                    ),
                  ],
                )
              : grouped.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.search_off_rounded, size: 52, color: egeo.textMuted),
                            const SizedBox(height: 10),
                            Text(
                              'Sin resultados para «$_query»',
                              style: theme.textTheme.titleLarge,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Prueba con otra palabra (p. ej. Delos, Avis, Naoussa o Día 15).',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: egeo.textMuted,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                      children: [
                        for (final entry in grouped.entries) ...[
                          Padding(
                            padding: const EdgeInsets.only(top: 8, bottom: 8),
                            child: Row(
                              children: [
                                Icon(
                                  _categoryIcon(entry.key),
                                  size: 20,
                                  color: egeo.accent,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  entry.key.label,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: egeo.accent,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '(${entry.value.length})',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          for (final item in entry.value)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Material(
                                color: egeo.surface,
                                borderRadius: BorderRadius.circular(EgeoMetrics.radiusMd),
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  onTap: () => context.push(item.routePath),
                                  child: Container(
                                    constraints: const BoxConstraints(minHeight: 62),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(EgeoMetrics.radiusMd),
                                      border: Border.all(
                                        color: egeo.surfaceBorder,
                                        width: egeo.borderWidth,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                item.title,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: theme.textTheme.titleSmall,
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                item.subtitle,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: theme.textTheme.bodySmall,
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (item.badge != null) ...[
                                          const SizedBox(width: 8),
                                          SeniorBadge(
                                            label: item.badge!,
                                            compact: true,
                                          ),
                                        ],
                                        const SizedBox(width: 4),
                                        Icon(
                                          Icons.chevron_right_rounded,
                                          color: egeo.textMuted,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ],
                    ),
    );
  }
}
