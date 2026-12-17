import 'package:flutter/widgets.dart';

import 'types.dart';

/// Supplies semantic control, typography, indicator, and surface defaults to a
/// subtree.
///
/// Products choose where a density applies. Components keep their standard
/// geometry unless the product opts a subtree into comfortable density.
/// Flutter-rendered popup rows preserve the anchor's density through overlays,
/// using [TRUiSize.sm] for standard and [TRUiSize.lg] for comfortable.
class TRUiDensityScope extends InheritedWidget {
  /// Creates a UI-density scope.
  const TRUiDensityScope({
    this.density = TRUiDensity.standard,
    this.controlSize,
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
  /// same height. Typography, card padding and popup rows still follow
  /// [density]; an explicit `uiSize` on a component still wins.
  final TRUiSize? controlSize;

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
      density != oldWidget.density || controlSize != oldWidget.controlSize;
}
