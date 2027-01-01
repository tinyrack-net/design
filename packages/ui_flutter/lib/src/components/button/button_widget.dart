import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'dart:math' as math;
import 'dart:ui' show PointerDeviceKind;
import '../../internal/floating.dart';
import '../../internal/framed_actions.dart';
import '../../internal/header_controls.dart';
import '../../internal/focus_source.dart';
import '../../internal/field_layout.dart' show singleLineHeight;
import '../../internal/press_interaction.dart';

import '../../ui_density.dart';
import '../../generated/tokens.g.dart';
import '../../theme.dart';
import '../../tokens.dart';
import '../../types.dart';
import '../spinner/spinner.dart';

part 'button_interaction.dart';
part 'icon_button.dart';

// @tinyrack-preview button
// @tinyrack-preview icon-button
/// A Tinyrack command or form action.
class TRButton extends StatelessWidget {
  const TRButton({
    required this.child,
    required this.onPressed,
    this.appearance = TRAppearance.solid,
    this.autofocus = false,
    this.focusNode,
    this.intent = TRIntent.neutral,
    this.loading = false,
    this.multiline = false,
    this.leading,
    this.loadingLabel,
    this.uiSize,
    super.key,
  }) : _segment = null,
       _hideChildWhenLoading = false,
       _paddingOverride = null,
       _semanticLabel = null;

  const TRButton._(
    this._hideChildWhenLoading,
    this._paddingOverride,
    this._semanticLabel, {
    required this.child,
    required this.onPressed,
    required this.appearance,
    required this.intent,
    required this.loading,
    required this.loadingLabel,
    this._segment,
    required this.uiSize,
    this.autofocus = false,
    this.focusNode,
  }) : leading = null,
       multiline = false;

  final bool? _segment;
  final Widget child;

  /// Optional icon before [child], sized to the control and spaced with the
  /// control gap, so a labelled button never hand-tunes its icon.
  final Widget? leading;

  final VoidCallback? onPressed;
  final TRAppearance appearance;
  final bool autofocus;
  final FocusNode? focusNode;
  final TRIntent intent;
  final bool loading;

  /// Let the label wrap and grow the surface beyond its minimum control
  /// height. The button retains its own insets and a single activation and
  /// semantics target. Place in a width-bounded layout with room to grow.
  final bool multiline;
  final String? loadingLabel;

  /// Overrides the size supplied by [TRUiDensityScope].
  final TRUiSize? uiSize;
  final bool _hideChildWhenLoading;
  final EdgeInsetsGeometry? _paddingOverride;
  final String? _semanticLabel;

