import '../tree_nav/tree_nav.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../internal/card_layout.dart';
import '../../internal/disclosure.dart';
import '../../internal/row_surface.dart';
import '../../theme.dart';
import '../../tokens.dart';
import '../../types.dart';
import '../../ui_density.dart';
import '../button/button.dart';

/// Choose a disclosure by where it sits, not by how it should look:
///
/// * [TRDisclosureRow] — a row of a list (TRSettingsForm, TRListCard,
///   TRDividedRows or TRNavigationGroup). It has the height, label, chevron
///   and focus behavior of the TRNavigationRow beside it.
/// * TRCollapsible — a bordered panel between form fields or on its own.
/// * [TRDisclosureButton] — a short text toggle such as "3 references".
/// * TRAccordion — several rows whose open state is coordinated.
///
/// Custom triggers (a chat dock, a sidebar folder) combine
/// [TRDisclosureIndicator] and [TRDisclosureRegion] so the glyph, motion and
/// semantics stay shared.
class TRDisclosureRow extends StatefulWidget implements TRSettingsRow {
  const TRDisclosureRow({
    required this.label,
    required this.content,
    this.description,
    this.leading,
    this.open,
    this.defaultOpen = false,
    this.onOpenChange,
    this.enabled = true,
    this.uiSize,
    super.key,
  }) : _placeholder = false;

  /// Loading stand-in with the loaded row's footprint and chevron. It is not
  /// focusable, not announced as a button and not dimmed. Wrap it in the
  /// app's loading region for a single announcement.
  const TRDisclosureRow.placeholder({
    required this.label,
    this.description,
    this.leading,
    this.uiSize,
    super.key,
  }) : content = const SizedBox.shrink(),
       open = false,
       defaultOpen = false,
       onOpenChange = null,
       enabled = false,
       _placeholder = true;

  final Widget label;

  /// Optional secondary line inside the same activation target. Pass
  /// non-interactive content; the row owns spacing and typography.
  final Widget? description;

  @override
  final Widget? leading;

  /// Revealed below the row, aligned with its label. Content starts a new
  /// layout context: put nested rows in their own TRDividedRows or
  /// TRNavigationGroup, never in another card.
  final Widget content;
  final bool? open;
  final bool defaultOpen;
  final ValueChanged<bool>? onOpenChange;
  final bool enabled;

  /// Overrides the size supplied by [TRUiDensityScope].
  final TRUiSize? uiSize;
  final bool _placeholder;

  @override
  State<TRDisclosureRow> createState() => _TRDisclosureRowState();
}

class _TRDisclosureRowState extends State<TRDisclosureRow> {
  late bool _uncontrolledOpen = widget.defaultOpen;

  bool get _open => widget.open ?? _uncontrolledOpen;

  void _set(bool next) {
    if (!widget.enabled || widget._placeholder || next == _open) return;
    if (widget.open == null) setState(() => _uncontrolledOpen = next);
    widget.onOpenChange?.call(next);
  }

