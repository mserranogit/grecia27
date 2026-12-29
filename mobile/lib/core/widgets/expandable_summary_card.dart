import 'package:material_ui/material_ui.dart';

import '../../app/theme/egeo_tokens.dart';

/// Tarjeta con resumen breve y escaneable por defecto + botón grande desplegable
/// «Ver detalle completo» para acceder a toda la información de la versión web.
class ExpandableSummaryCard extends StatefulWidget {
  const ExpandableSummaryCard({
    super.key,
    required this.title,
    required this.summary,
    this.expandedChild,
    this.expandedText,
    this.leadingIcon,
    this.headerTrailing,
    this.highlights = const [],
    this.expandLabel = 'Ver detalle completo',
    this.collapseLabel = 'Ocultar detalle',
    this.initiallyExpanded = false,
    this.footer,
  }) : assert(
          expandedChild != null || expandedText != null,
          'Indica expandedChild o expandedText.',
        );

  final String title;
  final String summary;
  final Widget? expandedChild;
  final String? expandedText;
  final IconData? leadingIcon;
  final Widget? headerTrailing;
  final List<String> highlights;
  final String expandLabel;
  final String collapseLabel;
  final bool initiallyExpanded;
  final Widget? footer;

  @override
  State<ExpandableSummaryCard> createState() => _ExpandableSummaryCardState();
}

class _ExpandableSummaryCardState extends State<ExpandableSummaryCard> {
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = widget.initiallyExpanded;
  }

  void _toggle() => setState(() => _expanded = !_expanded);

  @override
  Widget build(BuildContext context) {
    final egeo = context.egeo;
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: egeo.surface,
        borderRadius: BorderRadius.circular(EgeoMetrics.radiusLg),
        border: Border.all(color: egeo.surfaceBorder, width: egeo.borderWidth),
        boxShadow: egeo.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (widget.leadingIcon != null) ...[
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: egeo.isHighContrast
                              ? egeo.brandGradientStart
                              : egeo.accent.withValues(alpha: egeo.isDark ? 0.22 : 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          widget.leadingIcon,
                          size: 22,
                          color: egeo.isHighContrast ? Colors.white : egeo.accent,
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: Text(
                        widget.title,
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    if (widget.headerTrailing != null) ...[
                      const SizedBox(width: 8),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 136),
                        child: widget.headerTrailing!,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  widget.summary,
                  style: theme.textTheme.bodyMedium?.copyWith(color: egeo.textMain),
                ),
                if (widget.highlights.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  ...widget.highlights.map(
                    (point) => Padding(
                      padding: const EdgeInsets.only(bottom: 5),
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
                            child: Text(
                              point,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: egeo.textMain,
                                height: 1.38,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                AnimatedCrossFade(
                  duration: const Duration(milliseconds: 220),
                  crossFadeState:
                      _expanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
                  firstChild: const SizedBox(width: double.infinity),
                  secondChild: Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: egeo.surfaceSubtle,
                        borderRadius: BorderRadius.circular(EgeoMetrics.radiusMd),
                        border: Border.all(
                          color: egeo.surfaceBorder,
                          width: egeo.isHighContrast ? 1.4 : 0.8,
                        ),
                      ),
                      child: widget.expandedChild ??
                          Text(
                            widget.expandedText!,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: egeo.textMain,
                              height: 1.55,
                            ),
                          ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(color: egeo.surfaceBorder, height: 1),
          Material(
            color: _expanded ? egeo.surfaceSubtle : Colors.transparent,
            child: InkWell(
              onTap: _toggle,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: EgeoMetrics.minTouchTarget + 2),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          _expanded ? widget.collapseLabel : widget.expandLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'PlusJakartaSans',
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: egeo.accent,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      AnimatedRotation(
                        turns: _expanded ? 0.5 : 0.0,
                        duration: const Duration(milliseconds: 200),
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 24,
                          color: egeo.accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (widget.footer != null) ...[
            Divider(color: egeo.surfaceBorder, height: 1),
            Padding(
              padding: const EdgeInsets.all(14),
              child: widget.footer!,
            ),
          ],
        ],
      ),
    );
  }
}
