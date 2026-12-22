import 'package:material_ui/material_ui.dart';

import '../../generated/tokens.g.dart';
import '../../theme.dart';
import '../../types.dart';
import '../../ui_density.dart';

/// The corner treatment of a [TRAvatar].
enum TRAvatarShape { circle, square }

// @tinyrack-preview avatar
/// A circular or square identity badge with an image or fallback initials.
class TRAvatar extends StatelessWidget {
  const TRAvatar({
    this.image,
    this.fallback,
    this.shape = TRAvatarShape.circle,
    this.uiSize,
    super.key,
  });

  final ImageProvider? image;
  final String? fallback;
  final TRAvatarShape shape;
  final TRVisualSize? uiSize;

  @override
  Widget build(BuildContext context) {
    final uiSize = TRUiDensityScope.resolveVisualSize(context, this.uiSize);
    final colors = context.tinyrackTheme;
    final generated = Theme.of(context).brightness == Brightness.light
        ? TRGeneratedColors.light
        : TRGeneratedColors.dark;
    final size = switch (uiSize) {
      TRVisualSize.sm => TRGeneratedControlMetrics.smHeight,
      TRVisualSize.md => TRGeneratedControlMetrics.mdHeight,
      TRVisualSize.lg => TRGeneratedControlMetrics.lgHeight,
      TRVisualSize.xl => TRGeneratedControlMetrics.xlHeight,
    };
    final fontSize = switch (uiSize) {
      TRVisualSize.sm => TRGeneratedTypographySizes.size2xs,
      TRVisualSize.md => TRGeneratedTypographySizes.xs,
      TRVisualSize.lg => TRGeneratedTypographySizes.sm,
      TRVisualSize.xl => TRGeneratedTypographySizes.md,
    };
    final radius = switch (shape) {
      TRAvatarShape.circle => TRGeneratedRadii.full,
      TRAvatarShape.square => TRGeneratedRadii.md,
    };

    return Semantics(
      image: image != null,
      label: fallback,
      child: Container(
        height: size,
        width: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(
            color: generated.controlBorder,
            width: TRGeneratedBorders.defaultWidth,
          ),
          color: colors.surfaceMuted,
        ),
        clipBehavior: Clip.antiAlias,
        child: image != null
            ? Image(image: image!, fit: BoxFit.cover)
            : fallback != null
            ? Center(
                child: Text(
                  fallback!,
                  style: TextStyle(
                    color: colors.text,
                    fontFamily: TRGeneratedFontFamilies.body,
                    fontSize: fontSize,
                    fontWeight: TRGeneratedFontWeights.medium,
                    height: TRGeneratedTypographyLineHeights.xs,
                  ),
                ),
              )
            : null,
      ),
    );
  }
}
