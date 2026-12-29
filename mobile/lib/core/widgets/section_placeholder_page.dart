import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/egeo_tokens.dart';
import '../../features/drawer/egeo_drawer.dart';
import 'egeo_widgets.dart';

/// Pantalla esqueleto limpia y enlazada para secciones que se completarán
/// en las Fases 4, 5 y 7. Permite verificar toda la navegación end-to-end.
class SectionPlaceholderPage extends ConsumerWidget {
  const SectionPlaceholderPage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.phaseBadge,
    required this.icon,
    this.summaryLines = const [],
    this.quickLinks = const [],
    this.bottomItems,
  });

  final String title;
  final String subtitle;
  final String phaseBadge;
  final IconData icon;
  final List<String> summaryLines;
  final List<(String label, String routePath, EgeoActionKind kind)> quickLinks;
  final List<ContextualViewItem>? bottomItems;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final egeo = context.egeo;
    final theme = Theme.of(context);

    return Scaffold(
      drawer: const EgeoDrawer(),
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            tooltip: 'Buscador global',
            icon: const Icon(Icons.search_rounded),
            onPressed: () => context.push('/search'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [egeo.brandGradientStart, egeo.brandGradientEnd],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(EgeoMetrics.radiusLg),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(icon, color: Colors.white, size: 26),
                    ),
                    const Spacer(),
                    SeniorBadge(
                      label: phaseBadge,
                      variant: SeniorBadgeVariant.recommended,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFFE2E8F0),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          if (summaryLines.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: egeo.surface,
                borderRadius: BorderRadius.circular(EgeoMetrics.radiusMd),
                border: Border.all(color: egeo.surfaceBorder, width: egeo.borderWidth),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Vista previa de datos enlazados', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 10),
                  for (final line in summaryLines)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 6, right: 8),
                            child: Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: egeo.accent,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(line, style: theme.textTheme.bodyMedium),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
          if (quickLinks.isNotEmpty) ...[
            const SizedBox(height: 16),
            ActionButtonRow(
              children: [
                for (final link in quickLinks)
                  PrimaryActionButton.kind(
                    kind: link.$3,
                    label: link.$1,
                    onPressed: () => context.push(link.$2),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 20),
          PrimaryActionButton(
            label: 'Volver al Inicio',
            icon: Icons.home_rounded,
            style: PrimaryActionStyle.outlined,
            expanded: true,
            onPressed: () => context.go('/'),
          ),
        ],
      ),
      bottomNavigationBar: bottomItems != null
          ? ContextualBottomBar(
              items: bottomItems!,
              selectedIndex: 0,
              onChanged: (_) {},
            )
          : null,
    );
  }
}
