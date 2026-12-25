import 'package:material_ui/material_ui.dart';

import '../components/button/button.dart';
import '../components/menu/menu.dart';
import '../components/tooltip/tooltip.dart';
import '../tokens.dart';
import '../generated/tokens.g.dart';
import '../types.dart';
import '../ui_density.dart';
import 'framed_actions.dart';

/// Reclaim only space owned by the parent. Never shrink, translate, or clip
/// a hit target, even when its transparent margin exceeds the available rail.
double edgePadding(double inset, double opticalInset) =>
    (inset - opticalInset).clamp(0.0, inset);

/// A framed surface owns a common content rail. Keep the whole focus ring
/// and an additional clear line between each target and the inner frame.
const ghostClearance =
    TRControlMetrics.focusWidth +
    TRControlMetrics.focusOffset +
    TRGeneratedSpacing.size2xs;

double surfaceRail(
  double base,
  Iterable<double> offsets, {
  bool paintedBorder = false,
}) {
  final clearance =
      ghostClearance + (paintedBorder ? TRControlMetrics.borderWidth : 0);
  var rail = base;
  for (final offset in offsets) {
    if (offset > 0 && offset + clearance > rail) rail = offset + clearance;
  }
  return rail;
}

/// Outer padding and residual body padding for panels with a separate footer.
/// Their sum is the same on both sides, even for mixed ghost/solid actions.
class ActionRail {
  ActionRail(BuildContext context, Widget? actions, double base) {
    final start = opticalInset(context, actions, start: true);
    final end = opticalInset(context, actions);
    final rail = surfaceRail(base, [start, end]);
    outer = EdgeInsetsDirectional.only(start: rail - start, end: rail - end);
    inner = EdgeInsetsDirectional.only(start: start, end: end);
  }
  late final EdgeInsetsDirectional outer, inner;
  Widget content(Widget child) =>
      inner.horizontal == 0 ? child : Padding(padding: inner, child: child);
}

/// Transparent margin between a standard control and its resting content.
/// Only look through known horizontal action groups, never arbitrary wrappers
/// or the contents of a menu. Unknown widgets align by their surface.
/// [settings] measures a command that is laid out inside [SettingsCommands].
double opticalInset(
  BuildContext context,
  Widget? child, {
  bool start = false,
  bool settings = false,
}) {
  double icon(TRUiSize? size) =>
      TRControlMetrics.iconInsetOf(TRUiDensityScope.resolveSize(context, size));
  double text(TRUiSize? size) {
    final resolved = TRUiDensityScope.resolveSize(context, size);
    return settings
        ? SettingsCommands.ghostInset(resolved)
        : TRControlMetrics.ghostInsetOf(resolved);
  }

  double group(List<Widget> children, TextDirection? direction) {
    final reversed =
        direction != null && direction != Directionality.of(context);
    final first = start != reversed;
    return opticalInset(
      context,
      first ? children.firstOrNull : children.lastOrNull,
      start: start,
      settings: settings,
    );
  }

  if (child is Align) {
    final direction = Directionality.of(context);
    final left = start == (direction == TextDirection.ltr);
    if (child.alignment.resolve(direction).x != (left ? -1 : 1)) return 0;
    return opticalInset(context, child.child, start: start, settings: settings);
  }
  return switch (child) {
    Semantics() => opticalInset(
      context,
      child.child,
      start: start,
      settings: settings,
    ),
    Tooltip() => opticalInset(
      context,
      child.child,
      start: start,
      settings: settings,
    ),
    TRTooltip() => opticalInset(
      context,
      child.child,
      start: start,
      settings: settings,
    ),
    Flexible() => opticalInset(
      context,
      child.child,
      start: start,
      settings: settings,
    ),
    IgnorePointer() => opticalInset(
      context,
      child.child,
      start: start,
      settings: settings,
    ),
    Opacity() => opticalInset(
      context,
      child.child,
      start: start,
      settings: settings,
    ),
    TRSettingsAction(icon: != null) => icon(null),
    TRSettingsAction() => text(null),
    TRIconButton(appearance: TRAppearance.ghost) => icon(child.uiSize),
    final TRGhostIconSlot slot => icon(slot.ghostIconSize(context)),
    TRMenu(label: != null, primaryAction: null) => icon(child.uiSize),
    TRButton(appearance: TRAppearance.ghost) => text(child.uiSize),
    Row() => group(child.children, child.textDirection),
    Wrap(direction: Axis.horizontal) => group(
      child.children,
      child.textDirection,
    ),
    _ => 0,
  };
}
