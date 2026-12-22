import 'package:flutter/widgets.dart';

import '../tokens.dart';
import '../types.dart';
import '../ui_density.dart';
import 'field_layout.dart';

/// Only a surface that already owns a gutter opts its action slot in.
/// This affects paint, never the button's layout, semantics or hit bounds.
class FramedActions extends InheritedWidget {
  const FramedActions({required super.child, super.key});

  /// A text-only compact dialog needs less separation than a full-size
  /// decision surface; preserve the small dialog's existing footprint.
  static double gap(BuildContext context) =>
      TRUiDensityScope.resolveSize(context, null) == TRUiSize.md
      ? TRSpacing.small
      : TRSpacing.medium;

  static double paintInset(BuildContext context, TRUiSize size) {
    if (context.dependOnInheritedWidgetOfExactType<FramedActions>() == null) {
      return 0;
    }
    final target = TRControlMetrics.heightOf(size);
    final face = TRControlMetrics.heightOf(size.compactStep);
    // At large text scales let the full target paint before clipping a line.
    final required =
        scaledLabelLine(context, size) + 2 * TRControlMetrics.focusWidth;
    return ((target - required) / 2).clamp(0.0, (target - face) / 2);
  }

  @override
  bool updateShouldNotify(FramedActions oldWidget) => false;
}