  @override
  Widget build(BuildContext context) {
    final effectiveUiSize = TRUiDensityScope.resolveSize(context, uiSize);
    final colors = context.tinyrackTheme;
    final generated = Theme.of(context).brightness == Brightness.light
        ? TRGeneratedColors.light
        : TRGeneratedColors.dark;
    final header = HeaderControls.of(context);
    // One filled glyph can lead a neutral header. Without a callback it rests
    // on the shared neutral surface; while busy it keeps its fill.
    final prominent =
        header &&
        _hideChildWhenLoading &&
        _segment == null &&
        intent == TRIntent.primary &&
        this.appearance == TRAppearance.solid &&
        (onPressed != null || loading);
    final appearance = header && !prominent
        ? TRAppearance.ghost
        : this.appearance;
    final disabled = onPressed == null || loading;
    final size = Size(
      0,
      (_hideChildWhenLoading && _segment == null) || multiline
          ? TRControlMetrics.heightOf(effectiveUiSize)
          : singleLineHeight(context, effectiveUiSize),
    );
    final padding = EdgeInsets.symmetric(
      horizontal: appearance == TRAppearance.ghost
          ? (RequestActions.of(context)
                ? RequestActions.ghostInset(effectiveUiSize)
                : SettingsCommands.of(context)
                ? SettingsCommands.ghostInset(effectiveUiSize)
                : TRControlMetrics.ghostInsetOf(effectiveUiSize))
          : TRControlMetrics.buttonInsetOf(effectiveUiSize),
    );
    final gap = switch (effectiveUiSize) {
      TRUiSize.md => TRGeneratedControlMetrics.mdGap,
      TRUiSize.lg => TRGeneratedControlMetrics.lgGap,
      TRUiSize.xl => TRGeneratedControlMetrics.xlGap,
    };
    final buttonForeground = header && !prominent && intent == TRIntent.primary
        ? colors.text
        : appearance == TRAppearance.solid
        ? switch (intent) {
            TRIntent.neutral => colors.text,
            TRIntent.primary => colors.onPrimary,
            TRIntent.info => generated.onInfo,
            TRIntent.success => generated.onSuccess,
            TRIntent.warning => generated.onWarning,
            TRIntent.danger => generated.onDanger,
          }
        // Keep ink constant through the fill transition, including keyboard
        // Space and touch. The ordinary danger red on dark pressed red and
        // the light success/danger pairs otherwise fall below 4.5:1.
        : switch (intent) {
            TRIntent.neutral => colors.textMuted,
            TRIntent.danger => generated.actionDangerText,
            TRIntent.success => generated.actionSuccessText,
            _ => colors.foregroundFor(intent),
          };
    Color fill({required bool hovered, required bool pressed}) {
      if (appearance != TRAppearance.solid) {
        final hoverColor = switch (intent) {
          TRIntent.neutral || TRIntent.primary => colors.surfaceHover,
          TRIntent.info => generated.infoSurfaceHover,
          TRIntent.success => generated.successSurfaceHover,
          TRIntent.warning => generated.warningSurfaceHover,
          TRIntent.danger => generated.dangerSurfaceHover,
        };
        final pressedColor = switch (intent) {
          TRIntent.neutral || TRIntent.primary => colors.surfaceSelected,
          TRIntent.info => generated.infoSurfacePressed,
          TRIntent.success => generated.successSurfacePressed,
          TRIntent.warning => generated.warningSurfacePressed,
          TRIntent.danger => generated.dangerSurfacePressed,
        };
        if (pressed) return pressedColor;
        if (hovered) return hoverColor;
        return hoverColor.withValues(alpha: 0);
      }
      return switch (intent) {
        TRIntent.neutral =>
          pressed
              ? generated.actionNeutralPressed
              : hovered
              ? generated.actionNeutralHover
              : generated.actionNeutral,
        TRIntent.primary =>
          pressed
              ? generated.primaryPressed
              : hovered
              ? generated.primaryHover
              : colors.primary,
        TRIntent.info =>
          pressed
              ? generated.infoPressed
              : hovered
              ? generated.infoHover
              : colors.info,
        TRIntent.success =>
          pressed
              ? generated.successPressed
              : hovered
              ? generated.successHover
              : colors.success,
        TRIntent.warning =>
          pressed
              ? generated.warningPressed
              : hovered
              ? generated.warningHover
              : colors.warning,
        TRIntent.danger =>
          pressed
              ? generated.dangerPressed
              : hovered
              ? generated.dangerHover
              : colors.danger,
      };
    }

    final borderColor = switch (intent) {
      TRIntent.neutral => TRFloatingContent.controlEdgeOf(
        colors,
        generated.controlBorder,
      ),
      TRIntent.primary => colors.primaryForeground,
      TRIntent.info => generated.infoBorder,
      TRIntent.success => generated.successBorder,
      TRIntent.warning => generated.warningBorder,
      TRIntent.danger => generated.dangerBorder,
    };
    final inset =
        (size.height - TRControlMetrics.lineHeightOf(effectiveUiSize)) / 2;
    final iconOnly = _hideChildWhenLoading && _segment == null;
    final framedInset = FramedActions.paintInset(context, effectiveUiSize);
    final faceInset =
        iconOnly &&
            appearance == TRAppearance.ghost &&
            SettingsCommands.of(context)
        ? math.max(framedInset, SettingsCommands.iconFaceInset(effectiveUiSize))
        : framedInset;
    final comfortable = TRUiDensityScope.minimumTargetOf(context) > 0;
    final insetOutline =
        (comfortable || faceInset > 0) && appearance == TRAppearance.outline;
    final style = ButtonStyle(
      mouseCursor: WidgetStateMouseCursor.clickable,
      animationDuration: Duration.zero,
      backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
      elevation: const WidgetStatePropertyAll(0),
      foregroundColor: WidgetStatePropertyAll(buttonForeground),
      fixedSize: multiline
          ? null
          : WidgetStatePropertyAll(
              iconOnly
                  ? Size.square(size.height)
                  : Size.fromHeight(size.height),
            ),
      minimumSize: WidgetStatePropertyAll(size),
      maximumSize: WidgetStatePropertyAll(
        Size(double.infinity, multiline ? double.infinity : size.height),
      ),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      padding: WidgetStatePropertyAll(
        _paddingOverride ??
            (multiline ? padding.copyWith(top: inset, bottom: inset) : padding),
      ),
      visualDensity: comfortable ? VisualDensity.standard : null,
      tapTargetSize: comfortable
          ? MaterialTapTargetSize.padded
          : MaterialTapTargetSize.shrinkWrap,
      iconSize: comfortable
          ? WidgetStatePropertyAll(TRControlMetrics.iconSizeOf(effectiveUiSize))
          : null,
      textStyle: WidgetStatePropertyAll(
        TRControlMetrics.labelStyleOf(effectiveUiSize),
      ),
      side: WidgetStatePropertyAll(switch (appearance) {
        TRAppearance.solid => BorderSide(
          color: Colors.transparent,
          width: TRGeneratedBorders.defaultWidth,
        ),
        TRAppearance.outline => BorderSide(
          color: insetOutline ? Colors.transparent : borderColor,
          width: TRGeneratedBorders.defaultWidth,
        ),
        TRAppearance.ghost => const BorderSide(
          color: Colors.transparent,
          width: TRGeneratedBorders.defaultWidth,
        ),
      }),
      shape: const WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.all(
            Radius.circular(TRGeneratedRadii.full),
          ),
        ),
      ),
    );
    final leading = this.leading;
    final label = leading == null
        ? child
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconTheme.merge(
                data: IconThemeData(
                  size: TRControlMetrics.iconSizeOf(effectiveUiSize),
                ),
                child: leading,
              ),
              SizedBox(width: gap),
              Flexible(child: child),
            ],
          );
    final content = loading && header && !_hideChildWhenLoading
        ? Stack(
            alignment: Alignment.center,
            children: [
              Visibility.maintain(visible: false, child: label),
              Positioned.fill(
                child: Center(
                  child: ExcludeSemantics(
                    child: TRSpinner(uiSize: effectiveUiSize.visual),
                  ),
                ),
              ),
            ],
          )
        : loading
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ProgressIndicatorTheme(
                data: ProgressIndicatorThemeData(color: buttonForeground),
                // Loading replaces a glyph, not the space allocated to it.
                child: SizedBox.square(
                  dimension: TRControlMetrics.iconSizeOf(effectiveUiSize),
                  child: TRSpinner(uiSize: effectiveUiSize.visual),
                ),
              ),
              if (!_hideChildWhenLoading) ...[
                SizedBox(width: gap),
                Flexible(child: child),
              ],
            ],
          )
        : label;
    final frame = _TRButtonInteractionFrame(
      segment: _segment,
      divider: buttonForeground.withValues(alpha: TRGeneratedOpacity.disabled),
      faceInset: EdgeInsets.symmetric(
        vertical: faceInset,
        horizontal: iconOnly ? faceInset : 0,
      ),
      outline: insetOutline ? borderColor : null,
      autofocus: autofocus,
      color: colors.focus,
      disabled: disabled,
      fill: fill,
      focusNode: focusNode,
      onActivate: onPressed,
      opacity: disabled && !prominent ? TRGeneratedOpacity.disabled : 1,
      builder:
          (
            effectiveFocusNode,
            statesController,
            effectiveOnPressed,
            backgroundBuilder,
          ) {
            final paintedStyle = style.copyWith(
              backgroundBuilder: backgroundBuilder,
            );
            // Material's button is the one node assistive technology treats as
            // the button, and it merges its child into itself. An explicit name
            // (icon button, loading state) therefore goes on the child, where it
            // merges into that node. On an outer wrapper it merged upward into
            // the nearest container instead, which left the button unnamed and
            // gave a pane header a sentence it did not own.
            final name = loading ? loadingLabel : _semanticLabel;
            final named = name == null
                ? content
                : Semantics(
                    label: name,
                    excludeSemantics: true,
                    child: content,
                  );
            return Semantics(
              enabled: !disabled,
              child: switch (appearance) {
                TRAppearance.solid => FilledButton(
                  autofocus: false,
                  focusNode: effectiveFocusNode,
                  onPressed: effectiveOnPressed,
                  statesController: statesController,
                  clipBehavior: Clip.none,
                  style: paintedStyle,
                  child: SelectionContainer.disabled(child: named),
                ),
                TRAppearance.outline => OutlinedButton(
                  autofocus: false,
                  focusNode: effectiveFocusNode,
                  onPressed: effectiveOnPressed,
                  statesController: statesController,
                  clipBehavior: Clip.none,
                  style: paintedStyle,
                  child: SelectionContainer.disabled(child: named),
                ),
                TRAppearance.ghost => TextButton(
                  autofocus: false,
                  focusNode: effectiveFocusNode,
                  onPressed: effectiveOnPressed,
                  statesController: statesController,
                  clipBehavior: Clip.none,
                  style: paintedStyle,
                  child: SelectionContainer.disabled(child: named),
                ),
              },
            );
          },
    );
    // A tight toolbar slot must not stretch a smaller face. Give Material
    // loose constraints so it can center the face inside its input padding.
    return comfortable && iconOnly
        ? Center(widthFactor: 1, heightFactor: 1, child: frame)
        : frame;
  }
}

/// Internal construction shared only with the split menu. Each half keeps
/// the normal command interaction, palette and keyboard ownership.
TRButton menuSegment({
  required Widget child,
  required TRUiSize size,
  required TRIntent intent,
  required VoidCallback? onPressed,
  String? label,
  FocusNode? focusNode,
}) => TRButton._(
  label != null,
  label == null ? null : EdgeInsets.zero,
  label,
  segment: label != null,
  appearance: TRAppearance.solid,
  intent: intent,
  loading: false,
  loadingLabel: null,
  uiSize: size,
  focusNode: focusNode,
  onPressed: onPressed,
  child: child,
);
