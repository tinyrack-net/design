import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../../internal/floating.dart';
import '../../internal/focus_source.dart';
import '../../internal/settings_field.dart';
import '../../internal/press_interaction.dart';

import '../../ui_density.dart';
import '../../generated/tokens.g.dart';
import '../../theme.dart';
import '../../tokens.dart';
import '../../types.dart';

// @tinyrack-preview switch
/// A binary on/off Tinyrack control. Track size is independent of the
/// interactive area, which follows the surrounding control density.
class TRSwitch extends StatefulWidget {
  const TRSwitch({
    this.checked,
    this.defaultChecked = false,
    this.onCheckedChange,
    this.disabled = false,
    this.readOnly = false,
    this.invalid = false,
    this.focusNode,
    this.autofocus = false,
    this.semanticLabel,
    this.thumbKey,
    this.uiSize,
    super.key,
  });

  final bool? checked;
  final bool defaultChecked;
  final ValueChanged<bool>? onCheckedChange;
  final bool disabled;
  final bool readOnly;
  final bool invalid;
  final FocusNode? focusNode;
  final bool autofocus;

  /// Names the switch for assistive technology when no visible label is
  /// associated with it.
  final String? semanticLabel;

  /// Identifies the visual thumb for geometry measurement and composition.
  final Key? thumbKey;

  /// Overrides the size supplied by [TRUiDensityScope].
  final TRUiSize? uiSize;

  @override
  State<TRSwitch> createState() => _TRSwitchState();
}

