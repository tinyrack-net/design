import 'package:material_ui/material_ui.dart';

import '../../generated/tokens.g.dart';
import '../../theme.dart';
import '../../types.dart';
import '../../ui_density.dart';

// @tinyrack-preview badge
/// A compact semantic status label.
class TRBadge extends StatelessWidget {
  const TRBadge({
    required this.child,
    this.variant = TRStatusVariant.neutral,
    this.uiSize,
    super.key,
  });

  final Widget child;
  final TRStatusVariant variant;
  final TRVisualSize? uiSize;

  @override
  Widget build(BuildContext context) {
    final uiSize = TRUiDensityScope.resolveVisualSize(context, this.uiSize);
    final colors = context.tinyrackTheme;
    final borderWidth = TRGeneratedBorders.defaultWidth;
    final vertical = switch (uiSize) {
      TRVisualSize.sm => TRGeneratedSpacing.size3xs * 2 + borderWidth,
      TRVisualSize.md => TRGeneratedSpacing.size3xs * 3 + borderWidth,
      TRVisualSize.lg => TRGeneratedSpacing.xs + borderWidth,
      TRVisualSize.xl => TRGeneratedSpacing.sm + borderWidth,
    };
    final horizontal = switch (uiSize) {
      TRVisualSize.sm => TRGeneratedSpacing.xs + borderWidth,
      TRVisualSize.md => TRGeneratedSpacing.sm + borderWidth,
      TRVisualSize.lg => TRGeneratedControlMetrics.lgGap + borderWidth,
      TRVisualSize.xl => TRGeneratedControlMetrics.xlGap + borderWidth,
    };
    final fontSize = switch (uiSize) {
      TRVisualSize.sm => TRGeneratedTypographySizes.size2xs,
      TRVisualSize.md => TRGeneratedTypographySizes.xs,
      TRVisualSize.lg => TRGeneratedTypographySizes.sm,
      TRVisualSize.xl => TRGeneratedTypographySizes.md,
    };
    final locale = Localizations.localeOf(context).languageCode;
    final letterSpacing = switch ((uiSize, locale)) {
      (TRVisualSize.md, 'en') =>
        TRGeneratedBorders.defaultWidth / TRGeneratedSpacing.xs,
      (TRVisualSize.lg, 'en') =>
        -TRGeneratedBorders.defaultWidth / TRGeneratedSpacing.xs,
      (TRVisualSize.lg, 'ko') =>
        -TRGeneratedBorders.defaultWidth +
            TRGeneratedBorders.defaultWidth / TRGeneratedSpacing.md,
      (TRVisualSize.xl, 'en' || 'ko') => TRGeneratedTypographyTracking.none,
      _ =>
        TRGeneratedBorders.defaultWidth /
            (TRGeneratedSpacing.sm - TRGeneratedBorders.defaultWidth),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        // A borderless tag stays distinct from the round, pressable controls.
        color: variant == TRStatusVariant.neutral
            ? colors.surfaceSelected
            : colors.surfaceForStatus(variant, subtle: true),
        borderRadius: const BorderRadius.all(
          Radius.circular(TRGeneratedRadii.sm),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: horizontal,
          vertical: vertical,
        ),
        child: DefaultTextStyle.merge(
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: variant == TRStatusVariant.neutral
                ? colors.textMuted
                : colors.foregroundForStatus(variant),
            fontSize: fontSize,
            fontWeight: TRGeneratedFontWeights.medium,
            height: TRGeneratedTypographyLineHeights.xs,
            letterSpacing: letterSpacing,
          ),
          child: TRUiDensityScope.of(context) == TRUiDensity.comfortable
              ? IconTheme.merge(
                  data: IconThemeData(size: uiSize.iconSize),
                  child: child,
                )
              : child,
        ),
      ),
    );
  }
}
