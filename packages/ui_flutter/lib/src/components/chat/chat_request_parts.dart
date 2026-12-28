import 'package:material_ui/material_ui.dart';
import 'package:flutter/gestures.dart' show kPrimaryButton;
import 'package:flutter/services.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../../generated/tokens.g.dart';
import '../../internal/disclosure_feedback.dart';
import '../../internal/focus_source.dart';
import '../../internal/settings_field.dart';
import '../../theme.dart';
import '../../tokens.dart';
import '../../types.dart';
import '../focus_ring/focus_ring.dart';
import '../text/text.dart';
import '../text_field/text_field.dart';

/// Answer rows for a [TRChatRequestCard]: one full-width row per option with
/// a radio or check glyph, and an optional free-text row at the end.
///
/// The list owns row height, the glyph rail and hover/press ink. Ink bleeds
/// into the card padding so glyphs and labels stay on the card's text rail.
/// With [multiple] false, [onSelect] fires once per tap and the caller usually
/// answers or advances right away; with [multiple] true each tap toggles.
class TRChatRequestOptions extends StatelessWidget {
  const TRChatRequestOptions({
    required this.options,
    required this.selected,
    required this.onSelect,
    this.multiple = false,
    this.otherController,
    this.otherPlaceholder,
    this.onOtherSubmitted,
    this.enabled = true,
    super.key,
  }) : assert(
         (otherController == null) == (otherPlaceholder == null),
         'A free-text row needs a controller and a placeholder.',
       );

  final List<String> options;

  /// Indices of the selected options.
  final Set<int> selected;
  final ValueChanged<int> onSelect;
  final bool multiple;

  /// Adds a free-text row after the options.
  final TextEditingController? otherController;
  final String? otherPlaceholder;
  final ValueChanged<String>? onOtherSubmitted;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final other = otherController;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (i, label) in options.indexed)
            _OptionRow(
              label: label,
              selected: selected.contains(i),
              multiple: multiple,
              onTap: enabled ? () => onSelect(i) : null,
            ),
          if (other != null)
            _RowFrame(
              leading: Icon(
                LucideIcons.pencil,
                size: TRGeneratedControlMetrics.mdIconSize,
                color: context.tinyrackTheme.textMuted,
              ),
              // Move the gap and end inset inside the painted editor.
              editor: true,
              child: SettingsFieldScope(
                inset: chatRequestRowInset,
                select: false,
                child: TRTextField(
                  controller: other,
                  placeholder: otherPlaceholder,
                  appearance: TRFieldAppearance.ghost,
                  enabled: enabled,
                  maxLines: 1,
                  textInputAction: TextInputAction.done,
                  onEditingComplete: other.clearComposing,
                  onSubmitted: onOtherSubmitted,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Rows pad their content by this much so hover ink never touches the text.
/// [TRChatRequestCard] insets an options body by this much less, which keeps
/// glyphs on the title rail.
const double chatRequestRowInset = TRSpacing.small;

/// Minimum row height: denser with a pointer, roomier for touch.
double _rowHeight(BuildContext context) =>
    MediaQuery.sizeOf(context).width >=
        TRGeneratedLayerMetrics.appShellSmBreakpoint
    ? TRGeneratedControlMetrics.mdHeight
    : TRGeneratedControlMetrics.xlHeight;

/// The shared geometry of option and free-text rows.
class _RowFrame extends StatelessWidget {
  const _RowFrame({
    required this.leading,
    required this.child,
    this.editor = false,
    this.vertical = 0,
  });

  final bool editor;
  final double vertical;
  final Widget leading;
  final Widget child;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(minHeight: _rowHeight(context)),
    child: Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        chatRequestRowInset,
        vertical,
        editor ? 0 : chatRequestRowInset,
        vertical,
      ),
      child: Row(
        spacing: editor ? 0 : chatRequestRowInset,
        children: [
          SizedBox(
            width: TRGeneratedControlMetrics.lgIconSize,
            child: Center(child: leading),
          ),
          Expanded(child: child),
        ],
      ),
    ),
  );
}

