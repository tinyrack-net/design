part of 'button_widget.dart';

class _TRButtonInteractionFrame extends StatefulWidget {
  const _TRButtonInteractionFrame({
    required this.builder,
    required this.faceInset,
    required this.outline,
    required this.segment,
    required this.divider,
    required this.color,
    required this.disabled,
    required this.fill,
    required this.onActivate,
    required this.opacity,
    this.autofocus = false,
    this.focusNode,
  });

  final Widget Function(
    FocusNode focusNode,
    WidgetStatesController statesController,
    VoidCallback? onPressed,
    ButtonLayerBuilder? backgroundBuilder,
  )
  builder;
  final EdgeInsets faceInset;
  final Color? outline;
  final bool? segment;
  final Color divider;
  final bool autofocus;
  final Color color;
  final bool disabled;
  final Color Function({required bool hovered, required bool pressed}) fill;
  final FocusNode? focusNode;
  final VoidCallback? onActivate;
  final double opacity;

  @override
  State<_TRButtonInteractionFrame> createState() =>
      _TRButtonInteractionFrameState();
}

class _TRButtonInteractionFrameState extends State<_TRButtonInteractionFrame>
    with TRFocusSourceMixin {
  FocusNode? _internalFocusNode;
  late final FocusNode _materialFocusNode;
  late final WidgetStatesController _statesController;
  bool _keyboardVisualPressed = false;
  bool _pointerDown = false;
  bool _syncingDisabled = false;
  final _touchPress = TRTouchPressCoordinator();

  FocusNode get _focusNode =>
      widget.focusNode ?? (_internalFocusNode ??= FocusNode());

  bool _showRing(BuildContext context) =>
      focusVisible(hasFocus: _focusNode.hasFocus);

  @override
  void initState() {
    super.initState();
    _statesController = WidgetStatesController({
      if (widget.disabled) WidgetState.disabled,
    });
    _materialFocusNode = FocusNode(canRequestFocus: false, skipTraversal: true);
    _focusNode.addListener(_handleFocusChange);
    _statesController.addListener(_handleStatesChange);
    initFocusSource();
  }

  @override
  void didUpdateWidget(_TRButtonInteractionFrame oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.disabled != widget.disabled) {
      _pointerDown = false;
      _touchPress.cancel();
      _keyboardVisualPressed = false;
      _syncingDisabled = true;
      _statesController.update(WidgetState.pressed, false);
      _statesController.update(WidgetState.disabled, widget.disabled);
      _syncingDisabled = false;
    }
    if (oldWidget.focusNode == widget.focusNode) return;
    final oldFocusNode = oldWidget.focusNode ?? _internalFocusNode;
    oldFocusNode?.removeListener(_handleFocusChange);
    _internalFocusNode?.dispose();
    _internalFocusNode = null;
    _focusNode.addListener(_handleFocusChange);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _statesController
      ..removeListener(_handleStatesChange)
      ..dispose();
    _materialFocusNode.dispose();
    disposeFocusSource();
    _internalFocusNode?.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (mounted) setState(() {});
  }

  void _handleStatesChange() {
    if (mounted && !_syncingDisabled) setState(() {});
  }

  void _handleNativeActivate() {
    widget.onActivate?.call();
  }

  void _handlePointerDown(PointerDownEvent event) {
    // Touch activation must not detach the current text input before
    // the action runs. Mouse and keyboard navigation retain button focus.
    if (event.kind != PointerDeviceKind.touch) _focusNode.requestFocus();
    if (_touchPress.begin(event)) {
      _statesController.update(WidgetState.pressed, true);
    }
    setState(() => _pointerDown = true);
  }

  void _handlePointerEnd(PointerEvent event) {
    if (_touchPress.end(event)) {
      _statesController.update(WidgetState.pressed, false);
    }
    setState(() => _pointerDown = false);
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (widget.disabled) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.enter && event is KeyDownEvent) {
      widget.onActivate?.call();
      return KeyEventResult.handled;
    }
    if (event.logicalKey != LogicalKeyboardKey.space) {
      return KeyEventResult.ignored;
    }
    final pressed = event is! KeyUpEvent;
    if (_keyboardVisualPressed != pressed && mounted) {
      setState(() => _keyboardVisualPressed = pressed);
    }
    if (event is KeyUpEvent) widget.onActivate?.call();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final statePressed =
        !widget.disabled &&
        _statesController.value.contains(WidgetState.pressed);
    final pointerPressed = !widget.disabled && statePressed && _pointerDown;
    final keyboardPressed = !widget.disabled && _keyboardVisualPressed;
    final pressed = keyboardPressed || pointerPressed;
    final motionDuration = trPressedMotionDuration(context, pressed: pressed);
    final motionCurve = trPressedMotionCurve(pressed: pressed);
    final hovered =
        !widget.disabled &&
        _statesController.value.contains(WidgetState.hovered);
    final background = widget.fill(hovered: hovered, pressed: pressed);
    // Keep the caller's FocusNode policy intact when loading ends.
    return ExcludeFocus(
      excluding: widget.disabled,
      child: Focus(
        autofocus: widget.autofocus,
        focusNode: _focusNode,
        onKeyEvent: _handleKeyEvent,
        child: Listener(
          onPointerCancel: widget.disabled ? null : _handlePointerEnd,
          onPointerDown: widget.disabled ? null : _handlePointerDown,
          onPointerMove: (event) {
            if (_touchPress.dragged(
              event,
              MediaQuery.maybeGestureSettingsOf(context),
            )) {
              _handlePointerEnd(event);
            }
          },
          onPointerUp: widget.disabled ? null : _handlePointerEnd,
          child: Transform.translate(
            offset: Offset(
              0,
              keyboardPressed && widget.segment == null
                  ? TRGeneratedMeasurements.controlPressDistance
                  : 0,
            ),
            child: AnimatedContainer(
              curve: motionCurve,
              duration: motionDuration,
              transform: Matrix4.translationValues(
                0,
                pointerPressed && widget.segment == null
                    ? TRGeneratedMeasurements.controlPressDistance
                    : 0,
                0,
              ),
              child: AnimatedOpacity(
                curve: motionCurve,
                duration: motionDuration,
                opacity: widget.opacity,
                child: _surface(
                  context,
                  background,
                  motionCurve,
                  motionDuration,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _surface(
    BuildContext context,
    Color fill,
    Curve curve,
    Duration duration,
  ) {
    final outline = widget.outline;
    const cap = Radius.circular(TRGeneratedRadii.full);
    final radius = switch (widget.segment) {
      null => const BorderRadius.all(cap),
      final end => BorderRadiusDirectional.horizontal(
        start: end ? Radius.zero : cap,
        end: end ? cap : Radius.zero,
      ).resolve(Directionality.of(context)),
    };
    final face = AnimatedContainer(
      curve: curve,
      duration: duration,
      decoration: BoxDecoration(borderRadius: radius, color: fill),
      // Painting the outline in front keeps its width out of the focus rect.
      foregroundDecoration: outline == null
          ? null
          : BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: outline,
                width: TRGeneratedBorders.defaultWidth,
              ),
            ),
      child: CustomPaint(
        foregroundPainter: _TRFocusRingPainter(
          color: widget.color,
          visible: _showRing(context),
        ),
        child: widget.segment == true
            ? Align(
                alignment: AlignmentDirectional.centerStart,
                child: SizedBox(
                  width: TRGeneratedBorders.defaultWidth,
                  height: TRControlMetrics.iconSizeOf(
                    TRUiDensityScope.resolveSize(context, null),
                  ),
                  child: ColoredBox(color: widget.divider),
                ),
              )
            : const SizedBox.expand(),
      ),
    );
    Widget surface(Widget? content) => Stack(
      fit: StackFit.passthrough,
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: Padding(padding: widget.faceInset, child: face),
          ),
        ),
        ?content,
      ],
    );
    // In comfortable density paint inside Material's input padding so taps
    // outside a small face still reach the same recognizer and semantic node.
    final padded = TRUiDensityScope.minimumTargetOf(context) > 0;
    final target = widget.builder(
      _materialFocusNode,
      _statesController,
      widget.disabled ? null : _handleNativeActivate,
      padded ? (_, _, content) => surface(content) : null,
    );
    return padded ? target : surface(target);
  }
}

class _TRFocusRingPainter extends CustomPainter {
  const _TRFocusRingPainter({required this.color, required this.visible});

  final Color color;
  final bool visible;

  @override
  void paint(Canvas canvas, Size size) {
    if (!visible) return;
    const width = TRGeneratedBorders.focusWidth;
    const offset = TRGeneratedBorders.focusOffset;
    final rect = (Offset.zero & size).inflate(offset + width / 2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        rect,
        const Radius.circular(
          TRGeneratedRadii.full +
              TRGeneratedBorders.focusOffset +
              TRGeneratedBorders.focusWidth / 2,
        ),
      ),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width,
    );
  }

  @override
  bool shouldRepaint(_TRFocusRingPainter oldDelegate) =>
      color != oldDelegate.color || visible != oldDelegate.visible;
}
