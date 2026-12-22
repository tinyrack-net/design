import 'package:material_ui/material_ui.dart';

import '../tokens.dart';
import '../types.dart';

double scaledLabelLine(BuildContext context, TRUiSize size) {
  final font = TRControlMetrics.fontSizeOf(size);
  final scale = MediaQuery.textScalerOf(context).scale(font) / font;
  return (TRControlMetrics.lineHeightOf(size) * scale).ceilToDouble();
}

/// Retain the normal target until the line no longer clears the focus stroke.
/// Icon-only targets and embedded editors have their own sizing contracts.
double singleLineHeight(BuildContext context, TRUiSize size) {
  final height = TRControlMetrics.heightOf(size);
  final required =
      scaledLabelLine(context, size) + 2 * TRControlMetrics.focusWidth;
  return required > height ? required : height;
}

/// Aligns an embedded editor with adjacent controls while keeping its typography.
class EmbeddedEditorScope extends InheritedWidget {
  const EmbeddedEditorScope({
    required this.inset,
    this.rowHeight,
    required this.scrollController,
    required super.child,
    super.key,
  });
  final ScrollController scrollController;
  final double? inset;

  /// Adaptive editors share a square action row. Use its height and mirror
  /// the glyph inset on both sides, without standalone field corrections.
  final double? rowHeight;

  @override
  bool updateShouldNotify(EmbeddedEditorScope oldWidget) =>
      rowHeight != oldWidget.rowHeight ||
      inset != oldWidget.inset ||
      scrollController != oldWidget.scrollController;
}

/// Shared directional rails for field decorations. Both glyph centres are
/// half a control height from the frame. An action occupies the full square
/// instead of adding a second inset around its own target.
class TRFieldLayout {
  const TRFieldLayout(this.size);
  final TRUiSize size;
  double get height => TRControlMetrics.heightOf(size);
  double get inline => TRControlMetrics.inlinePaddingOf(size);
  double get gap => TRControlMetrics.labelGapOf(size);
  double get inset => TRControlMetrics.iconInsetOf(size);
  double get glyph => TRControlMetrics.iconSizeOf(size);

  Widget slot(
    Widget child, {
    required bool leading,
    bool flush = false,
    bool materialPrefix = false,
  }) {
    final edge = flush ? 0.0 : inset;
    // Material 3 adds prefixToInputGap after the prefix itself.
    final inner = flush
        ? TRControlMetrics.gapOf(size)
        : gap - (materialPrefix ? TRSpacing.extraSmall : 0);
    return Padding(
      padding: EdgeInsetsDirectional.only(
        start: leading ? edge : inner,
        end: leading ? inner : edge,
      ),
      child: IconTheme.merge(
        data: IconThemeData(size: glyph),
        child: child,
      ),
    );
  }
}
