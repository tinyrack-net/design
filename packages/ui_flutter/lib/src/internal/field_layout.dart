import 'package:material_ui/material_ui.dart';

import '../tokens.dart';
import '../types.dart';

/// The containing surface owns the insets and minimum target of this editor.
class FramedTextArea extends InheritedWidget {
  const FramedTextArea({required super.child, super.key});

  @override
  bool updateShouldNotify(FramedTextArea oldWidget) => false;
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
