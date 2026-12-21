import 'package:material_ui/material_ui.dart';

import '../tokens.dart';
import 'press_interaction.dart';

/// Only the decoration borrows space from the surrounding gutter. The header
/// keeps the content rail, semantics and hit testing independent of the ink.
class DisclosureFeedback extends StatelessWidget {
  const DisclosureFeedback({
    required this.color,
    required this.pressed,
    required this.child,
    this.bleed = true,
    super.key,
  });
  final Color color;
  final bool pressed;
  final bool bleed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final outset = bleed ? TRSpacing.small : 0.0;
    return Stack(
      clipBehavior: Clip.none,
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(
          left: -outset,
          right: -outset,
          child: IgnorePointer(
            child: AnimatedContainer(
              curve: trPressedMotionCurve(pressed: pressed),
              duration: trPressedMotionDuration(context, pressed: pressed),
              decoration: BoxDecoration(
                color: color,
                borderRadius: bleed
                    ? const BorderRadius.all(TRRadii.medium)
                    : null,
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}
