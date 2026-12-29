import 'package:material_ui/material_ui.dart';

import '../../app/theme/egeo_tokens.dart';

/// Enlace externo grande estilo botón-tarjeta (Booking, Blue Star, SeaJets, Avis,
/// tickets.hh.gr, aerolíneas). Sustituye enlaces pequeños en párrafos.
class ExternalLinkButton extends StatelessWidget {
  const ExternalLinkButton({
    super.key,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.icon = Icons.public_rounded,
    this.domainLabel,
    this.accentColor,
  });

  final String title;
  final String? subtitle;
  final IconData icon;
  final String? domainLabel;
  final Color? accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final egeo = context.egeo;
    final theme = Theme.of(context);
    final effectiveAccent = accentColor ?? egeo.accent;

    return Semantics(
      link: true,
      button: true,
      label: '$title${subtitle != null ? ', $subtitle' : ''}. Abrir enlace externo.',
      child: Container(
        constraints: const BoxConstraints(minHeight: 62),
        decoration: BoxDecoration(
          color: egeo.surface,
          borderRadius: BorderRadius.circular(EgeoMetrics.radiusMd),
          border: Border.all(
            color: egeo.isHighContrast ? effectiveAccent : egeo.surfaceBorder,
            width: egeo.isHighContrast ? 1.8 : 1.0,
          ),
          boxShadow: egeo.cardShadow,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(EgeoMetrics.radiusMd),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            splashColor: effectiveAccent.withValues(alpha: 0.14),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: egeo.isHighContrast
                          ? effectiveAccent
                          : effectiveAccent.withValues(alpha: egeo.isDark ? 0.22 : 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      icon,
                      size: 22,
                      color: egeo.isHighContrast ? Colors.white : effectiveAccent,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium,
                        ),
                        if (subtitle != null || domainLabel != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle ?? domainLabel!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: egeo.textMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: egeo.surfaceSubtle,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: egeo.surfaceBorder,
                        width: egeo.isHighContrast ? 1.4 : 0.8,
                      ),
                    ),
                    child: Icon(
                      Icons.open_in_new_rounded,
                      size: 18,
                      color: effectiveAccent,
                    ),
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
