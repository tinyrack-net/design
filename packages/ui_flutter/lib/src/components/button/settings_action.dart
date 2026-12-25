import 'package:material_ui/material_ui.dart';

import '../../types.dart';
import 'button_widget.dart';

/// An independent trailing command for `TRNavigationRow.staticContent`.
///
/// The settings group owns the outer gutter and dividers. Pass the action
/// directly, without padding. Size is inherited from `TRUiDensityScope`.
/// The ghost button owns the entire hit target,
/// keyboard focus, loading state and accessible name. For navigation, values,
/// toggles and menus use their existing row or trailing slots instead.
class TRSettingsAction extends StatelessWidget {
  /// A visible text command.
  const TRSettingsAction({
    required this.label,
    required this.onPressed,
    this.intent = TRIntent.neutral,
    this.loading = false,
    this.loadingLabel,
    this.focusNode,
    super.key,
  }) : icon = null;

  /// An icon-only command with [label] as its tooltip and accessible name.
  const TRSettingsAction.icon({
    required Widget this.icon,
    required this.label,
    required this.onPressed,
    this.intent = TRIntent.neutral,
    this.loading = false,
    this.loadingLabel,
    this.focusNode,
    super.key,
  });

  final String label;
  final Widget? icon;
  final VoidCallback? onPressed;
  final TRIntent intent;
  final bool loading;
  final String? loadingLabel;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    if (icon case final glyph?) {
      return TRIconButton(
        icon: glyph,
        label: label,
        onPressed: onPressed,
        appearance: TRAppearance.ghost,
        intent: intent,
        loading: loading,
        loadingLabel: loadingLabel,
        focusNode: focusNode,
      );
    }
    return TRButton(
      onPressed: onPressed,
      appearance: TRAppearance.ghost,
      intent: intent,
      loading: loading,
      loadingLabel: loadingLabel ?? label,
      focusNode: focusNode,
      child: Text(label),
    );
  }
}
