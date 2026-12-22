import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'dart:ui' show PointerDeviceKind;
import '../../internal/focus_source.dart';
import '../../internal/press_interaction.dart';

import '../../ui_density.dart';
import '../../generated/tokens.g.dart';
import '../../theme.dart';
import '../../tokens.dart';
import '../../types.dart';
import '../spinner/spinner.dart';

part 'button_interaction.dart';
part 'icon_button.dart';

/// Align the painted surface in toolbars or the content in a text column.
enum TRButtonAlignment { surface, contentStart }

// @tinyrack-preview button
// @tinyrack-preview icon-button
/// A Tinyrack command or form action.
class TRButton extends StatelessWidget {
  const TRButton({
    required this.child,
    required this.onPressed,
    this.appearance = TRAppearance.solid,
    this.alignment = TRButtonAlignment.surface,
    this.autofocus = false,
    this.focusNode,
    this.intent = TRIntent.neutral,
    this.loading = false,
    this.multiline = false,
    this.leading,
    this.loadingLabel,
    this.uiSize,
    super.key,
  }) : assert(
         alignment == TRButtonAlignment.surface ||
             appearance == TRAppearance.ghost,
         'Only ghost buttons can align to the content start.',
       ),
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
    required this.uiSize,
    this.autofocus = false,
    this.focusNode,
  }) : alignment = TRButtonAlignment.surface,
       leading = null,
       multiline = false;

  /// For inline ghost actions, align the first glyph with surrounding text.
  /// The feedback extends into the start gutter, never into the next command.
  final TRButtonAlignment alignment;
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
    final foreground = colors.foregroundFor(intent);
    final generated = Theme.of(context).brightness == Brightness.light
        ? TRGeneratedColors.light
        : TRGeneratedColors.dark;
    final disabled = onPressed == null || loading;
    final inline =
        alignment == TRButtonAlignment.contentStart &&
        appearance == TRAppearance.ghost;
    final size = switch (effectiveUiSize) {
      TRUiSize.sm => const Size(0, TRGeneratedControlMetrics.smHeight),
      TRUiSize.md => const Size(0, TRGeneratedControlMetrics.mdHeight),
      TRUiSize.lg => const Size(0, TRGeneratedControlMetrics.lgHeight),
      TRUiSize.xl => const Size(0, TRGeneratedControlMetrics.xlHeight),
    };
    final padding = switch (effectiveUiSize) {
      TRUiSize.sm => const EdgeInsets.symmetric(
        horizontal:
            TRGeneratedControlMetrics.smPaddingInline +
            TRGeneratedBorders.defaultWidth,
      ),
      TRUiSize.md => const EdgeInsets.symmetric(
        horizontal:
            TRGeneratedControlMetrics.mdPaddingInline +
            TRGeneratedBorders.defaultWidth,
      ),
      TRUiSize.lg => const EdgeInsets.symmetric(
        horizontal:
            TRGeneratedControlMetrics.lgPaddingInline +
            TRGeneratedBorders.defaultWidth,
      ),
      TRUiSize.xl => const EdgeInsets.symmetric(
        horizontal:
            TRGeneratedControlMetrics.xlPaddingInline +
            TRGeneratedBorders.defaultWidth,
      ),
    };
    final gap = switch (effectiveUiSize) {
      TRUiSize.sm => TRGeneratedControlMetrics.smGap,
      TRUiSize.md => TRGeneratedControlMetrics.mdGap,
      TRUiSize.lg => TRGeneratedControlMetrics.lgGap,
      TRUiSize.xl => TRGeneratedControlMetrics.xlGap,
    };
    final buttonForeground = appearance == TRAppearance.solid
        ? switch (intent) {
            TRIntent.neutral => colors.text,
            TRIntent.primary => colors.onPrimary,
            TRIntent.info => generated.onInfo,
            TRIntent.success => generated.onSuccess,
            TRIntent.warning => generated.onWarning,
            TRIntent.danger => generated.onDanger,
          }
        : intent == TRIntent.neutral
        ? colors.textMuted
        : foreground;
    Color fill({required bool hovered, required bool pressed}) {
      if (appearance != TRAppearance.solid) {
        final hoverColor = switch (intent) {
          TRIntent.neutral || TRIntent.primary => generated.surfaceHover,
          TRIntent.info => generated.infoSurfaceHover,
          TRIntent.success => generated.successSurfaceHover,
          TRIntent.warning => generated.warningSurfaceHover,
          TRIntent.danger => generated.dangerSurfaceHover,
        };
        final pressedColor = switch (intent) {
          TRIntent.neutral || TRIntent.primary => generated.surfaceSelected,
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
              ? generated.surfaceSelected
              : hovered
              ? generated.surfaceHover
              : generated.surfaceMuted,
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
      TRIntent.neutral => generated.controlBorder,
      TRIntent.primary => colors.primaryForeground,
      TRIntent.info => generated.infoBorder,
      TRIntent.success => generated.successBorder,
      TRIntent.warning => generated.warningBorder,
      TRIntent.danger => generated.dangerBorder,
    };
    final inset =
        (size.height - TRControlMetrics.lineHeightOf(effectiveUiSize)) / 2;
    // Borrow only the small gutter so the focus ring fits a compact pane.
    // Preserve the entire horizontal target by moving the balance to the end.
    const outset = TRSpacing.small;
    final insets = inline
        ? EdgeInsetsDirectional.only(
            start: outset,
            end: padding.horizontal - outset,
          ).resolve(Directionality.of(context))
        : padding;
    final style = ButtonStyle(
      alignment: inline ? AlignmentDirectional.centerStart : Alignment.center,
      mouseCursor: WidgetStateMouseCursor.clickable,
      animationDuration: Duration.zero,
      backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
      elevation: const WidgetStatePropertyAll(0),
      foregroundColor: WidgetStatePropertyAll(buttonForeground),
      fixedSize: multiline
          ? null
          : WidgetStatePropertyAll(Size.fromHeight(size.height)),
      minimumSize: WidgetStatePropertyAll(size),
      maximumSize: WidgetStatePropertyAll(
        Size(double.infinity, multiline ? double.infinity : size.height),
      ),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      padding: WidgetStatePropertyAll(
        _paddingOverride ??
            (multiline ? insets.copyWith(top: inset, bottom: inset) : insets),
      ),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      textStyle: WidgetStatePropertyAll(
        TRControlMetrics.labelStyleOf(effectiveUiSize),
      ),
      side: WidgetStatePropertyAll(switch (appearance) {
        TRAppearance.solid => BorderSide(
          color: Colors.transparent,
          width: TRGeneratedBorders.defaultWidth,
        ),
        TRAppearance.outline => BorderSide(
          color: borderColor,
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
    final content = loading
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ProgressIndicatorTheme(
                data: ProgressIndicatorThemeData(color: buttonForeground),
                child: const TRSpinner(uiSize: TRUiSize.md),
              ),
              if (!_hideChildWhenLoading) ...[
                SizedBox(width: gap),
                Flexible(child: child),
              ],
            ],
          )
        : label;
    final frame = _TRButtonInteractionFrame(
      contentStart: inline,
      autofocus: autofocus,
      color: colors.focus,
      disabled: disabled,
      fill: fill,
      focusNode: focusNode,
      onActivate: onPressed,
      opacity: disabled ? TRGeneratedOpacity.disabled : 1,
      builder: (effectiveFocusNode, statesController, effectiveOnPressed) {
        // Material's button is the one node assistive technology treats as
        // the button, and it merges its child into itself. An explicit name
        // (icon button, loading state) therefore goes on the child, where it
        // merges into that node. On an outer wrapper it merged upward into
        // the nearest container instead, which left the button unnamed and
        // gave a pane header a sentence it did not own.
        final name = loading ? loadingLabel : _semanticLabel;
        final named = name == null
            ? content
            : Semantics(label: name, excludeSemantics: true, child: content);
        return Semantics(
          enabled: !disabled,
          child: switch (appearance) {
            TRAppearance.solid => FilledButton(
              autofocus: false,
              focusNode: effectiveFocusNode,
              onPressed: effectiveOnPressed,
              statesController: statesController,
              style: style,
              child: SelectionContainer.disabled(child: named),
            ),
            TRAppearance.outline => OutlinedButton(
              autofocus: false,
              focusNode: effectiveFocusNode,
              onPressed: effectiveOnPressed,
              statesController: statesController,
              style: style,
              child: SelectionContainer.disabled(child: named),
            ),
            TRAppearance.ghost => TextButton(
              autofocus: false,
              focusNode: effectiveFocusNode,
              onPressed: effectiveOnPressed,
              statesController: statesController,
              style: style,
              child: SelectionContainer.disabled(child: named),
            ),
          },
        );
      },
    );
    return inline ? _ContentStart(outset: outset, child: frame) : frame;
  }
}

/// Grow the actual Material target, not just its paint. The parent owns the
/// available gutter and can still clip events outside its own bounds.
class _ContentStart extends SingleChildRenderObjectWidget {
  const _ContentStart({required this.outset, required super.child});
  final double outset;
  @override
  _RenderContentStart createRenderObject(BuildContext context) =>
      _RenderContentStart(outset, Directionality.of(context));
  @override
  void updateRenderObject(
    BuildContext context,
    _RenderContentStart renderObject,
  ) {
    renderObject.direction = Directionality.of(context);
  }
}

class _RenderContentStart extends RenderShiftedBox {
  _RenderContentStart(this.outset, this._direction) : super(null);
  final double outset;
  TextDirection _direction;
  set direction(TextDirection value) {
    if (_direction == value) return;
    _direction = value;
    markNeedsLayout();
  }

  BoxConstraints inner(BoxConstraints c) =>
      c.copyWith(minWidth: c.minWidth + outset, maxWidth: c.maxWidth + outset);
  Size outer(Size s) =>
      Size((s.width - outset).clamp(0.0, double.infinity), s.height);
  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.constrain(outer(child!.getDryLayout(inner(constraints))));
  @override
  double computeMinIntrinsicWidth(double height) =>
      (child!.getMinIntrinsicWidth(height) - outset).clamp(
        0.0,
        double.infinity,
      );
  @override
  double computeMaxIntrinsicWidth(double height) =>
      (child!.getMaxIntrinsicWidth(height) - outset).clamp(
        0.0,
        double.infinity,
      );
  @override
  double computeMinIntrinsicHeight(double width) =>
      child!.getMinIntrinsicHeight(width + outset);
  @override
  double computeMaxIntrinsicHeight(double width) =>
      child!.getMaxIntrinsicHeight(width + outset);
  @override
  void performLayout() {
    child!.layout(inner(constraints), parentUsesSize: true);
    size = constraints.constrain(outer(child!.size));
    (child!.parentData! as BoxParentData).offset = Offset(
      _direction == TextDirection.ltr ? -outset : 0,
      0,
    );
  }

  @override
  Rect get paintBounds =>
      (child!.parentData! as BoxParentData).offset & child!.size;
  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!paintBounds.contains(position) ||
        !hitTestChildren(result, position: position)) {
      return false;
    }
    result.add(BoxHitTestEntry(this, position));
    return true;
  }
}
