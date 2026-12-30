import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme/egeo_tokens.dart';

/// Menú deslizante lateral (Drawer) con estética corporativa Egeo Premium,
/// submenús desplegables de los 22 días y las islas, acceso a todas las
/// secciones, selector de tema (Claro / Modo Sol / Oscuro) y Mapas Offline.
class EgeoDrawer extends ConsumerWidget {
  const EgeoDrawer({super.key});

  void _navigate(BuildContext context, String path, {bool go = false}) {
    Navigator.of(context).pop();
    if (go) {
      context.go(path);
    } else {
      context.push(path);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final egeo = context.egeo;
    final repoAsync = ref.watch(tripRepositoryProvider);
    final repo = repoAsync.value;
    final themeMode = ref.watch(themeModeProvider);

    return Drawer(
      backgroundColor: egeo.surface,
      width: 320,
      child: Column(
        children: [
          // Cabecera corporativa
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
              20,
              MediaQuery.of(context).padding.top + 20,
              20,
              18,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [egeo.brandGradientStart, egeo.brandGradientEnd],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.account_balance_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Grecia 2027',
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            '24 Mayo – 10 Junio · 18 días',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFFE2E8F0),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(EgeoMetrics.radiusFull),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.verified_user_rounded, size: 15, color: Color(0xFF86EFAC)),
                      SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Senior UE · Conductor 68 años OK',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Lista principal desplazable
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                _DrawerTile(
                  icon: Icons.home_rounded,
                  label: 'Inicio',
                  onTap: () => _navigate(context, '/', go: true),
                ),
                _DrawerTile(
                  icon: Icons.search_rounded,
                  label: 'Buscador global',
                  badge: '1 toque',
                  onTap: () => _navigate(context, '/search'),
                ),

                const _DrawerSectionTitle('PLANIFICACIÓN'),
                // Submenú desplegable de los 22 días
                Theme(
                  data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    leading: Icon(Icons.calendar_today_rounded, color: egeo.accent),
                    title: Text(
                      'Programa diario',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: egeo.textMain,
                      ),
                    ),
                    trailing: _CountChip(label: '${repo?.days.length ?? 22} d'),
                    childrenPadding: const EdgeInsets.only(left: 14, right: 10, bottom: 6),
                    children: [
                      _DrawerSubTile(
                        label: 'Ver resumen (18 días)',
                        onTap: () => _navigate(context, '/days'),
                      ),
                      if (repo != null)
                        for (final day in repo.days)
                          _DrawerSubTile(
                            label: 'D${day.day} · ${day.island}',
                            trailing: day.hasMaySeniorDiscount ? '-50%' : null,
                            onTap: () => _navigate(context, '/days/${day.day}'),
                          ),
                    ],
                  ),
                ),

                // Submenú desplegable de las islas
                Theme(
                  data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    leading: Icon(Icons.landscape_rounded, color: egeo.accent),
                    title: Text(
                      'Programa por isla',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: egeo.textMain,
                      ),
                    ),
                    trailing: const _CountChip(label: '9 islas'),
                    childrenPadding: const EdgeInsets.only(left: 14, right: 10, bottom: 6),
                    children: [
                      _DrawerSubTile(
                        label: 'Ver todas las islas',
                        onTap: () => _navigate(context, '/islands'),
                      ),
                      if (repo != null)
                        for (final island in repo.islands)
                          _DrawerSubTile(
                            label: island.name,
                            trailing: island.justification.nights > 0
                                ? '${island.justification.nights}n'
                                : 'Exc.',
                            onTap: () => _navigate(context, '/islands/${island.id}'),
                          ),
                    ],
                  ),
                ),

                const _DrawerSectionTitle('LOGÍSTICA Y ALOJAMIENTOS'),
                _DrawerTile(
                  icon: Icons.hotel_rounded,
                  label: 'Alojamientos (A/B)',
                  badge: '5 bases',
                  onTap: () => _navigate(context, '/accommodations'),
                ),
                _DrawerTile(
                  icon: Icons.flight_takeoff_rounded,
                  label: 'Vuelos',
                  badge: '2',
                  onTap: () => _navigate(context, '/transport?tab=flights'),
                ),
                _DrawerTile(
                  icon: Icons.directions_boat_rounded,
                  label: 'Ferris',
                  badge: '8',
                  onTap: () => _navigate(context, '/transport?tab=ferries'),
                ),
                _DrawerTile(
                  icon: Icons.directions_car_rounded,
                  label: 'Coches de alquiler',
                  badge: '17 d',
                  onTap: () => _navigate(context, '/transport?tab=cars'),
                ),

                const _DrawerSectionTitle('CULTURA Y MAPAS'),
                _DrawerTile(
                  icon: Icons.map_rounded,
                  label: 'Mapas y Rutas OSM',
                  badge: 'OSRM',
                  onTap: () => _navigate(context, '/maps'),
                ),
                _DrawerTile(
                  icon: Icons.account_balance_rounded,
                  label: 'Monumentos y Guías',
                  badge: '${repo?.allMonuments.length ?? 50}',
                  onTap: () => _navigate(context, '/monuments'),
                ),
                _DrawerTile(
                  icon: Icons.headphones_rounded,
                  label: 'Audioguías',
                  badge: 'Fase 7',
                  onTap: () => _navigate(context, '/audioguides'),
                ),

                const _DrawerSectionTitle('CONTROL Y FINANZAS'),
                _DrawerTile(
                  icon: Icons.savings_rounded,
                  label: 'Presupuesto v3.0',
                  badge: '4.576 €',
                  onTap: () => _navigate(context, '/budget'),
                ),
                _DrawerTile(
                  icon: Icons.star_rounded,
                  label: 'Recomendaciones y Auditoría',
                  onTap: () => _navigate(context, '/recommendations'),
                ),
                _DrawerTile(
                  icon: Icons.public_rounded,
                  label: 'Webs oficiales',
                  onTap: () => _navigate(context, '/recommendations/resources'),
                ),
                _DrawerTile(
                  icon: Icons.palette_outlined,
                  label: 'Catálogo visual (Fase 1)',
                  onTap: () => _navigate(context, '/design-catalog'),
                ),
              ],
            ),
          ),

          // Pie de ajustes rápidos: selector de tema y Mapas Offline
          Divider(color: egeo.surfaceBorder, height: 1),
          Padding(
            padding: EdgeInsets.fromLTRB(
              14,
              12,
              14,
              12 + MediaQuery.of(context).padding.bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TEMA VISUAL',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                    color: egeo.textMuted,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    for (final mode in EgeoThemeMode.values)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: _ThemeToggleButton(
                            mode: mode,
                            selected: mode == themeMode,
                            onTap: () => ref.read(themeModeProvider.notifier).setMode(mode),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _navigate(context, '/maps/offline'),
                    icon: const Icon(Icons.download_for_offline_rounded, size: 20),
                    label: const Text('Gestor de Mapas Offline'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DrawerSectionTitle extends StatelessWidget {
  const _DrawerSectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final egeo = context.egeo;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
      child: Text(
        title,
        style: TextStyle(
          fontFamily: 'Outfit',
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
          color: egeo.textMuted,
        ),
      ),
    );
  }
}

class _DrawerTile extends StatelessWidget {
  const _DrawerTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badge,
  });

  final IconData icon;
  final String label;
  final String? badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final egeo = context.egeo;
    return ListTile(
      minTileHeight: 50,
      leading: Icon(icon, color: egeo.accent, size: 23),
      title: Text(
        label,
        style: TextStyle(
          fontFamily: 'PlusJakartaSans',
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: egeo.textMain,
        ),
      ),
      trailing: badge != null ? _CountChip(label: badge!) : null,
      onTap: onTap,
    );
  }
}

