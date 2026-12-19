import 'package:material_ui/material_ui.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../../generated/tokens.g.dart';
import '../../theme.dart';
import '../../tokens.dart';

// @tinyrack-preview drop-overlay
/// Covers a product-owned drop target while a supported drag is active.
///
/// The overlay fills the same bounds as [child], leaves pointer handling to the
/// drop target below it, and announces [label] only while visible. The product
/// remains responsible for deciding which payloads it accepts and for handling
/// the drop itself.
class TRDropOverlay extends StatelessWidget {
  const TRDropOverlay({
    required this.visible,
    required this.label,
    this.description,
    required this.child,
    super.key,
  });

  /// Whether the drop target is currently accepting a dragged payload.
  final bool visible;

  /// Localized instruction announced and rendered in the overlay.
  final String label;

  /// Optional secondary instruction. Enables the inset dashed target treatment.
  final String? description;

  /// The product surface covered by the overlay.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.tinyrackTheme;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : TRMotion.fast;
    return Stack(
      fit: StackFit.passthrough,
      children: <Widget>[
        child,
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedOpacity(
              curve: TRMotion.standard,
              duration: duration,
              opacity: visible ? 1 : 0,
              child: ExcludeSemantics(
                excluding: !visible,
                child: Semantics(
                  container: true,
                  liveRegion: true,
                  excludeSemantics: true,
                  label: [label, ?description].join('\n'),
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      ColoredBox(
                        color: colors.surface.withValues(
                          alpha: TROpacity.dropOverlay,
                        ),
                      ),
                      if (description != null)
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: RadialGradient(
                              colors: [
                                colors.surface,
                                colors.surface,
                                colors.surface.withValues(alpha: 0),
                              ],
                            ),
                          ),
                        ),
                      if (description != null)
                        Padding(
                          padding: const EdgeInsets.all(TRSpacing.large),
                          child: CustomPaint(
                            painter: _DropFrame(colors.primaryForeground),
                          ),
                        ),
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.all(TRSpacing.extraLarge),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: AnimatedScale(
                              duration: duration,
                              curve: TRMotion.standard,
                              scale: visible ? 1 : .96,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    LucideIcons.upload,
                                    color: colors.primaryForeground,
                                    size: TRSpacing.twoExtraLarge,
                                  ),
                                  const SizedBox(height: TRSpacing.small),
                                  Text(
                                    label,
                                    style:
                                        (description == null
                                                ? TRGeneratedTextStyles.label
                                                : TRGeneratedTextStyles
                                                      .headingSm)
                                            .copyWith(
                                              color: colors.text,
                                              fontFamilyFallback:
                                                  TRGeneratedFontFamilies
                                                      .fallback,
                                            ),
                                  ),
                                  if (description case final detail?) ...[
                                    const SizedBox(
                                      height: TRSpacing.extraSmall,
                                    ),
                                    Text(
                                      detail,
                                      style: TRGeneratedTextStyles.bodySm
                                          .copyWith(
                                            color: colors.textMuted,
                                            fontFamilyFallback:
                                                TRGeneratedFontFamilies
                                                    .fallback,
                                          ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DropFrame extends CustomPainter {
  const _DropFrame(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = TRGeneratedSpacing.size2xs
      ..strokeCap = StrokeCap.round;
    final frame = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, TRRadii.extraLarge),
      );
    for (final edge in frame.computeMetrics()) {
      for (var offset = 0.0; offset < edge.length; offset += TRSpacing.large) {
        canvas.drawPath(
          edge.extractPath(offset, offset + TRSpacing.small),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_DropFrame oldDelegate) => oldDelegate.color != color;
}
