// The row of actions under a diagram: cells of a form, each an icon with its name, separated by rules. One row on
// a phone; two when the labels do not fit (very large text).
import 'package:material_ui/material_ui.dart';

import 'icons.dart';
import 'theme.dart';
import 'tokens.dart';

/// Least height of a cell.
const double toolHeight = 56;

/// One action of a [ToolRow].
@immutable
class Tool {
  const Tool({
    required this.id,
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.onTap,
    this.toggled,
    this.primary = false,
  });

  /// Key of the cell (`ValueKey(id)`).
  final String id;
  final AppIconData icon;

  /// The short name under the icon.
  final String label;

  /// The whole action: the tooltip and what a screen reader says.
  final String tooltip;

  /// Null disables the cell.
  final VoidCallback? onTap;

  /// For an on/off action (compare with the original, view from Black): filled while on.
  final bool? toggled;

  /// The main action of the block: filled with the ballpoint blue.
  final bool primary;
}

class ToolRow extends StatelessWidget {
  const ToolRow({super.key, required this.tools});

  final List<Tool> tools;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = context.app.tool;
    final scaler = MediaQuery.textScalerOf(context);
    return LayoutBuilder(
      builder: (context, c) {
        var widest = 0.0;
        for (final t in tools) {
          final painter = TextPainter(
            text: TextSpan(text: t.label, style: style),
            textDirection: TextDirection.ltr,
            textScaler: scaler,
            maxLines: 1,
          )..layout();
          if (painter.width > widest) widest = painter.width;
          painter.dispose();
        }
        // The labels must fit: one row when they do, two otherwise.
        final oneRow = widest + Space.xs <= c.maxWidth / tools.length;
        final perRow = oneRow ? tools.length : (tools.length / 2).ceil();
        final rows = [
          for (var i = 0; i < tools.length; i += perRow)
            tools.sublist(i, (i + perRow).clamp(0, tools.length)),
        ];
        final line = BorderSide(color: scheme.outlineVariant);
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final row in rows)
              DecoratedBox(
                decoration: BoxDecoration(border: Border(top: line)),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < perRow; i++)
                        Expanded(
                          child: i < row.length
                              ? DecoratedBox(
                                  decoration: BoxDecoration(
                                    border: Border(
                                      left: i == 0 ? BorderSide.none : line,
                                    ),
                                  ),
                                  child: _ToolCell(tool: row[i]),
                                )
                              : const SizedBox.shrink(),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ToolCell extends StatelessWidget {
  const _ToolCell({required this.tool});

  final Tool tool;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final on = tool.toggled ?? false;
    final enabled = tool.onTap != null;
    final Color? fill = tool.primary
        ? scheme.primary
        : on
        ? scheme.primaryContainer
        : null;
    final Color color = tool.primary
        ? scheme.onPrimary
        : on
        ? scheme.onPrimaryContainer
        : scheme.onSurface;
    final fg = enabled ? color : scheme.onSurface.withValues(alpha: 0.38);
    // One node, as an IconButton is: the name is the tooltip (the short label under the icon is for the eyes), and
    // the InkWell keeps its focus and tap actions.
    return MergeSemantics(
      child: Semantics(
        button: true,
        enabled: enabled,
        toggled: tool.toggled,
        child: Tooltip(
          message: tool.tooltip,
          child: Ink(
            color: fill,
            child: InkWell(
              key: ValueKey(tool.id),
              onTap: tool.onTap,
              focusColor: color.withValues(alpha: 0.2),
              hoverColor: color.withValues(alpha: 0.08),
              child: ExcludeSemantics(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: toolHeight),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: Space.xs + 2),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppIcon(tool.icon, size: 20, color: fg),
                        const SizedBox(height: 3),
                        Text(
                          tool.label,
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.fade,
                          style: context.app.tool.copyWith(color: fg),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
