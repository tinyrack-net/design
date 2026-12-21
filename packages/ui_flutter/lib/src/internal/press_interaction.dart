import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../generated/tokens.g.dart';

/// Tracks the touch-like pointer that owns an immediate pressed visual.
final class TRTouchPressCoordinator {
  int? _pointer;
  late Offset _origin;

  bool begin(PointerDownEvent event) {
    if (_pointer != null ||
        !_isTouchLike(event.kind) ||
        event.buttons & kPrimaryButton == 0) {
      return false;
    }
    _origin = event.position;
    _pointer = event.pointer;
    return true;
  }

  // A scroll can win before the tap recognizer has even sent onTapDown.
  bool dragged(PointerMoveEvent event, DeviceGestureSettings? settings) =>
      event.pointer == _pointer &&
      (event.position - _origin).distance >
          computeHitSlop(event.kind, settings);

  bool end(PointerEvent event) {
    if (_pointer != event.pointer) return false;
    _pointer = null;
    return true;
  }

  void cancel() => _pointer = null;
}

/// Action labels are not document text, even inside a SelectionArea.
/// Keep independent descendants (e.g. a nested editor) in the hit test.
Widget trActionSurface({required bool enabled, required Widget child}) =>
    MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: SelectionContainer.disabled(child: child),
    );

/// Shares immediate touch state with controls that keep their own gesture,
/// focus, semantics, and visual composition.
mixin TRTouchPressStateMixin<T extends StatefulWidget> on State<T> {
  final _touchPress = TRTouchPressCoordinator();
  bool touchPressed = false;

  Widget touchTarget({
    required VoidCallback? onTap,
    required Widget child,
    bool excludeFromSemantics = false,
  }) => Listener(
    onPointerDown: onTap == null ? null : beginTouchPress,
    onPointerMove: (event) {
      if (_touchPress.dragged(
        event,
        MediaQuery.maybeGestureSettingsOf(context),
      )) {
        cancelTouchPress();
      }
    },
    onPointerCancel: endTouchPress,
    onPointerUp: endTouchPress,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: excludeFromSemantics,
      onTap: onTap,
      onTapCancel: onTap == null ? null : cancelTouchPress,
      child: trActionSurface(enabled: onTap != null, child: child),
    ),
  );

  void beginTouchPress(PointerDownEvent event) {
    if (_touchPress.begin(event)) {
      setState(() => touchPressed = true);
    }
  }

  void endTouchPress(PointerEvent event) {
    if (_touchPress.end(event) && touchPressed) {
      setState(() => touchPressed = false);
    }
  }

  void cancelTouchPress() {
    _touchPress.cancel();
    if (touchPressed) setState(() => touchPressed = false);
  }
}

/// Adds touch feedback and a tap gesture to custom artwork (for example a
/// screenshot). The child owns layout; the caller supplies the accessible
/// label and any keyboard actions. Prefer TRButton for ordinary commands.
class TRPressTarget extends StatefulWidget {
  const TRPressTarget({
    required this.onTap,
    required this.child,
    this.excludeFromSemantics = false,
    super.key,
  });
  final VoidCallback? onTap;
  final Widget child;
  final bool excludeFromSemantics;

  @override
  State<TRPressTarget> createState() => _TRPressTargetState();
}

class _TRPressTargetState extends State<TRPressTarget>
    with TRTouchPressStateMixin<TRPressTarget> {
  @override
  Widget build(BuildContext context) {
    final down = touchPressed && widget.onTap != null;
    return touchTarget(
      onTap: widget.onTap,
      excludeFromSemantics: widget.excludeFromSemantics,
      child: AnimatedOpacity(
        opacity: down ? TRGeneratedOpacity.hover : 1,
        curve: trPressedMotionCurve(pressed: down),
        duration: trPressedMotionDuration(context, pressed: down),
        child: widget.child,
      ),
    );
  }
}

bool _isTouchLike(PointerDeviceKind kind) =>
    kind == PointerDeviceKind.touch ||
    kind == PointerDeviceKind.stylus ||
    kind == PointerDeviceKind.invertedStylus;

Duration trPressedMotionDuration(
  BuildContext context, {
  required bool pressed,
}) => MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : pressed
    ? TRGeneratedMotion.immediate
    : TRGeneratedMotion.fast;

Curve trPressedMotionCurve({required bool pressed}) =>
    pressed ? TRGeneratedMotion.easeOut : TRGeneratedMotion.standard;

typedef TRMaterialPressableBuilder =
    Widget Function(BuildContext context, WidgetStatesController states);

/// Gives a Material button an immediate touch state without replacing its
/// gesture recognizer, focus behavior, keyboard handling, or semantics.
final class TRMaterialPressable extends StatefulWidget {
  const TRMaterialPressable({
    required this.builder,
    required this.enabled,
    super.key,
  });

  final TRMaterialPressableBuilder builder;
  final bool enabled;

  @override
  State<TRMaterialPressable> createState() => _TRMaterialPressableState();
}

final class _TRMaterialPressableState extends State<TRMaterialPressable> {
  final _states = WidgetStatesController();
  final _touchPress = TRTouchPressCoordinator();

  @override
  void didUpdateWidget(TRMaterialPressable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled && !widget.enabled) {
      _touchPress.cancel();
      _states.update(WidgetState.pressed, false);
    }
  }

  @override
  void dispose() {
    _states.dispose();
    super.dispose();
  }

  void _handlePointerDown(PointerDownEvent event) {
    if (_touchPress.begin(event)) {
      _states.update(WidgetState.pressed, true);
    }
  }

  void _handlePointerEnd(PointerEvent event) {
    if (_touchPress.end(event)) {
      _states.update(WidgetState.pressed, false);
    }
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerCancel: widget.enabled ? _handlePointerEnd : null,
    onPointerDown: widget.enabled ? _handlePointerDown : null,
    onPointerMove: (event) {
      if (_touchPress.dragged(
        event,
        MediaQuery.maybeGestureSettingsOf(context),
      )) {
        _handlePointerEnd(event);
      }
    },
    onPointerUp: widget.enabled ? _handlePointerEnd : null,
    child: SelectionContainer.disabled(child: widget.builder(context, _states)),
  );
}

/// Animates a Material button's full state-layer fill with Tinyrack's
/// asymmetric press timing.
Widget trAnimatedPressBackground(
  BuildContext context,
  Set<WidgetState> states,
  Widget? child, {
  required Color color,
  BorderRadiusGeometry? borderRadius,
}) {
  final pressed = states.contains(WidgetState.pressed);
  return AnimatedContainer(
    curve: trPressedMotionCurve(pressed: pressed),
    duration: trPressedMotionDuration(context, pressed: pressed),
    decoration: BoxDecoration(color: color, borderRadius: borderRadius),
    child: child,
  );
}
