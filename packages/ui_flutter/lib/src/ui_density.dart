import 'package:flutter/widgets.dart';

import 'generated/tokens.g.dart';
import 'types.dart';

/// Supplies semantic control, typography, indicator, and surface defaults to a
/// subtree.
///
/// Products choose where a density applies. Components keep their standard
/// geometry unless the product opts a subtree into comfortable density.
/// Popup rows inherit the form control size through overlays.
class TRUiDensityScope extends InheritedWidget {
  /// Creates a UI-density scope.
  const TRUiDensityScope({
    this.density = TRUiDensity.standard,
    this.controlSize,
    this.popupSize,
    required super.child,
    super.key,
  });

  /// The semantic UI density for this subtree.
  final TRUiDensity density;

  /// Default size of every control in this subtree (fields, selects,
  /// buttons, icon buttons, menu triggers, ...), instead of the density's
  /// default (`md` for standard, `xl` for comfortable).
  ///
  /// One size for all controls keeps a field and the button beside it the
  /// same height. Popup rows use that same size even for a small trigger.
  /// Typography and card padding still follow [density].
  final TRUiSize? controlSize;

  /// Row size for floating choices and commands. This does not resize the
  /// field that opened the layer or reduce a bottom sheet's touch targets.
  /// When omitted, popup rows continue to inherit [controlSize].
  final TRUiSize? popupSize;
  static TRUiSize popupSizeOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<TRUiDensityScope>()
          ?.popupSize ??
      resolveSize(context, null);

  /// The nearest scope's control size override, if any.
  static TRUiSize? controlSizeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<TRUiDensityScope>()
      ?.controlSize;

  /// Returns the nearest density, defaulting to [TRUiDensity.standard].
  static TRUiDensity of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TRUiDensityScope>()?.density ??
      TRUiDensity.standard;

  /// Resolves an optional component size against the nearest scope.
  static TRUiSize resolveSize(BuildContext context, TRUiSize? explicitSize) {
    if (explicitSize != null) return explicitSize;
    final scope = context
        .dependOnInheritedWidgetOfExactType<TRUiDensityScope>();
    return scope?.controlSize ??
        switch (scope?.density ?? TRUiDensity.standard) {
          TRUiDensity.standard => TRUiSize.md,
          TRUiDensity.comfortable => TRUiSize.xl,
        };
  }

  /// Display components inherit control density unless explicitly sized.
  static TRVisualSize resolveVisualSize(
    BuildContext context,
    TRVisualSize? size,
  ) => size ?? resolveSize(context, null).visual;

  /// Minimum interactive extent in each axis, independent of visual size.
  /// Standard leaves each component's existing hit geometry unchanged.
  static double minimumTargetOf(BuildContext context) =>
      of(context) == TRUiDensity.comfortable
      ? TRGeneratedControlMetrics.xlHeight
      : 0;

  /// Secondary commands retain comfortable touch targets on phones.
  static TRUiSize secondaryActionSize(BuildContext context) =>
      of(context) == TRUiDensity.comfortable ? TRUiSize.xl : TRUiSize.md;

  /// Resolves optional card padding against the nearest density.
  static TRCardPadding resolveCardPadding(
    BuildContext context,
    TRCardPadding? explicitPadding,
  ) =>
      explicitPadding ??
      switch (of(context)) {
        TRUiDensity.standard => TRCardPadding.md,
        TRUiDensity.comfortable => TRCardPadding.lg,
      };

  @override
  bool updateShouldNotify(TRUiDensityScope oldWidget) =>
      density != oldWidget.density ||
      controlSize != oldWidget.controlSize ||
      popupSize != oldWidget.popupSize;
}
