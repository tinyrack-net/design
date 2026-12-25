import 'package:flutter/gestures.dart' show PointerDeviceKind, kPrimaryButton;
import '../tree_nav/tree_nav.dart';
import '../card/card.dart' show TRDividedRows;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../internal/card_layout.dart';
import '../../internal/disclosure.dart';
import '../../internal/row_surface.dart';
import '../../theme.dart';
import '../../tokens.dart';
import '../../types.dart';
import '../../ui_density.dart';
import '../../internal/inline_focus.dart';
import '../../internal/press_interaction.dart';
import '../../internal/focus_source.dart';
import '../../generated/tokens.g.dart';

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
    this.summary,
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
    this.summary,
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

  /// Short, non-interactive status (count or default). The whole header
  /// remains one accessible trigger; long translations wrap below the label.
  final Widget? summary;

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
      label: widget.summary == null
          ? widget.label
          : Padding(
              padding: EdgeInsetsDirectional.only(
                end: TRControlMetrics.labelGapOf(size),
              ),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: TRSpacing.small,
                children: [
                  widget.label,
                  DefaultTextStyle.merge(
                    style: TRTypography.bodySm.copyWith(
                      color: context.tinyrackTheme.textMuted,
                      fontWeight: TRGeneratedFontWeights.regular,
                    ),
                    child: widget.summary!,
                  ),
                ],
              ),
            ),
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
    final inline = settings ? rail.inset : cardInset ?? TRSpacing.medium;
    // Settings rows keep their click surfaces at the frame. The embedded
    // list, not the disclosure, insets field contents on both sides.
    final rows = settings && widget.content is TRDividedRows;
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
                  start: rows ? start - inline : start,
                  end: rows ? 0 : inline,
                  bottom: rows
                      ? 0
                      : settings
                      ? TRSpacing.small
                      : rowVerticalPadding(size),
                ),
                child: DefaultTextStyle.merge(
                  style: _contentStyle(context),
                  child: rows
                      ? ColoredBox(
                          color: Color.lerp(
                            context.tinyrackTheme.surfaceMuted,
                            context.tinyrackTheme.surface,
                            TRGeneratedOpacity.backdrop,
                          )!,
                          child: DisclosureRail(
                            inline,
                            settings: true,
                            child: widget.content,
                          ),
                        )
                      : widget.content,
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

class _TRDisclosureButtonState extends State<TRDisclosureButton>
    with TRFocusSourceMixin, TRTouchPressStateMixin<TRDisclosureButton> {
  bool _focused = false, _hovered = false, _space = false;
  int? _pointer;
  @override
  void initState() {
    super.initState();
    initFocusSource();
  }

  @override
  void dispose() {
    disposeFocusSource();
    super.dispose();
  }

  void _release(PointerEvent e) {
    if (e.pointer == _pointer) setState(() => _pointer = null);
  }

  void _toggle() {
    if (!widget.enabled) return;
    final next = !(widget.open ?? _uncontrolledOpen);
    if (widget.open == null) setState(() => _uncontrolledOpen = next);
    widget.onOpenChange?.call(next);
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (!widget.enabled) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.enter) {
      if (event is KeyDownEvent) _toggle();
      return KeyEventResult.handled;
    }
    if (event.logicalKey != LogicalKeyboardKey.space) {
      return KeyEventResult.ignored;
    }
    if (event is KeyDownEvent) setState(() => _space = true);
    if (event is KeyUpEvent && _space) {
      setState(() => _space = false);
      _toggle();
    }
    return KeyEventResult.handled;
  }

  late bool _uncontrolledOpen = widget.defaultOpen;

  @override
  Widget build(BuildContext context) {
    final open = widget.open ?? _uncontrolledOpen;
    final inset = DisclosureRail.of(context, widget);
    final size = TRUiDensityScope.resolveSize(context, widget.uiSize);
    final colors = context.tinyrackTheme;
    final ring = focusVisible(hasFocus: _focused);
    final color = _hovered || ring || open ? colors.text : colors.textMuted;
    final minHeight = TRControlMetrics.heightOf(size);
    final ink = Opacity(
      opacity: !widget.enabled
          ? TRGeneratedOpacity.disabled
          : _space || touchPressed || _pointer != null
          ? TRGeneratedOpacity.hover
          : 1,
      child: CustomPaint(
        foregroundPainter: InlineFocusRingPainter(
          color: colors.focus,
          visible: ring,
        ),
        child: DefaultTextStyle.merge(
          style: TRTypography.bodySm.copyWith(color: color),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: TRSpacing.extraSmall,
            children: [
              Flexible(child: widget.label),
              DisclosureChevron(
                open: open,
                size: TRSpacing.medium,
                color: color,
              ),
            ],
          ),
        ),
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: inset ?? 0),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Semantics(
              container: true,
              button: true,
              enabled: widget.enabled,
              expanded: open,
              child: Focus(
                canRequestFocus: widget.enabled,
                skipTraversal: !widget.enabled,
                onKeyEvent: _key,
                onFocusChange: (v) => setState(() {
                  _focused = v;
                  if (!v) _space = false;
                }),
                child: MouseRegion(
                  onEnter: (_) => setState(() => _hovered = true),
                  onExit: (_) => setState(() {
                    _hovered = false;
                    _pointer = null;
                  }),
                  child: Listener(
                    onPointerDown: (e) {
                      if (widget.enabled &&
                          e.buttons == kPrimaryButton &&
                          e.kind == PointerDeviceKind.mouse) {
                        setState(() => _pointer = e.pointer);
                      }
                    },
                    onPointerCancel: _release,
                    onPointerUp: _release,
                    child: touchTarget(
                      onTap: widget.enabled ? _toggle : null,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: minHeight,
                          minWidth: minHeight,
                        ),
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          widthFactor: 1,
                          heightFactor: 1,
                          child: ink,
                        ),
                      ),
                    ),
                  ),
                ),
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
                child: inset == null
                    ? widget.content
                    : DisclosureRail(inset, child: widget.content),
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
