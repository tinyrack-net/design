part of 'pane_header.dart';

/// A single-line title. The header owns truncation, spacing and the surface.
/// Prefer [TRPaneTitle.menu] for an adjacent, independently labelled menu.
sealed class TRPaneTitle {
  const TRPaneTitle._();
  const factory TRPaneTitle.text(String text) = _TextTitle;
  const factory TRPaneTitle.menu(
    String text, {
    required String label,
    required IconData icon,
    required List<Widget> menuChildren,
  }) = _MenuTitle;
  const factory TRPaneTitle.accessory({
    required Widget label,
    required Widget trailing,
  }) = _AccessoryTitle;

  /// For brand marks, live status, loading placeholders or a selector. Keep
  /// the inherited size and provide semantics for interactive content.
  const factory TRPaneTitle.custom(Widget child) = _CustomTitle;
  Widget _build();
}

final class _TextTitle extends TRPaneTitle {
  const _TextTitle(this.text) : super._();
  final String text;
  @override
  Widget _build() => Text(text, maxLines: 1, overflow: TextOverflow.ellipsis);
}

final class _CustomTitle extends TRPaneTitle {
  const _CustomTitle(this.child) : super._();
  final Widget child;
  @override
  Widget _build() => child;
}

final class _AccessoryTitle extends TRPaneTitle {
  const _AccessoryTitle({required this.label, required this.trailing})
    : super._();
  final Widget label, trailing;
  @override
  Widget _build() => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: TRSpacing.small,
    children: [
      Flexible(child: label),
      trailing,
    ],
  );
}

final class _MenuTitle extends StatelessWidget implements TRPaneTitle {
  const _MenuTitle(
    this.text, {
    required this.label,
    required this.icon,
    required this.menuChildren,
  });
  final String text, label;
  final IconData icon;
  final List<Widget> menuChildren;
  @override
  Widget _build() => this;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Flexible(child: _TextTitle(text)._build()),
      TRMenu.icon(label: label, icon: Icon(icon), menuChildren: menuChildren),
    ],
  );
}

/// Navigation inherits the pane's control size. Custom shell integrations
/// retain ownership of their accessible name, focus and platform behavior.
sealed class TRPaneLeading {
  const TRPaneLeading._();
  const factory TRPaneLeading.icon({
    required String label,
    required IconData icon,
    required VoidCallback? onPressed,
  }) = _LeadingIcon;
  const factory TRPaneLeading.custom(Widget child) = _CustomLeading;
  Widget _build();
}

final class _LeadingIcon extends TRPaneLeading {
  const _LeadingIcon({
    required this.label,
    required this.icon,
    required this.onPressed,
  }) : super._();
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  @override
  Widget _build() => TRIconButton(
    appearance: TRAppearance.ghost,
    label: label,
    icon: Icon(icon),
    onPressed: onPressed,
  );
}

final class _CustomLeading extends TRPaneLeading {
  const _CustomLeading(this.child) : super._();
  final Widget child;
  @override
  Widget _build() => child;
}

/// Escape hatch for stateful actions such as copy feedback or shell controls.
/// Use [TRPaneAction] for ordinary commands with automatic overflow.
final class TRPaneTrailing {
  const TRPaneTrailing.custom(this._children) : _singleLine = false;

  /// Fixed icon controls such as a selector and search. The title truncates
  /// first; the caller supplies up to three independently labelled targets.
  /// The pane mirrors the leading glyph inset and owns the gaps and surface.
  TRPaneTrailing.icons(Widget first, [Widget? second, Widget? third])
    : _children = [first, ?second, ?third],
      _singleLine = true;
  final bool _singleLine;
  final List<Widget> _children;
}