  KeyEventResult _directional(LogicalKeyboardKey key) {
    final ltr = Directionality.of(context) == TextDirection.ltr;
    if (key == LogicalKeyboardKey.arrowRight) {
      _set(ltr);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft) {
      _set(!ltr);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final kind = RowListScope.directKindOf(context);
    assert(
      kind != null,
      'TRDisclosureRow must be a direct row of TRSettingsForm, TRListCard, '
      'TRDividedRows or TRNavigationGroup. Use TRCollapsible for a standalone '
      'panel and TRDisclosureButton for a short text toggle.',
    );
    final size = TRUiDensityScope.resolveSize(context, widget.uiSize);
    final rail = kind == RowListKind.settings
        ? outsideDisclosureContent<SettingsRail>(context)
        : null;
    final settings = rail != null;
    final cardInset = kind == RowListKind.divided
        ? outsideDisclosureContent<CardRowLayout>(context)?.inset
        : null;
    final open = !widget._placeholder && _open;
    final leading = settings && rail.icons
        ? SizedBox.square(
            dimension: SettingsRowMetrics.icon,
            child: IconTheme.merge(
              data: const IconThemeData(size: SettingsRowMetrics.icon),
              child: widget.leading ?? const SizedBox.shrink(),
            ),
          )
        : widget.leading;
    final row = RowSurface(
      label: widget.label,
      description: widget.description,
      leading: leading,
      settings: settings,
      active: open,
      enabled: widget.enabled,
      staticContent: widget._placeholder,
      kind: RowKind.leaf,
      cardInset: cardInset,
      disclosureOpen: open,
      showDisclosureIndicator: true,
      onPressed: widget._placeholder ? null : () => _set(!open),
      onDirectionalKey: widget._placeholder ? null : _directional,
      uiSize: size,
    );

    if (widget._placeholder) {
      return IgnorePointer(child: ExcludeFocus(child: row));
    }
    final inline = settings
        ? SettingsRowMetrics.inset
        : cardInset ?? TRSpacing.medium;
    final start = settings && rail.icons
        ? inline + SettingsRowMetrics.icon + SettingsRowMetrics.gap
        : inline;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          row,
          DisclosureRegion(
            open: open,
            child: DisclosureContentScope(
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                  start: start,
                  end: inline,
                  bottom: settings
                      ? SettingsRowMetrics.inset
                      : rowVerticalPadding(size),
                ),
                child: DefaultTextStyle.merge(
                  style: _contentStyle(context),
                  child: widget.content,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

TextStyle _contentStyle(BuildContext context) =>
    TRTypography.bodySm.copyWith(color: context.tinyrackTheme.textMuted);

/// A short text toggle that reveals content below it, such as
/// "3 references". The label and chevron share one button target.
class TRDisclosureButton extends StatefulWidget {
  const TRDisclosureButton({
    required this.label,
    required this.content,
    this.open,
    this.defaultOpen = false,
    this.onOpenChange,
    this.enabled = true,
    this.uiSize,
    super.key,
  });

  final Widget label;

  /// Revealed below the button at its start edge.
  final Widget content;
  final bool? open;
  final bool defaultOpen;
  final ValueChanged<bool>? onOpenChange;
  final bool enabled;

  /// Overrides the size supplied by [TRUiDensityScope].
  final TRUiSize? uiSize;

  @override
  State<TRDisclosureButton> createState() => _TRDisclosureButtonState();
}

class _TRDisclosureButtonState extends State<TRDisclosureButton> {
  late bool _uncontrolledOpen = widget.defaultOpen;

  @override
  Widget build(BuildContext context) {
    final open = widget.open ?? _uncontrolledOpen;
    final size = TRUiDensityScope.resolveSize(context, widget.uiSize);
    void toggle() {
      final next = !open;
      if (widget.open == null) setState(() => _uncontrolledOpen = next);
      widget.onOpenChange?.call(next);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TRButton(
            appearance: TRAppearance.ghost,
            alignment: TRButtonAlignment.contentStart,
            uiSize: widget.uiSize,
            onPressed: widget.enabled ? toggle : null,
            // Material merges its child into the button node; the expanded
            // state must be part of that node, not of a wrapper.
            child: Semantics(
              expanded: open,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: TRControlMetrics.gapOf(size),
                children: [
                  Flexible(child: widget.label),
                  DisclosureChevron(
                    open: open,
                    size: disclosureChevronSize(size),
                  ),
                ],
              ),
            ),
          ),
        ),
        DisclosureRegion(
          open: open,
          child: DisclosureContentScope(
            child: Padding(
              padding: const EdgeInsets.only(top: TRSpacing.extraSmall),
              child: DefaultTextStyle.merge(
                style: _contentStyle(context),
                child: widget.content,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The shared disclosure chevron for a custom trigger. Closed it points in
/// the reading direction; open it turns toward the revealed content. Set
/// [upward] when the content grows above the trigger. Announce the state on
/// the trigger with `Semantics(expanded:)`.
class TRDisclosureIndicator extends StatelessWidget {
  const TRDisclosureIndicator({
    required this.open,
    this.upward = false,
    this.uiSize,
    super.key,
  });
  final bool open;
  final bool upward;

  /// Overrides the size supplied by [TRUiDensityScope].
  final TRUiSize? uiSize;

  @override
  Widget build(BuildContext context) => DisclosureChevron(
    open: open,
    upward: upward,
    size: disclosureChevronSize(TRUiDensityScope.resolveSize(context, uiSize)),
  );
}

/// Reveals content controlled by a custom trigger with the shared disclosure
/// motion. Content stays mounted while it collapses and takes no focus,
/// pointer input or semantics once closing starts.
class TRDisclosureRegion extends StatelessWidget {
  const TRDisclosureRegion({
    required this.open,
    required this.child,
    super.key,
  });
  final bool open;
  final Widget child;

  @override
  Widget build(BuildContext context) => DisclosureRegion(
    open: open,
    child: DisclosureContentScope(child: child),
  );
}
