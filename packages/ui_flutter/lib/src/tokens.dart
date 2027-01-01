import 'package:material_ui/material_ui.dart';

import 'generated/tokens.g.dart';
import 'types.dart';
import 'ui_density.dart';

/// Platform-resolved spacing values in logical pixels.
abstract final class TRSpacing {
  /// Resolve visual metrics where they are rendered, including overlays.
  static TRResolvedSpacing of(BuildContext context) => TRResolvedSpacing._(
    TRUiDensityScope.of(context) == TRUiDensity.comfortable,
  );

  static const threeExtraSmall = TRGeneratedSpacing.size3xs;
  static const extraSmall = TRGeneratedSpacing.xs;
  static const small = TRGeneratedSpacing.sm;
  static const medium = TRGeneratedSpacing.md;
  static const large = TRGeneratedSpacing.lg;
  static const extraLarge = TRGeneratedSpacing.xl;
  static const twoExtraLarge = TRGeneratedSpacing.size2xl;
  static const threeExtraLarge = TRGeneratedSpacing.size3xl;
  static const fourExtraLarge = TRGeneratedSpacing.size4xl;
}

/// Platform-resolved corner radii in logical pixels.
abstract final class TRRadii {
  /// Resolve visual metrics where they are rendered, including overlays.
  static TRResolvedRadii of(BuildContext context) => TRResolvedRadii._(
    TRUiDensityScope.of(context) == TRUiDensity.comfortable,
  );

  static const extraSmall = Radius.circular(TRGeneratedRadii.xs);
  static const small = Radius.circular(TRGeneratedRadii.sm);
  static const medium = Radius.circular(TRGeneratedRadii.md);
  static const large = Radius.circular(TRGeneratedRadii.lg);
  static const extraLarge = Radius.circular(TRGeneratedRadii.xl);
  static const full = Radius.circular(TRGeneratedRadii.full);
}

/// Shared animation durations and curves.
abstract final class TRMotion {
  static const fast = TRGeneratedMotion.fast;
  static const normal = TRGeneratedMotion.normal;
  static const slow = TRGeneratedMotion.slow;
  static const number = TRGeneratedMotion.number;
  static const loading = TRGeneratedMotion.loading;

  /// How long a toast stays on screen before it dismisses itself.
  ///
  /// A test that waits out a toast, or a surface that schedules work alongside
  /// one, needs the same dwell time the component uses.
  static const toast = TRGeneratedMotion.toast;

  /// Short-lived confirmation without an error or required action.
  static const toastShort = TRGeneratedMotion.toastShort;

  /// How long an in-place confirmation, such as "Copied", replaces a
  /// command's label or glyph before it reverts.
  static const feedback = TRGeneratedMotion.feedback;
  static const standard = TRGeneratedMotion.standard;
  static const easeOut = TRGeneratedMotion.easeOut;
  static const linear = TRGeneratedMotion.linear;
}

/// Platform-resolved opacity values for product-owned effects.
abstract final class TROpacity {
  /// Opacity of the surface covering an active file-drop target.
  static const dropOverlay = TRGeneratedOpacity.dropOverlay;
}

/// Platform-resolved elevation shadows.
abstract final class TRShadows {
  static const raised = TRGeneratedShadows.raised;
  static const overlay = TRGeneratedShadows.overlay;
}

/// Viewport widths at which a responsive layout changes shape.
///
/// A layout deciding between a stacked and a side-by-side arrangement needs a
/// threshold. Reading it here keeps every surface reflowing at the same width
/// instead of at whichever literal each one happened to pick.
abstract final class TRBreakpoints {
  static const compact = TRGeneratedBreakpoints.adaptiveCompact;
  static const small = TRGeneratedBreakpoints.sm;
  static const extraLarge = TRGeneratedBreakpoints.xl;
}

/// Platform-resolved measurements used by Tinyrack surfaces and overlays.
abstract final class TRMeasurements {
  static const pageWidth = TRGeneratedLayerMetrics.appShellLgBreakpoint;
  static const overlayWidthLg = TRGeneratedMeasurements.overlayWidthLg;
  static const sidebarCompactWidth =
      TRGeneratedMeasurements.sidebarCompactWidth;
  static const previewStatusHeight =
      TRGeneratedMeasurements.previewStatusHeight;
  static const previewGestureHeight =
      TRGeneratedMeasurements.previewGestureHeight;
  static const previewGestureWidth =
      TRGeneratedMeasurements.previewGestureWidth;
  static const previewGestureThickness =
      TRGeneratedMeasurements.previewGestureThickness;
  static const compactPickerWidth = TRGeneratedMeasurements.compactPickerWidth;
  static const readingWidth = TRGeneratedMeasurements.readingWidth;
  static const inlinePanelWidth = TRGeneratedMeasurements.inlinePanelWidth;
  static const measureXs = TRGeneratedMeasurements.measureXs;
  static const measureSm = TRGeneratedMeasurements.measureSm;
  static const measureMd = TRGeneratedMeasurements.measureMd;
  static const measureLg = TRGeneratedMeasurements.measureLg;
  static const measureXl = TRGeneratedMeasurements.measureXl;