class _OptionRow extends StatefulWidget {
  const _OptionRow({
    required this.label,
    required this.selected,
    required this.multiple,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool multiple;
  final VoidCallback? onTap;

  @override
  State<_OptionRow> createState() => _OptionRowState();
}

class _OptionRowState extends State<_OptionRow> {
  bool _hovered = false;
  bool _focused = false;
  int? _pointer;

  void _end(PointerEvent event) {
    if (event.pointer == _pointer) setState(() => _pointer = null);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.tinyrackTheme;
    final onTap = widget.onTap;
    final enabled = onTap != null;
    final pressed = _pointer != null;
    final ink = !enabled
        ? Colors.transparent
        : pressed
        ? colors.surfacePressed
        : _hovered
        ? colors.surfaceHover
        : Colors.transparent;
    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() {
        _hovered = false;
        _pointer = null;
      }),
      child: Listener(
        onPointerDown: (event) {
          if (enabled && _pointer == null && event.buttons == kPrimaryButton) {
            setState(() => _pointer = event.pointer);
          }
        },
        onPointerUp: _end,
        onPointerCancel: _end,
        child: Semantics(
          container: true,
          button: !widget.multiple,
          checked: widget.selected,
          inMutuallyExclusiveGroup: !widget.multiple,
          enabled: enabled,
          label: widget.label,
          excludeSemantics: true,
          onTap: onTap,
          child: FocusableActionDetector(
            enabled: enabled,
            mouseCursor: enabled
                ? SystemMouseCursors.click
                : SystemMouseCursors.basic,
            onFocusChange: (value) => setState(() => _focused = value),
            shortcuts: const {
              SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
              SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
            },
            actions: {
              ActivateIntent: CallbackAction<ActivateIntent>(
                onInvoke: (_) {
                  onTap?.call();
                  return null;
                },
              ),
            },
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              onTapCancel: () => setState(() => _pointer = null),
              child: SelectionContainer.disabled(
                child: TRFocusRing(
                  focused: _focused,
                  child: DisclosureFeedback(
                    pressed: pressed,
                    color: ink,
                    child: _RowFrame(
                      vertical: TRSpacing.extraSmall,
                      leading: _Glyph(
                        selected: widget.selected,
                        multiple: widget.multiple,
                      ),
                      child: TRText(
                        widget.label,
                        variant: TRTextVariant.bodySm,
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

/// Radio circle or check square, sized to the icon rail.
class _Glyph extends StatelessWidget {
  const _Glyph({required this.selected, required this.multiple});

  final bool selected;
  final bool multiple;

  @override
  Widget build(BuildContext context) {
    final colors = context.tinyrackTheme;
    const size = TRGeneratedControlMetrics.lgIconSize;
    return AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : TRMotion.fast,
      curve: TRMotion.standard,
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: selected ? colors.primary : Colors.transparent,
        shape: multiple ? BoxShape.rectangle : BoxShape.circle,
        borderRadius: multiple ? const BorderRadius.all(TRRadii.small) : null,
        border: Border.all(
          color: selected ? colors.primary : colors.borderStrong,
          width: TRGeneratedBorders.strongWidth,
        ),
      ),
      child: !selected
          ? null
          : multiple
          ? Icon(
              LucideIcons.check,
              size: TRVisualSize.sm.iconSize,
              color: colors.onPrimary,
            )
          : Center(
              child: Container(
                width: TRGeneratedSpacing.sm,
                height: TRGeneratedSpacing.sm,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors.onPrimary,
                ),
              ),
            ),
    );
  }
}

/// Numbered circular tabs for a request with several questions. The reader
/// moves freely between questions; answered ones show a check.
///
/// Sits in [TRChatRequestCard.header]. Each tab keeps a control-height hit
/// target around a smaller painted circle so the strip stays one dense line.
class TRChatRequestSteps extends StatelessWidget {
  const TRChatRequestSteps({
    required this.count,
    required this.current,
    required this.onSelect,
    required this.semanticLabels,
    this.answered = const <int>{},
    this.label,
    super.key,
  }) : assert(count > 0),
       assert(current >= 0 && current < count);

  final int count;
  final int current;
  final ValueChanged<int> onSelect;

  /// Accessible name of each tab, e.g. the question.
  final List<String> semanticLabels;
  final Set<int> answered;

  /// Muted text after the tabs, e.g. "2 of 3".
  final String? label;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: TRGeneratedControlMetrics.mdHeight,
    child: Row(
      children: [
        // Pull the first circle onto the text rail: the hit target is wider
        // than what it paints.
        Transform.translate(
          offset: Offset(
            Directionality.of(context) == TextDirection.ltr
                ? -_tabInset
                : _tabInset,
            0,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < count; i++)
                _StepTab(
                  index: i,
                  current: i == current,
                  answered: answered.contains(i),
                  semanticLabel: i < semanticLabels.length
                      ? semanticLabels[i]
                      : '${i + 1}',
                  onTap: () => onSelect(i),
                ),
            ],
          ),
        ),
        if (label case final label?)
          Expanded(
            child: TRText(
              label,
              variant: TRTextVariant.caption,
              color: TRTextColor.muted,
              truncate: true,
            ),
          ),
      ],
    ),
  );
}

const _tabCircle = TRGeneratedSpacing.xl;
const _tabInset = (TRGeneratedControlMetrics.mdHeight - _tabCircle) / 2;

class _StepTab extends StatefulWidget {
  const _StepTab({
    required this.index,
    required this.current,
    required this.answered,
    required this.semanticLabel,
    required this.onTap,
  });

  final int index;
  final bool current;
  final bool answered;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  State<_StepTab> createState() => _StepTabState();
}

class _StepTabState extends State<_StepTab> with TRFocusSourceMixin {
  bool _hovered = false;
  bool _focused = false;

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

  @override
  Widget build(BuildContext context) {
    final colors = context.tinyrackTheme;
    final current = widget.current;
    final fill = current
        ? colors.primary
        : _hovered
        ? colors.surfaceHover
        : Colors.transparent;
    final foreground = current
        ? colors.onPrimary
        : widget.answered
        ? colors.text
        : colors.textMuted;
    return Semantics(
      container: true,
      button: true,
      selected: current,
      label: widget.semanticLabel,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowHoverHighlight: (value) => setState(() => _hovered = value),
        onFocusChange: (value) => setState(() => _focused = value),
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: SizedBox.square(
            dimension: TRGeneratedControlMetrics.mdHeight,
            child: Center(
              child: AnimatedContainer(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : TRMotion.fast,
                curve: TRMotion.standard,
                width: _tabCircle,
                height: _tabCircle,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: fill,
                  border: Border.all(
                    color: focusVisible(hasFocus: _focused)
                        ? colors.focus
                        : current
                        ? colors.primary
                        : widget.answered
                        ? colors.borderStrong
                        : colors.border,
                    width: focusVisible(hasFocus: _focused)
                        ? TRGeneratedBorders.focusWidth
                        : TRGeneratedBorders.defaultWidth,
                  ),
                ),
                child: Center(
                  child: widget.answered && !current
                      ? Icon(
                          LucideIcons.check,
                          size: TRVisualSize.sm.iconSize,
                          color: foreground,
                        )
                      : Text(
                          '${widget.index + 1}',
                          style: TextStyle(
                            color: foreground,
                            fontFamily: TRGeneratedFontFamilies.body,
                            fontSize: TRGeneratedTypographySizes.xs,
                            fontWeight: TRGeneratedFontWeights.strong,
                            height: TRGeneratedTypographyLineHeights.xs,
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
