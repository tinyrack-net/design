import '../../types.dart' show TRTextVariant;
import 'package:material_ui/material_ui.dart';

import '../../generated/tokens.g.dart';
import '../../internal/disclosure.dart';
import '../../internal/row_surface.dart';
import '../../theme.dart';
import '../../tokens.dart';
import '../../ui_density.dart';
import '../card/card.dart' show TRDividedRows;

/// The edge of an adjacent surface a [TRCollapsible] visually attaches to.
///
/// An attached edge squares its corners and drops its border side, so the
/// collapsible reads as one surface with the neighbor that provides that
/// border — a drawer sitting on top of a card, for instance.
enum TRCollapsibleAttachedEdge {
  /// Free-standing: all four corners rounded, border on every side.
  none,

  /// Flush against a surface above: square top corners, no top border.
  top,

  /// Flush against a surface below: square bottom corners, no bottom border.
  bottom,
}

// @tinyrack-preview collapsible
/// A standalone bordered panel that expands to reveal its content, for use
/// between form fields or on its own.
///
/// Inside a list (TRSettingsForm, TRListCard, TRDividedRows or
/// TRNavigationGroup) use TRDisclosureRow instead; a panel there stacks a
/// border inside the list surface. The header shares the row label, chevron,
/// focus and keyboard behavior of TRDisclosureRow.
class TRCollapsible extends StatefulWidget {
  const TRCollapsible({
    required this.trigger,
    required this.content,
    this.description,
    this.open,
    this.defaultOpen = false,
    this.onOpenChange,
    this.disabled = false,
    this.attachedEdge = TRCollapsibleAttachedEdge.none,
    super.key,
  });

  final Widget trigger;

  /// Optional secondary line inside the same accessible, clickable header.
  /// Pass non-interactive content; the header owns spacing and typography.
  final Widget? description;

  /// Direct [TRDividedRows] own the inner width. Each field keeps its
  /// label inset, focus, semantics and pointer feedback inside that row.
  final Widget content;
  final bool? open;
  final bool defaultOpen;
  final ValueChanged<bool>? onOpenChange;
  final bool disabled;

  /// The adjacent-surface edge this panel sits flush against.
  final TRCollapsibleAttachedEdge attachedEdge;

  @override
  State<TRCollapsible> createState() => _TRCollapsibleState();
}

class _TRCollapsibleState extends State<TRCollapsible> {
  late bool _uncontrolledOpen = widget.defaultOpen;

  @override
  Widget build(BuildContext context) {
    assert(
      RowListScope.kindOf(context) == null,
      'TRCollapsible is a standalone panel. Inside TRSettingsForm, '
      'TRListCard, TRDividedRows or TRNavigationGroup use TRDisclosureRow.',
    );
    final colors = context.tinyrackTheme;
    final size = TRUiDensityScope.resolveSize(context, null);
    final open = widget.open ?? _uncontrolledOpen;
    final interactive = !widget.disabled;

    void toggle() {
      if (!interactive) return;
      final next = !open;
      if (widget.open == null) setState(() => _uncontrolledOpen = next);
      widget.onOpenChange?.call(next);
    }

    final border = BorderSide(
      color: colors.border,
      width: TRGeneratedBorders.defaultWidth,
    );
    final corner = Radius.circular(TRRadii.of(context).lg);
    final attachedTop = widget.attachedEdge == TRCollapsibleAttachedEdge.top;
    final attachedBottom =
        widget.attachedEdge == TRCollapsibleAttachedEdge.bottom;
    final radius = BorderRadius.vertical(
      top: attachedTop ? Radius.zero : corner,
      bottom: attachedBottom ? Radius.zero : corner,
    );
    final inner = BorderRadius.vertical(
      top: attachedTop
          ? Radius.zero
          : Radius.circular(
              TRRadii.of(context).lg - TRGeneratedBorders.defaultWidth,
            ),
      bottom: attachedBottom || open
          ? Radius.zero
          : Radius.circular(
              TRRadii.of(context).lg - TRGeneratedBorders.defaultWidth,
            ),
    );
    final inset = TRSpacing.of(context).lg;
    final rows = widget.content is TRDividedRows;
    final innerBottom = attachedBottom
        ? Radius.zero
        : Radius.circular(
            TRRadii.of(context).lg - TRGeneratedBorders.defaultWidth,
          );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(
          top: attachedTop ? BorderSide.none : border,
          left: border,
          right: border,
          bottom: attachedBottom ? BorderSide.none : border,
        ),
        borderRadius: radius,
      ),
      child: Padding(
        padding: EdgeInsets.only(
          left: TRGeneratedBorders.defaultWidth,
          right: TRGeneratedBorders.defaultWidth,
          top: attachedTop ? 0 : TRGeneratedBorders.defaultWidth,
          bottom: attachedBottom ? 0 : TRGeneratedBorders.defaultWidth,
        ),
        child: Semantics(
          container: true,
          explicitChildNodes: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              RowSurface(
                label: widget.trigger,
                description: widget.description,
                active: open,
                enabled: interactive,
                kind: RowKind.leaf,
                cardInset: inset,
                radius: inner,
                disclosureOpen: open,
                showDisclosureIndicator: true,
                onPressed: toggle,
                uiSize: size,
              ),
              DisclosureRegion(
                open: open,
                child: DisclosureContentScope(
                  child: DecoratedBox(
                    decoration: BoxDecoration(border: Border(top: border)),
                    child: Padding(
                      padding: rows
                          ? const EdgeInsets.only(
                              top: TRGeneratedBorders.defaultWidth,
                            )
                          : EdgeInsets.all(inset),
                      child: DefaultTextStyle.merge(
                        style: TRTypography.resolve(
                          context,
                          TRTextVariant.bodySm,
                        ).copyWith(color: colors.textMuted),
                        child: rows
                            ? ClipRRect(
                                borderRadius: BorderRadius.only(
                                  bottomLeft: innerBottom,
                                  bottomRight: innerBottom,
                                ),
                                child: DisclosureRail(
                                  inset,
                                  child: widget.content,
                                ),
                              )
                            : widget.content,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
