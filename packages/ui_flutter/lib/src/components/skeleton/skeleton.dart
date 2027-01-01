import 'package:material_ui/material_ui.dart';

import '../../generated/tokens.g.dart';
import '../../internal/loading_motion.dart';
import '../../internal/motion_boundary.dart';
import '../../tokens.dart';
import '../../types.dart';
import '../../ui_density.dart';
import '../button/button.dart';

// @tinyrack-preview skeleton
/// A placeholder surface shown while content is loading.
class TRSkeleton extends StatefulWidget {
  const TRSkeleton({
    this.shape = TRSkeletonShape.text,
    this.animate = true,
    this.width,
    super.key,
  });

  /// Reserve the entire ghost target, but paint only the resting glyph.
  /// Noninteractive: the enclosing loading region owns the announcement.
  const factory TRSkeleton.iconAction({
    Key? key,
    TRUiSize? uiSize,
    bool animate,
  }) = _IconSkeleton;

  final TRSkeletonShape shape;
  final bool animate;
  final double? width;

  @override
  State<TRSkeleton> createState() => _TRSkeletonState();
}

final class _IconSkeleton extends TRSkeleton implements TRGhostIconSlot {
  const _IconSkeleton({super.key, this.uiSize, super.animate})
    : super(shape: TRSkeletonShape.rectangle);
  final TRUiSize? uiSize;
  @override
  TRUiSize? ghostIconSize(BuildContext context) => uiSize;
}

class _TRSkeletonState extends State<TRSkeleton> {
  @override
  Widget build(BuildContext context) {
    final motion = loadingMotion(context, enabled: widget.animate);
    final generated = Theme.of(context).brightness == Brightness.light
        ? TRGeneratedColors.light
        : TRGeneratedColors.dark;
    final height = switch (widget.shape) {
      TRSkeletonShape.text => TRGeneratedTypographySizes.md,
      TRSkeletonShape.rectangle =>
        TRGeneratedMeasurements.skeletonRectangleHeight,
      TRSkeletonShape.circle => TRSpacing.of(context).size3xl,
    };
    final radius = switch (widget.shape) {
      TRSkeletonShape.text => TRRadii.small,
      TRSkeletonShape.rectangle => TRRadii.large,
      TRSkeletonShape.circle => TRRadii.full,
    };
    final width = widget.shape == TRSkeletonShape.circle
        ? TRSpacing.of(context).size3xl
        : widget.width ?? double.infinity;

    final surface = Semantics(
      liveRegion: false,
      child: ClipRRect(
        borderRadius: BorderRadius.all(radius),
        child: SizedBox(
          height: height,
          width: width,
          child: ColoredBox(
            color: generated.skeletonFill,
            child: widget.animate
                ? AnimatedBuilder(
                    animation: motion,
                    builder: (context, child) => TRMotionBoundary(
                      progress: motion.value,
                      child: CustomPaint(
                        painter: _TRSkeletonShimmerPainter(
                          highlight: generated.skeletonHighlight,
                          progress: motion.value,
                        ),
                      ),
                    ),
                  )
                : null,
          ),
        ),
      ),
    );
    if (widget case _IconSkeleton(:final uiSize)) {
      final size = TRUiDensityScope.resolveSize(context, uiSize);
      return ExcludeSemantics(
        child: SizedBox.square(
          dimension: TRControlMetrics.heightOf(size),
          child: Center(
            child: SizedBox.square(
              dimension: TRControlMetrics.iconSizeOf(size),
              child: surface,
            ),
          ),
        ),
      );
    }
    return surface;
  }
}

class _TRSkeletonShimmerPainter extends CustomPainter {
  const _TRSkeletonShimmerPainter({
    required this.highlight,
    required this.progress,
  });

  final Color highlight;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    // CSS uses a 200%-wide transparent/highlight/transparent background whose
    // position travels from 200% to -100%. This is the equivalent canvas
    // coordinate system: the highlight center moves from -1x to +2x width.
    final center = size.width * (-1 + 3 * progress);
    final rect = Rect.fromLTWH(
      center - size.width,
      0,
      size.width * 2,
      size.height,
    );
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          colors: [
            highlight.withValues(alpha: 0),
            highlight,
            highlight.withValues(alpha: 0),
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_TRSkeletonShimmerPainter oldDelegate) =>
      oldDelegate.highlight != highlight || oldDelegate.progress != progress;
}