  /// Minimum usable extent of one child in a resizable split surface.
  static const splitPaneMinExtent = TRGeneratedMeasurements.splitPaneMinExtent;

  /// Distance a pointer travels before a press turns into a drag.
  ///
  /// Flutter starts a drag once a pointer passes its device hit slop, which is
  /// a single logical pixel for a mouse. A draggable control would then lose
  /// an ordinary click to the drag whenever the pointer drifted while the
  /// button was down, so a draggable surface raises the start distance to this
  /// value for precise pointers.
  static const dragStartDistance = TRGeneratedMeasurements.dragStartDistance;

  static const overlayWidthSm = TRGeneratedMeasurements.overlayWidthSm;
  static const overlayWidthMd = TRGeneratedMeasurements.overlayWidthMd;
  static const overlayInlineInset = TRGeneratedMeasurements.overlayInlineInset;
  static const overlayClosedScale = TRGeneratedMeasurements.overlayClosedScale;

  /// Resting height of a header bar.
  ///
  /// Shared by the application shell header and the pane header, so a header
  /// stacked above another and two headers sitting side by side agree without
  /// either one measuring the other. It is a resting height rather than a
  /// fixed one: a header whose content cannot fit, such as a wrapped title at
  /// an enlarged text scale, grows past it instead of clipping.
  static const headerHeight = TRGeneratedLayerMetrics.appShellHeaderHeight;
}

/// Platform-resolved geometry of a Tinyrack control at each [TRUiSize].
///
/// A layout that has to decide how many controls fit a width, or align its own
/// content to a control, needs the same numbers the controls are built from.
/// Reading them here keeps that arithmetic on the design system instead of on
/// a measurement or a copied literal.
abstract final class TRControlMetrics {
  static const accentWidth = TRGeneratedBorders.accentWidth;
  static const compactIcon = TRGeneratedControlMetrics.mdIconSize;
  static const largeIcon = TRGeneratedControlMetrics.lgIconSize;
  static const inlineIcon = TRGeneratedTypographySizes.lg;
  static const emblemIcon = TRGeneratedTypographySizes.size4xl;
  static const largeHeight = TRGeneratedControlMetrics.lgHeight;
  static double multilineHeightOf(TRUiSize size, int lines) =>
      heightOf(size) + (lines - 1) * lineHeightOf(size);

  /// Outer height, and the side of a square icon control.
  static double heightOf(TRUiSize size) => switch (size) {
    TRUiSize.md => TRGeneratedControlMetrics.mdHeight,
    TRUiSize.lg => TRGeneratedControlMetrics.lgHeight,
    TRUiSize.xl => TRGeneratedControlMetrics.xlHeight,
  };

  /// Inset between the control edge and its content, excluding the border.
  static double inlinePaddingOf(TRUiSize size) => switch (size) {
    TRUiSize.md => TRGeneratedControlMetrics.mdPaddingInline,
    TRUiSize.lg => TRGeneratedControlMetrics.lgPaddingInline,
    TRUiSize.xl => TRGeneratedControlMetrics.xlPaddingInline,
  };

  /// A ghost command has no painted border. Its label can therefore match
  /// the adjacent content rail without shrinking or shifting the hit target.
  static double ghostInsetOf(TRUiSize size) => inlinePaddingOf(size);

  /// Resting inline inset of a framed command, including its border.
  static double buttonInsetOf(TRUiSize size) =>
      inlinePaddingOf(size) + TRGeneratedBorders.defaultWidth;

  /// Centres a glyph on the axis of an adjacent square control.
  static double iconInsetOf(TRUiSize size) =>
      (heightOf(size) - iconSizeOf(size)) / 2;

  /// Gap from a leading glyph to field and navigation labels.
  static double labelGapOf(TRUiSize size) => switch (size) {
    TRUiSize.md => TRSpacing.small,
    TRUiSize.lg || TRUiSize.xl => TRSpacing.medium,
  };

  static double gapOf(TRUiSize size) => switch (size) {
    TRUiSize.md => TRGeneratedControlMetrics.mdGap,
    TRUiSize.lg => TRGeneratedControlMetrics.lgGap,
    TRUiSize.xl => TRGeneratedControlMetrics.xlGap,
  };

