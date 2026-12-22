part of 'button_widget.dart';

/// An icon slot with the same outer square and resting glyph as a ghost
/// button. Use this contract on stateful icon wrappers, never on a framed
/// control. Resolve the size here and pass it through to the actual button.
abstract interface class TRGhostIconSlot {
  TRUiSize? ghostIconSize(BuildContext context);
}

/// An icon-only Tinyrack action with a required accessible label.
class TRIconButton extends StatelessWidget {
  const TRIconButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.appearance = TRAppearance.solid,
    this.autofocus = false,
    this.focusNode,
    this.intent = TRIntent.neutral,
    this.loading = false,
    this.loadingLabel,
    this.uiSize,
    super.key,
  });

  final Widget icon;
  final String label;
  final VoidCallback? onPressed;
  final TRAppearance appearance;
  final bool autofocus;
  final FocusNode? focusNode;
  final TRIntent intent;
  final bool loading;
  final String? loadingLabel;

  /// Overrides the size supplied by [TRUiDensityScope].
  final TRUiSize? uiSize;

  @override
  Widget build(BuildContext context) {
    final effectiveUiSize = TRUiDensityScope.resolveSize(context, uiSize);
    final size = TRControlMetrics.heightOf(effectiveUiSize);
    final iconSize = TRControlMetrics.iconSizeOf(effectiveUiSize);
    final button = SizedBox.square(
      dimension: size,
      child: TRButton._(
        true,
        EdgeInsets.zero,
        label,
        appearance: appearance,
        autofocus: autofocus,
        focusNode: focusNode,
        intent: intent,
        loading: loading,
        loadingLabel: loadingLabel ?? label,
        onPressed: onPressed,
        uiSize: effectiveUiSize,
        child: IconTheme.merge(
          data: IconThemeData(size: iconSize),
          child: icon,
        ),
      ),
    );
    // Notification layers can live above the navigator.
    if (Overlay.maybeOf(context) == null ||
        context.findAncestorWidgetOfExactType<Tooltip>() != null) {
      return button;
    }
    return Tooltip(message: label, excludeFromSemantics: true, child: button);
  }
}