class _TRSwitchState extends State<TRSwitch>
    with TRFocusSourceMixin, TRTouchPressStateMixin<TRSwitch> {
  late bool _uncontrolledChecked = widget.defaultChecked;
  FocusNode? _internalFocusNode;
  bool _hovered = false;
  bool _focused = false;
  bool _spaceDown = false;

  FocusNode get _focusNode =>
      widget.focusNode ?? (_internalFocusNode ??= FocusNode());

  /// Native switches activate Space on key release, not key press.
  KeyEventResult _handleSpace(KeyEvent event, VoidCallback activate) {
    if (event.logicalKey != LogicalKeyboardKey.space) {
      return KeyEventResult.ignored;
    }
    if (event is KeyDownEvent) {
      _spaceDown = true;
    } else if (event is KeyUpEvent && _spaceDown) {
      _spaceDown = false;
      activate();
    }
    return KeyEventResult.handled;
  }

  @override
  void initState() {
    super.initState();
    initFocusSource();
  }

  @override
  void dispose() {
    disposeFocusSource();
    _internalFocusNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final uiSize = TRUiDensityScope.resolveSize(context, widget.uiSize);
    final target = TRControlMetrics.heightOf(
      TRUiDensityScope.resolveSize(context, null),
    );
    final (width, height) = switch (uiSize) {
      TRUiSize.md => (
        TRSpacing.extraLarge + TRSpacing.extraSmall,
        TRSpacing.large + TRGeneratedSpacing.size2xs,
      ),
      TRUiSize.lg || TRUiSize.xl => (
        TRSpacing.twoExtraLarge,
        TRSpacing.large + TRSpacing.extraSmall,
      ),
    };
    const padding =
        TRGeneratedSpacing.size2xs - TRGeneratedBorders.defaultWidth;
    final thumbSize = height - TRGeneratedSpacing.size2xs * 2;
    final colors = context.tinyrackTheme;
    final generated = Theme.of(context).brightness == Brightness.light
        ? TRGeneratedColors.light
        : TRGeneratedColors.dark;
    final checked = widget.checked ?? _uncontrolledChecked;
    final disabled = widget.disabled;
    final interactive = !disabled && !widget.readOnly;

    void toggle() {
      if (!interactive) return;
      final next = !checked;
      if (widget.checked == null) setState(() => _uncontrolledChecked = next);
      widget.onCheckedChange?.call(next);
    }

    final showFocusRing = focusVisible(hasFocus: _focused);
    // Only an interactive switch answers the pointer, so a disabled or
    // read-only one keeps its resting colors while the cursor is over it.
    final down = touchPressed && interactive;
    final hovered = _hovered && interactive;
    final background = down
        ? (checked ? generated.primaryPressed : colors.surfacePressed)
        : checked
        ? (hovered ? generated.primaryHover : colors.primary)
        : (hovered
              ? (TRFloatingContent.isRaised(colors)
                    ? colors.surfaceSelected
                    : colors.surfaceHover)
              : colors.surfaceMuted);
    final borderColor = widget.invalid
        ? colors.dangerBorder
        : checked
        ? (hovered ? generated.primaryHover : colors.primary)
        : TRFloatingContent.controlEdgeOf(colors, generated.controlBorder);
    final thumbColor = checked ? colors.onPrimary : colors.text;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final motionDuration = trPressedMotionDuration(context, pressed: down);
    final travelDuration = disableAnimations ? Duration.zero : TRMotion.normal;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Focus(
        autofocus: widget.autofocus,
        focusNode: _focusNode,
        // A disabled switch is no tab stop. Left focusable, its semantics
        // would also split a surrounding row and take over the row's text.
        canRequestFocus: !disabled,
        skipTraversal: disabled,
        onFocusChange: (focused) => setState(() => _focused = focused),
        onKeyEvent: interactive
            ? (node, event) => _handleSpace(event, toggle)
            : null,
        child: touchTarget(
          onTap: interactive ? toggle : null,
          child: Semantics(
            // A disabled switch has no tap of its own, so its state would
            // otherwise merge with, and take over, a surrounding row's text.
            // An enabled one already forms a node with its tap action.
            container: disabled,
            enabled: !disabled,
            label: widget.semanticLabel,
            toggled: checked,
            // Fading the whole control keeps on and off reading as the same
            // switch the user just lost access to, and matches the checkbox.
            child: AnimatedOpacity(
              curve: TRMotion.standard,
              duration: motionDuration,
              opacity: disabled ? TRGeneratedOpacity.disabled : 1,
              child: SizedBox.square(
                dimension: target,
                child: Align(
                  alignment: SettingsTrailingScope.of(context)
                      ? AlignmentDirectional.centerEnd
                      : Alignment.center,
                  child: CustomPaint(
                    foregroundPainter: _TRSwitchFocusRingPainter(
                      color: colors.focus,
                      visible: showFocusRing,
                    ),
                    child: AnimatedContainer(
                      curve: TRMotion.standard,
                      duration: motionDuration,
                      width: width,
                      height: height,
                      padding: EdgeInsets.all(padding),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(
                          TRGeneratedRadii.full,
                        ),
                        border: Border.all(
                          color: borderColor,
                          width: TRGeneratedBorders.defaultWidth,
                        ),
                        color: background,
                      ),
                      child: AnimatedAlign(
                        curve: TRMotion.easeOut,
                        duration: travelDuration,
                        alignment: checked
                            ? AlignmentDirectional.centerEnd
                            : AlignmentDirectional.centerStart,
                        child: AnimatedContainer(
                          key: widget.thumbKey,
                          curve: TRMotion.standard,
                          duration: motionDuration,
                          decoration: BoxDecoration(
                            color: thumbColor,
                            shape: BoxShape.circle,
                          ),
                          width: thumbSize,
                          height: thumbSize,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TRSwitchFocusRingPainter extends CustomPainter {
  const _TRSwitchFocusRingPainter({required this.color, required this.visible});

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
        Radius.circular(rect.shortestSide / 2 + TRGeneratedBorders.focusOffset),
      ),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width,
    );
  }

  @override
  bool shouldRepaint(_TRSwitchFocusRingPainter oldDelegate) =>
      color != oldDelegate.color || visible != oldDelegate.visible;
}