  /// Size of an icon rendered inside a control.
  static double iconSizeOf(TRUiSize size) => switch (size) {
    TRUiSize.md => TRGeneratedControlMetrics.mdIconSize,
    TRUiSize.lg => TRGeneratedControlMetrics.lgIconSize,
    TRUiSize.xl => TRGeneratedControlMetrics.xlIconSize,
  };

  /// Font size of the label of a control.
  static double fontSizeOf(TRUiSize size) => switch (size) {
    TRUiSize.md => TRGeneratedControlMetrics.mdFontSize,
    TRUiSize.lg => TRGeneratedControlMetrics.lgFontSize,
    TRUiSize.xl => TRGeneratedControlMetrics.xlFontSize,
  };

  /// Line height of the label of a control.
  static double lineHeightOf(TRUiSize size) => switch (size) {
    TRUiSize.md => TRGeneratedControlMetrics.mdLineHeight,
    TRUiSize.lg => TRGeneratedControlMetrics.lgLineHeight,
    TRUiSize.xl => TRGeneratedControlMetrics.xlLineHeight,
  };

  /// Width of the border a control draws, which adds to its outer width.
  static const borderWidth = TRGeneratedBorders.defaultWidth;

  /// Width of the ring drawn around a focused control.
  ///
  /// Thicker than [borderWidth], so a focused control reads as focused rather
  /// than as merely outlined. A composite drawing its own focus ring needs
  /// this to match the ring the controls beside it draw.
  static const focusWidth = TRGeneratedBorders.focusWidth;

  /// Gap between a control's edge and its focus ring.
  static const focusOffset = TRGeneratedBorders.focusOffset;

  /// Text style a control renders its label in.
  ///
  /// Measuring a label with anything else misreports its width, because the
  /// weight and tracking a control uses are not the ambient ones.
  static TextStyle labelStyleOf(TRUiSize size) => TextStyle(
    fontFamily: TRGeneratedFontFamilies.body,
    fontFamilyFallback: TRGeneratedFontFamilies.fallback,
    fontSize: fontSizeOf(size),
    fontWeight: TRGeneratedFontWeights.medium,
    height: lineHeightOf(size) / fontSizeOf(size),
    letterSpacing: TRGeneratedTypographyTracking.none,
  );
}

/// Platform-resolved typography roles without semantic foreground colors.
abstract final class TRTypography {
  static const bold = TRGeneratedFontWeights.bold;
  static const medium = TRGeneratedFontWeights.medium;

  /// Standard settings caption. System text scaling is applied by Text.
  static const settingsGroupLabel = TextStyle(
    fontFamily: TRGeneratedFontFamilies.body,
    fontFamilyFallback: TRGeneratedFontFamilies.fallback,
    fontSize: TRGeneratedTypographySizes.settingsGroupLabel,
    height: TRGeneratedTypographyLineHeights.settingsGroupLabel,
    fontWeight: TRGeneratedFontWeights.medium,
    letterSpacing: TRGeneratedTypographyTracking.none,
  );

  /// Comfortable controls use a larger caption on the same card edge.
  static TextStyle settingsGroupLabelOf(BuildContext context) =>
      TRUiDensityScope.of(context) == TRUiDensity.comfortable
      ? settingsGroupLabel.copyWith(
          fontSize: TRGeneratedTypographySizes.sm,
          height:
              TRGeneratedTypographyLineHeights.settingsGroupLabelComfortable,
        )
      : settingsGroupLabel;

  static const labelSize = TRGeneratedTypographySizes.sm;
  static const caption = TRGeneratedTextStyles.caption;
  static const label = TRGeneratedTextStyles.label;
  static const body = TRGeneratedTextStyles.body;
  static const bodySm = TRGeneratedTextStyles.bodySm;
  static const code = TRGeneratedTextStyles.code;

  /// Monospace reading copy, shared by inline and fenced code.
  static TextStyle readingCodeOf(BuildContext context) =>
      TRUiDensityScope.of(context) == TRUiDensity.comfortable
      ? code.copyWith(
          fontSize: TRGeneratedTypographySizes.readingCodeComfortable,
        )
      : code;
  static const headingSm = TRGeneratedTextStyles.headingSm;
  static const headingMd = TRGeneratedTextStyles.headingMd;
  static const headingLg = TRGeneratedTextStyles.headingLg;
  static const display = TRGeneratedTextStyles.display;
  static const displayLg = TRGeneratedTextStyles.displayLg;

