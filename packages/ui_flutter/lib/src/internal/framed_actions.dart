import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../tokens.dart';
import '../types.dart';
import '../ui_density.dart';
import 'field_layout.dart';
import 'optical.dart' show ghostClearance;

/// Chat cards have one label rail across steps. Symmetric ghost padding
/// keeps the action target inside the frame without indenting the body.
class RequestActions extends InheritedWidget {
  const RequestActions({required super.child, super.key});
  static double ghostInset(TRUiSize size) =>
      TRControlMetrics.ghostInsetOf(size.compactStep);
  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RequestActions>() != null;
  @override
  bool updateShouldNotify(RequestActions oldWidget) => false;
}

/// Settings cards keep one 16px content edge. A command's ink sits on that
/// edge while its target and whole focus ring stay inside the card.
class SettingsCommands extends InheritedWidget {
  const SettingsCommands({required super.child, super.key});

  static double ghostInset(TRUiSize size) => math.min(
    TRControlMetrics.ghostInsetOf(size),
    TRSpacing.large - ghostClearance,
  );

  /// Icon targets keep their full square. Only the painted face and its ring
  /// move inward when the square reaches closer to the edge than the ring.
  static double iconFaceInset(TRUiSize size) => math.max(
    0,
    TRControlMetrics.iconInsetOf(size) + ghostClearance - TRSpacing.large,
  );

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SettingsCommands>() != null;
  @override
  bool updateShouldNotify(SettingsCommands oldWidget) => false;
}

/// Only a surface that already owns a gutter opts its action slot in.
/// This affects paint, never the button's layout, semantics or hit bounds.
class FramedActions extends InheritedWidget {
  const FramedActions({required super.child, super.key}) : compactIcon = null;

  /// A fixed-size icon need not reserve a text line at large font scales.
  /// Keep the element tree stable when sliding across the composer rail.
  const FramedActions.icon({
    required super.child,
    required this.compactIcon,
    super.key,
  });
  final bool? compactIcon;

  /// A text-only compact dialog needs less separation than a full-size
  /// decision surface; preserve the small dialog's existing footprint.
  static double gap(BuildContext context) =>
      TRUiDensityScope.resolveSize(context, null) == TRUiSize.md
      ? TRSpacing.small
      : TRSpacing.medium;

  static double paintInset(BuildContext context, TRUiSize size) {
    final scope = context.dependOnInheritedWidgetOfExactType<FramedActions>();
    if (scope == null || scope.compactIcon == false) {
      return 0;
    }
    final target = TRControlMetrics.heightOf(size);
    final face = TRControlMetrics.heightOf(size.compactStep);
    if (scope.compactIcon == true) return (target - face) / 2;
    // At large text scales let the full target paint before clipping a line.
    final required =
        scaledLabelLine(context, size) + 2 * TRControlMetrics.focusWidth;
    return ((target - required) / 2).clamp(0.0, (target - face) / 2);
  }

  @override
  bool updateShouldNotify(FramedActions oldWidget) =>
      oldWidget.compactIcon != compactIcon;
}
