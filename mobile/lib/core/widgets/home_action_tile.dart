import 'package:material_ui/material_ui.dart';

import '../../app/theme/egeo_tokens.dart';

/// Botón grande premium de la pantalla de inicio (Home) con icono, título,
/// subtítulo y micro-badge superior opcional.
class HomeActionTile extends StatelessWidget {
  const HomeActionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badge,
    this.accentColor,
    this.isHighlighted = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final String? badge;
  final Color? accentColor;
  final bool isHighlighted;

  @override
  Widget build(BuildContext context) {
    final egeo = context.egeo;
    final theme = Theme.of(context);
    final effectiveAccent = accentColor ?? egeo.accent;

    final borderColor = isHighlighted
        ? egeo.gold
        : egeo.surfaceBorder;
    final borderWidth = isHighlighted
        ? (egeo.isHighContrast ? 2.4 : 1.6)
        : egeo.borderWidth;

    final iconBg = egeo.isHighContrast
        ? effectiveAccent
        : effectiveAccent.withValues(alpha: egeo.isDark ? 0.22 : 0.12);
    final iconFg = egeo.isHighContrast ? Colors.white : effectiveAccent;

    return Semantics(
      button: true,
      label: badge != null ? '$title. $subtitle. $badge' : '$title. $subtitle',
      child: Container(
        constraints: const BoxConstraints(minHeight: EgeoMetrics.homeTileMinHeight),
        decoration: BoxDecoration(
          color: egeo.surface,
          borderRadius: BorderRadius.circular(EgeoMetrics.radiusLg),
          border: Border.all(color: borderColor, width: borderWidth),
          boxShadow: egeo.cardShadow,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(EgeoMetrics.radiusLg),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            splashColor: effectiveAccent.withValues(alpha: 0.14),
            highlightColor: effectiveAccent.withValues(alpha: 0.08),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: iconBg,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Icon(icon, size: 24, color: iconFg),
                      ),
                      if (badge != null) ...[
                        const SizedBox(width: 6),
                        Expanded(
                          child: Align(
                            alignment: Alignment.topRight,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                              decoration: BoxDecoration(
                                color: isHighlighted ? egeo.goldBg : egeo.surfaceSubtle,
                                borderRadius: BorderRadius.circular(EgeoMetrics.radiusFull),
                                border: Border.all(
                                  color: isHighlighted ? egeo.gold : egeo.surfaceBorder,
                                  width: egeo.isHighContrast ? 1.3 : 1.0,
                                ),
                              ),
                              child: Text(
                                badge!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: isHighlighted ? egeo.goldFg : egeo.textMain,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleLarge?.copyWith(fontSize: 17),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: egeo.textMuted,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
