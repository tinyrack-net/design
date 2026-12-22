import 'package:material_ui/material_ui.dart';

import '../components/button/button_widget.dart';
import '../components/menu/menu.dart';
import '../tokens.dart';
import '../types.dart';
import '../ui_density.dart';

/// Reclaim only space owned by the parent. Never shrink, translate, or clip
/// a hit target, even when its transparent margin exceeds the available rail.
double edgePadding(double inset, double opticalInset) =>
    (inset - opticalInset).clamp(0.0, inset);

/// Transparent margin between a standard control and its resting content.
/// Only look through known horizontal action groups, never arbitrary wrappers
/// or the contents of a menu. Unknown widgets align by their surface.
double opticalInset(BuildContext context, Widget? child, {bool start = false}) {
  double icon(TRUiSize? size) =>
      TRControlMetrics.iconInsetOf(TRUiDensityScope.resolveSize(context, size));
  double group(List<Widget> children, TextDirection? direction) {
    final reversed =
        direction != null && direction != Directionality.of(context);
    final first = start != reversed;
    return opticalInset(
      context,
      first ? children.firstOrNull : children.lastOrNull,
      start: start,
    );
  }

  return switch (child) {
    TRIconButton(appearance: TRAppearance.ghost) => icon(child.uiSize),
    final TRGhostIconSlot slot => icon(slot.ghostIconSize(context)),
    TRMenu(label: != null) => icon(child.uiSize),
    TRButton(appearance: TRAppearance.ghost) => TRControlMetrics.buttonInsetOf(
      TRUiDensityScope.resolveSize(context, child.uiSize),
    ),
    Row() => group(child.children, child.textDirection),
    Wrap(direction: Axis.horizontal) => group(
      child.children,
      child.textDirection,
    ),
    _ => 0,
  };
}