  /// Resolves a typography role against the nearest UI density.
  static TextStyle resolve(BuildContext context, TRTextVariant variant) {
    final standard = switch (variant) {
      TRTextVariant.caption => caption,
      TRTextVariant.label => label,
      TRTextVariant.body => body,
      TRTextVariant.bodySm => bodySm,
      TRTextVariant.code => code,
      TRTextVariant.headingSm => headingSm,
      TRTextVariant.headingMd => headingMd,
      TRTextVariant.headingLg => headingLg,
      TRTextVariant.display => display,
      TRTextVariant.displayLg => displayLg,
    };
    if (TRUiDensityScope.of(context) == TRUiDensity.standard) return standard;
    final fontSize = switch (variant) {
      TRTextVariant.caption ||
      TRTextVariant.label => TRGeneratedTypographySizes.sm,
      TRTextVariant.bodySm ||
      TRTextVariant.code => TRGeneratedTypographySizes.md,
      TRTextVariant.body => TRGeneratedTypographySizes.lg,
      TRTextVariant.headingSm => TRGeneratedTypographySizes.xl,
      TRTextVariant.headingMd => TRGeneratedTypographySizes.size3xl,
      TRTextVariant.headingLg => TRGeneratedTypographySizes.size4xl,
      TRTextVariant.display ||
      TRTextVariant.displayLg => TRGeneratedTypographySizes.size6xl,
    };
    return standard.copyWith(
      fontSize: fontSize,
      letterSpacing: variant == TRTextVariant.label
          ? TRGeneratedTypographyTracking.lg * fontSize
          : standard.letterSpacing,
    );
  }
}

/// Semantic spacing for the nearest density. Layout breakpoints and
/// fixed strokes are deliberately not part of this interface.
final class TRResolvedSpacing {
  const TRResolvedSpacing._(this._comfortable);
  final bool _comfortable;
  double get size3xs => _comfortable
      ? TRGeneratedComfortableSpacing.size3xs
      : TRGeneratedSpacing.size3xs;
  double get size2xs => _comfortable
      ? TRGeneratedComfortableSpacing.size2xs
      : TRGeneratedSpacing.size2xs;
  double get xs =>
      _comfortable ? TRGeneratedComfortableSpacing.xs : TRGeneratedSpacing.xs;
  double get sm =>
      _comfortable ? TRGeneratedComfortableSpacing.sm : TRGeneratedSpacing.sm;
  double get md =>
      _comfortable ? TRGeneratedComfortableSpacing.md : TRGeneratedSpacing.md;
  double get lg =>
      _comfortable ? TRGeneratedComfortableSpacing.lg : TRGeneratedSpacing.lg;
  double get xl =>
      _comfortable ? TRGeneratedComfortableSpacing.xl : TRGeneratedSpacing.xl;
  double get size2xl => _comfortable
      ? TRGeneratedComfortableSpacing.size2xl
      : TRGeneratedSpacing.size2xl;
  double get size3xl => _comfortable
      ? TRGeneratedComfortableSpacing.size3xl
      : TRGeneratedSpacing.size3xl;
  double get bubbleInline => _comfortable
      ? TRGeneratedComfortableSpacing.bubbleInline
      : TRGeneratedSpacing.bubbleInline;
  double get bubbleBlock => _comfortable
      ? TRGeneratedComfortableSpacing.bubbleBlock
      : TRGeneratedSpacing.bubbleBlock;
  double get size4xl => _comfortable
      ? TRGeneratedComfortableSpacing.size4xl
      : TRGeneratedSpacing.size4xl;
}

/// Semantic radii for the nearest density. Layout breakpoints and
/// fixed strokes are deliberately not part of this interface.
final class TRResolvedRadii {
  const TRResolvedRadii._(this._comfortable);
  final bool _comfortable;
  double get xs =>
      _comfortable ? TRGeneratedComfortableRadii.xs : TRGeneratedRadii.xs;
  double get sm =>
      _comfortable ? TRGeneratedComfortableRadii.sm : TRGeneratedRadii.sm;
  double get md =>
      _comfortable ? TRGeneratedComfortableRadii.md : TRGeneratedRadii.md;
  double get lg =>
      _comfortable ? TRGeneratedComfortableRadii.lg : TRGeneratedRadii.lg;
  double get xl =>
      _comfortable ? TRGeneratedComfortableRadii.xl : TRGeneratedRadii.xl;
  double get full =>
      _comfortable ? TRGeneratedComfortableRadii.full : TRGeneratedRadii.full;
  double get chat =>
      _comfortable ? TRGeneratedComfortableRadii.chat : TRGeneratedRadii.chat;
}
