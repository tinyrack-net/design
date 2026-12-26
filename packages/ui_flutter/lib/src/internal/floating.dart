import 'package:material_ui/material_ui.dart';

import '../generated/tokens.g.dart';
import '../theme.dart';

/// Every surface that floats above a page belongs to one family. The family,
/// not the component or its caller, decides the frame. Tooltips are the single
/// exception: they keep an inverse label because they never hold content.
enum TRFloatingFamily {
  /// Menus, selects, popovers and other layers attached to a trigger.
  anchored,

  /// Dialogs, alert dialogs and sheets above a scrim.
  modal,

  /// Toasts, snackbars and notifications.
  feedback,
}

/// Keeps quiet fills visible on a floating surface. In dark mode that surface
/// already uses the muted fill, so the whole ladder moves one step further up:
/// a muted row must still answer hover, selection and press.
/// Applying it twice, as nested layers do, changes nothing.
class TRFloatingContent extends StatelessWidget {
  const TRFloatingContent({required this.child, super.key});

  final Widget child;

  static bool isRaised(TinyrackThemeData colors) =>
      colors.surfaceFloating != colors.surface &&
      colors.surfaceMuted != colors.surfaceFloating;

  /// Resting edge of a framed control, one step stronger on a raised surface.
  static Color controlEdgeOf(TinyrackThemeData colors, Color resting) =>
      isRaised(colors) ? colors.borderStrong : resting;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.tinyrackTheme;
    final generated = theme.brightness == Brightness.light
        ? TRGeneratedColors.light
        : TRGeneratedColors.dark;
    return Theme(
      data: colors.surfaceMuted != colors.surfaceFloating
          ? theme
          : theme.copyWith(
              extensions: [
                for (final extension in theme.extensions.values)
                  if (extension is! TinyrackThemeData) extension,
                colors.copyWith(
                  surfaceMuted: generated.surfaceFloatingMuted,
                  surfaceHover: generated.surfaceFloatingHover,
                  surfaceSelected: generated.surfaceFloatingSelected,
                  surfacePressed: generated.surfaceFloatingPressed,
                ),
              ],
            ),
      child: child,
    );
  }
}

/// The Flutter owner of floating fills, edges, corners and shadows.
///
/// The Web owner is `packages/ui_web/src/internal/layer-parts.css`. Both read
/// the same tokens; `scripts/floating-language.test.ts` keeps them together.
abstract final class TRFloatingStyles {
  /// Content inset of a modal, before its border.
  static const modalInset = TRGeneratedMeasurements.floatingInsetModal;

  /// Content inset of an anchored layer that holds prose or controls.
  static const anchoredInset = TRGeneratedMeasurements.floatingInsetAnchored;

  /// Rows use the small radius inside a 4px inset, so an anchored corner of
  /// 10px stays concentric with them.
  static double radiusOf(TRFloatingFamily family) => switch (family) {
    TRFloatingFamily.anchored ||
    TRFloatingFamily.feedback => TRGeneratedMeasurements.floatingRadiusAnchored,
    TRFloatingFamily.modal => TRGeneratedMeasurements.floatingRadiusModal,
  };

  static BorderSide sideOf(BuildContext context) => BorderSide(
    color: context.tinyrackTheme.borderFloating,
    width: TRGeneratedBorders.defaultWidth,
  );

  static Color fillOf(BuildContext context) =>
      context.tinyrackTheme.surfaceFloating;

  /// Title shared by dialogs, alert dialogs and sheets.
  static TextStyle modalTitleOf(BuildContext context) =>
      TRGeneratedTextStyles.headingSm.copyWith(
        color: context.tinyrackTheme.text,
        fontFamilyFallback: TRGeneratedFontFamilies.fallback,
      );

  /// Modal surfaces are separated by the scrim and carry no shadow.
  static BoxDecoration decorationOf(
    BuildContext context,
    TRFloatingFamily family,
  ) => BoxDecoration(
    color: fillOf(context),
    border: Border.fromBorderSide(sideOf(context)),
    borderRadius: BorderRadius.circular(radiusOf(family)),
    boxShadow: family == TRFloatingFamily.modal
        ? null
        : const [TRGeneratedShadows.overlay],
  );

  /// Clip for content painted inside [decorationOf].
  static BorderRadius innerRadiusOf(TRFloatingFamily family) =>
      BorderRadius.circular(radiusOf(family) - TRGeneratedBorders.defaultWidth);
}