class _DrawerSubTile extends StatelessWidget {
  const _DrawerSubTile({
    required this.label,
    required this.onTap,
    this.trailing,
  });

  final String label;
  final String? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final egeo = context.egeo;
    return ListTile(
      dense: true,
      minTileHeight: 44,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      title: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: egeo.textMain,
        ),
      ),
      trailing: trailing != null
          ? Text(
              trailing!,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: egeo.accent,
              ),
            )
          : null,
      onTap: onTap,
    );
  }
}

class _CountChip extends StatelessWidget {
  const _CountChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final egeo = context.egeo;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: egeo.surfaceSubtle,
        borderRadius: BorderRadius.circular(EgeoMetrics.radiusFull),
        border: Border.all(
          color: egeo.surfaceBorder,
          width: egeo.isHighContrast ? 1.2 : 0.8,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Outfit',
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: egeo.textMain,
        ),
      ),
    );
  }
}

class _ThemeToggleButton extends StatelessWidget {
  const _ThemeToggleButton({
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  final EgeoThemeMode mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final egeo = context.egeo;
    final bg = selected ? egeo.accent : egeo.surfaceSubtle;
    final fg = selected
        ? (egeo.isDark ? EgeoPalette.darkScaffold : Colors.white)
        : egeo.textMain;

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 46),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(mode.icon, size: 17, color: fg),
              const SizedBox(height: 2),
              Text(
                mode == EgeoThemeMode.highContrastSun
                    ? 'Sol'
                    : mode == EgeoThemeMode.dark
                        ? 'Oscuro'
                        : 'Claro',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
