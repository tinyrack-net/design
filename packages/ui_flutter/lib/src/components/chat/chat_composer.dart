import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart' show OrdinalSortKey;
import 'package:flutter/services.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../generated/tokens.g.dart';
import '../../internal/field_layout.dart';
import '../../internal/framed_actions.dart';
import '../../theme.dart';
import '../../ui_density.dart';
import '../../tokens.dart';
import '../../types.dart';
import '../button/button.dart';
import '../popover/popover.dart';
import '../spinner/spinner.dart';
import '../text/text.dart';
import '../text_field/text_field.dart';

/// Whether Enter sends on the current platform.
///
/// Hardware-keyboard platforms send on Enter and insert a line break on
/// Shift+Enter. On touch platforms Enter inserts a line break and the send
/// button sends, which is what mobile users expect. On the web the platform
/// reflects the device, so a phone browser behaves like the app.
bool trChatComposerEnterSends(TargetPlatform platform) => switch (platform) {
  TargetPlatform.android || TargetPlatform.iOS => false,
  _ => true,
};

/// A multi-line chat message input with a send button in one frame.
///
/// Toolbar controls step down one size. The editor keeps its normal height
/// and aligns its start with the visible leading icon, not the hit target.
/// In the inline layout the field and the button are each one control
/// tall and sit an equal inset from the frame on every side, so a single line
/// of text, the placeholder and the button share one center line. Extra
/// lines grow the field upward while the button stays on the last line.
///
/// While [running] is true the button becomes a stop button that calls
/// [onStop]; without [onStop] it shows a busy spinner instead. Enter sends on
/// hardware-keyboard platforms (Shift+Enter inserts a line break) and is left
/// to the input method during composition unless [sendWhileComposing] is set.
class TRChatComposer extends StatefulWidget {
  const TRChatComposer({
    required this.onSend,
    this.sendOptionsBuilder,
    this.sendOptionsTitle,
    this.controller,
    this.enabled = true,
    this.focusNode,
    this.contentInsertionConfiguration,
    this.contextMenuBuilder,
    this.hint,
    this.leading,
    this.attachments = const <Widget>[],
    this.accessory,
    this.secondaryAction,
    this.adaptive = false,
    this.expanded = false,
    this.canSendEmpty = false,
    this.scope,
    this.scopeIcon,
    this.toolbar,
    this.maxLines = 8,
    this.onStop,
    this.placeholder,
    this.running = false,
    this.showStopProgress = false,
    this.sendEnabled = true,
    this.sendWhileComposing = false,
    this.sendLabel = 'Send',
    this.sendIcon = LucideIcons.arrowUp,
    this.stopLabel = 'Stop',
    this.loadingLabel = 'Loading',
    super.key,
  }) : assert(maxLines >= 1, 'maxLines must be at least 1.');

  /// Called with the trimmed text when the user sends. The field is cleared.
  final ValueChanged<String> onSend;

  /// Optional alternatives on long press or secondary click of enabled send.
  /// Call `submit` with the handler for the chosen action. Only a selection
  /// consumes the draft. Short presses and Enter still use [onSend].
  final Widget Function(
    BuildContext context,
    void Function(ValueChanged<String> action) submit,
  )?
  sendOptionsBuilder;

  /// Heading for the send options popover or compact sheet.
  final Widget? sendOptionsTitle;

  /// Called when the user presses the stop button while [running].
  final VoidCallback? onStop;

  final TextEditingController? controller;
  final FocusNode? focusNode;

  /// Rich content accepted from the platform input method. Off by default.
  final ContentInsertionConfiguration? contentInsertionConfiguration;

  /// Overrides the selection toolbar; null keeps the platform default.
  final EditableTextContextMenuBuilder? contextMenuBuilder;

  /// Whether the field accepts input. A disabled composer cannot send.
  final bool enabled;

  /// Whether sending is possible right now, for example while a connection
  /// is being restored. Unlike [enabled] the field stays editable, so the
  /// user can keep writing; toggling [enabled] while someone types would
  /// restart the platform text input and drop keystrokes.
  final bool sendEnabled;

  /// On hardware-keyboard platforms, send the current text on Enter even
  /// when it includes unfinished IME input. Shift+Enter still inserts a break.
  final bool sendWhileComposing;

  /// Whether a reply is in progress. Sending is blocked until it ends.
  final bool running;

  /// Draw progress on the stop button perimeter without changing the button's
  /// size, accessible label or hit target. Turn off while awaiting user input.
  final bool showStopProgress;

  /// Text shown when the field is empty.
  final String? placeholder;

  /// Short help shown under the frame, such as a keyboard hint.
  final String? hint;

  /// A single line of context below the input. Omit for the compact layout.
  final String? scope;
  final IconData? scopeIcon;

  /// A control at the start of the action row, such as an attach button.
  ///
  /// Sits on the same line as the send button, before [toolbar].
  final Widget? leading;

  /// Pending attachments shown above the field until the message is sent,
  /// usually [TRChatAttachment]s. The strip scrolls sideways when it
  /// overflows. New attachments scroll into view at the trailing edge.
  final List<Widget> attachments;

  /// Share one row with square leading and accessory controls while the
  /// draft fits. Attachments, scope and toolbar content reserve a separate row.
  /// The same editor owns focus and composition throughout the transition.
  final bool adaptive;

  /// Reserve a row for multiple actions without replacing the adaptive editor.
  final bool expanded;

  /// A compact control just before the send button, such as a usage meter.
  final Widget? accessory;

  /// An additional square toolbar button between [accessory] and send.
  /// It participates in the collapsed width without forcing a second row.
  /// Supply a labelled control; the composer keeps editor focus on taps.
  final Widget? secondaryAction;

  /// Outer inset for a composer dock within the transcript column. Apply
  /// once around the dock, including any queue or location above the field.
  static EdgeInsets dockInsets({required bool mobile}) {
    const desktop = TRSpacing.twoExtraLarge + TRSpacing.small;
    final horizontal = mobile ? TRSpacing.twoExtraLarge : desktop;
    return EdgeInsets.fromLTRB(
      horizontal,
      0,
      horizontal,
      mobile ? TRSpacing.large : desktop,
    );
  }

  /// Whether a message with no text can be sent, for example when it carries
  /// [attachments].
  final bool canSendEmpty;

  /// Optional inline controls below the field, before the scope and send button.
  /// Receives bounded width, including on narrow screens.
  final Widget? toolbar;

  /// Most lines the field grows to before it scrolls.
  final int maxLines;

  /// Glyph for the primary action. Pair it with a matching [sendLabel].
  /// Stop and progress indicators always take precedence.
  final IconData sendIcon;

  /// Accessible name of the send button.
  final String sendLabel;

  /// Accessible name of the stop button.
  final String stopLabel;

  /// Accessible name of the busy indicator when there is no stop action.
  final String loadingLabel;

  @override
  State<TRChatComposer> createState() => _TRChatComposerState();
}

class _TRChatComposerState extends State<TRChatComposer> {
  final _editorScroll = ScrollController();
  TextEditingController? _ownController;
  FocusNode? _ownFocus;
  bool _hovered = false;

  TextEditingController get _controller =>
      widget.controller ?? (_ownController ??= TextEditingController());
  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _attach();
  }

  @override
  void didUpdateWidget(TRChatComposer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller ||
        oldWidget.focusNode != widget.focusNode) {
      _detach(
        oldWidget.controller ?? _ownController,
        oldWidget.focusNode ?? _ownFocus,
      );
      _attach();
    }
  }

  void _attach() {
    _controller.addListener(_changed);
    _focus
      ..addListener(_changed)
      ..onKeyEvent = _onKey;
  }

  void _detach(TextEditingController? controller, FocusNode? focus) {
    controller?.removeListener(_changed);
    focus?.removeListener(_changed);
    if (focus?.onKeyEvent == _onKey) focus?.onKeyEvent = null;
  }

  @override
  void dispose() {
    _detach(_controller, _focus);
    _options.dispose();
    _editorScroll.dispose();
    _ownController?.dispose();
    _ownFocus?.dispose();
    super.dispose();
  }

  void _changed() => setState(() {});

  Widget _adaptiveEditor(
    BuildContext context,
    Widget editor,
    TRUiSize size,
    double inset,
    Widget send,
    double halo,
    bool reduced,
  ) {
    final side = TRControlMetrics.heightOf(size);
    final start = widget.leading == null ? 0.0 : side;
    final end =
        side +
        (widget.accessory == null ? 0 : side + TRSpacing.small) +
        (widget.secondaryAction == null ? 0 : side + TRSpacing.small);
    Widget controls(Widget child) => TRUiDensityScope(
      density: TRUiDensityScope.of(context),
      controlSize: size,
      child: child,
    );
    return LayoutBuilder(
      builder: (context, bounds) {
        // Measure against the *collapsed* width even when expanded. Measuring
        // the current line count would oscillate when a wider editor unwraps.
        final room =
            bounds.maxWidth -
            start -
            end -
            2 * TRSpacing.small -
            2 * inset -
            TRSpacing.extraSmall;
        final text = _controller.text;
        var expand =
            MediaQuery.textScalerOf(
                      context,
                    ).scale(TRGeneratedTypographySizes.md) *
                    TRGeneratedTypographyLineHeights.md >
                side ||
            widget.expanded ||
            widget.attachments.isNotEmpty ||
            text.contains('\n') ||
            room < TRSpacing.twoExtraLarge;
        if (!expand && text.isNotEmpty) {
          final painter = TextPainter(
            text: TextSpan(
              text: text,
              style: DefaultTextStyle.of(context).style.merge(
                const TextStyle(
                  fontFamily: TRGeneratedFontFamilies.body,
                  fontSize: TRGeneratedTypographySizes.md,
                  height: TRGeneratedTypographyLineHeights.md,
                  letterSpacing: TRGeneratedTypographyTracking.none,
                ),
              ),
            ),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
            locale: Localizations.maybeLocaleOf(context),
            maxLines: 1,
          )..layout(maxWidth: room);
          expand =
              painter.didExceedMaxLines || painter.maxIntrinsicWidth > room;
          painter.dispose();
        }
        // Spend only the free half-gap beside the last control. Keep the
        // original rail on narrow frames where it could touch the leading slot.
        final available =
            bounds.maxWidth >= start + end + 2 * TRSpacing.small + halo
            ? halo
            : 0.0;
        return TweenAnimationBuilder<double>(
          tween: Tween(end: expand ? 1 : 0),
          duration: reduced ? Duration.zero : TRMotion.normal,
          curve: TRMotion.standard,
          child: editor,
          builder: (context, t, child) {
            // Keep the original hit bounds while the editor crosses the rail.
            final extra = (t == 0 || t == 1) ? available : 0.0;
            // Lift clear of the controls before widening into their columns.
            final narrow = 1 - ((t - .5) * 2).clamp(0.0, 1.0);
            // Anchor to the bottom, not the interpolated editor height: a
            // wrapped line can disappear again while the editor widens.
            // Keep one traversal order while the editor lifts above the
            // controls. Geometric ordering would swap them, and Flutter web
            // moves the focused text field in the DOM, which blurs it.
            Widget ordered(double order, Widget child) => Semantics(
              container: true,
              sortKey: OrdinalSortKey(order),
              child: child,
            );
            Widget rail(double x, double order, Widget child) =>
                Positioned.fill(
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: TRSpacing.small - (x > 0 ? extra : 0),
                      right: TRSpacing.small - (x > 0 ? extra : 0),
                      bottom: halo - (x > 0 ? extra : 0),
                    ),
                    child: Align(
                      alignment: AlignmentDirectional(x, 1),
                      child: ordered(order, controls(child)),
                    ),
                  ),
                );
            return Stack(
              children: [
                Padding(
                  padding: EdgeInsetsDirectional.only(
                    start: start * narrow,
                    end: end * narrow,
                    top: halo,
                    bottom: halo + (side + TRSpacing.extraSmall) * t,
                  ),
                  child: AnimatedSize(
                    duration: reduced ? Duration.zero : TRMotion.normal,
                    alignment: Alignment.bottomCenter,
                    curve: TRMotion.standard,
                    // Wrap the editor itself so the node keeps its bounds.
                    child: ordered(1, child!),
                  ),
                ),
                if (widget.leading case final leading?) rail(-1, 0, leading),
                rail(
                  1,
                  2,
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: TRSpacing.small - extra,
                    children: [
                      if (widget.accessory case final accessory?)
                        Padding(
                          padding: EdgeInsetsDirectional.only(
                            end: widget.secondaryAction == null ? 0 : extra,
                          ),
                          child: accessory,
                        ),
                      if (widget.secondaryAction case final action?)
                        TextFieldTapRegion(child: action),
                      TextFieldTapRegion(
                        // Enlarge the real Material and accessibility target, not
                        // a second gesture detector around the painted glyph.
                        child: FramedActions.icon(
                          compactIcon: extra > 0,
                          child: TRUiDensityScope(
                            density: TRUiDensityScope.of(context),
                            controlSize: extra > 0 ? TRUiSize.xl : size,
                            child: send,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  bool get _canSend =>
      widget.enabled &&
      widget.sendEnabled &&
      !widget.running &&
      (_controller.text.trim().isNotEmpty || widget.canSendEmpty);

  final _options = TRPanelController();

  void _send() => _submit(widget.onSend);

  void _submit(ValueChanged<String> action) {
    if (!_canSend) return;
    final text = _controller.text.trim();
    _controller.clear();
    action(text);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent ||
        !trChatComposerEnterSends(defaultTargetPlatform)) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey != LogicalKeyboardKey.enter &&
        event.logicalKey != LogicalKeyboardKey.numpadEnter) {
      return KeyEventResult.ignored;
    }
    if (HardwareKeyboard.instance.isShiftPressed ||
        (!widget.sendWhileComposing && _controller.value.composing.isValid)) {
      return KeyEventResult.ignored;
    }
    _send();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.tinyrackTheme;
    final focused = _focus.hasFocus;
    final stop = widget.running ? widget.onStop : null;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final active = _canSend || widget.running;
    final progress =
        widget.running && (stop == null || widget.showStopProgress);
    final glyph = progress
        ? Stack(
            key: ValueKey(('progress', stop != null)),
            alignment: Alignment.center,
            children: [
              // Take the actual button bounds, including inline and dense sizes.
              const SizedBox.expand(child: TRSpinner()),
              if (stop != null)
                Icon(LucideIcons.square, size: TRVisualSize.sm.iconSize),
            ],
          )
        : Icon(
            stop == null ? widget.sendIcon : LucideIcons.square,
            key: ValueKey(stop == null ? widget.sendIcon : LucideIcons.square),
          );
    // A single focus and hit target switches commands immediately. Only the
    // decorative glyph fades, never a second live button or tooltip.
    final iconButton = TRIconButton(
      label: stop != null
          ? widget.stopLabel
          : widget.running
          ? widget.loadingLabel
          : widget.sendLabel,
      intent: active ? TRIntent.primary : TRIntent.neutral,
      appearance: active ? TRAppearance.solid : TRAppearance.ghost,

      icon: reduced
          ? glyph
          : AnimatedSwitcher(duration: TRMotion.normal, child: glyph),
      onPressed: stop ?? (_canSend ? _send : null),
    );
    final options = widget.sendOptionsBuilder;
    final action = options == null || !_canSend
        ? iconButton
        : TRAdaptivePanel(
            controller: _options,
            placement: TRLayerPlacement.topEnd,
            title: widget.sendOptionsTitle,
            width: TRPanelWidth.medium,
            triggerBuilder: (context, toggle) => GestureDetector(
              onLongPress: toggle,
              onSecondaryTap: toggle,
              child: Tooltip(
                message: widget.sendLabel,
                triggerMode: TooltipTriggerMode.manual,
                excludeFromSemantics: true,
                child: iconButton,
              ),
            ),
            contentBuilder: (context) => options(context, (handler) {
              if (!mounted || !_options.isOpen) return;
              _options.close();
              _submit(handler);
            }),
          );
    // Flutter web dismisses the keyboard even on outside touch events.
    final button = TextFieldTapRegion(child: action);
    final adaptive =
        widget.adaptive && widget.scope == null && widget.toolbar == null;
    final inline =
        !adaptive &&
        widget.scope == null &&
        widget.toolbar == null &&
        widget.leading == null &&
        widget.accessory == null &&
        widget.secondaryAction == null &&
        widget.attachments.isEmpty;
    final toolbarSize = TRUiDensityScope.resolveSize(context, null).compactStep;
    // The plus stroke starts four units into a 24-unit Lucide view box.
    final glyphInset =
        TRControlMetrics.iconInsetOf(toolbarSize) +
        (TRControlMetrics.iconSizeOf(toolbarSize) / 6).floorToDouble();
    final editorStart = adaptive || widget.leading != null ? glyphInset : null;
    final rowHeight = TRControlMetrics.heightOf(toolbarSize);
    // Borrow from the frame, not the editor or the painted button. The
    // expanded editor leaves exactly one extraSmall gap above the rail.
    final halo =
        adaptive &&
            toolbarSize == TRUiSize.lg &&
            TRUiDensityScope.of(context) == TRUiDensity.comfortable
        ? TRSpacing.extraSmall
        : 0.0;
    // The outside arc and the circular send target share a center, both
    // when the one-line frame is a capsule and when the editor grows.
    final corner = adaptive
        ? rowHeight / 2 + TRSpacing.small + TRGeneratedBorders.defaultWidth
        : TRGeneratedRadii.chat;
    final field = TRTextField(
      controller: _controller,
      focusNode: _focus,
      contentInsertionConfiguration: widget.contentInsertionConfiguration,
      contextMenuBuilder: widget.contextMenuBuilder,
      appearance: TRFieldAppearance.plain,
      placeholder: widget.placeholder,
      enabled: widget.enabled,
      minLines: 1,
      maxLines: widget.maxLines,
      keyboardType: TextInputType.multiline,
      // _onKey consumes desktop Enter. Keys passed to the platform (such
      // as Shift+Enter) must insert a newline, not submit the draft.
      textInputAction: TextInputAction.newline,
      onEditingComplete: _controller.clearComposing,
      onSubmitted: (_) => _send(),
    );
    final scope = widget.scope;
    final hint = widget.hint;
    final controls = Row(
      spacing: TRSpacing.small,
      children: [
        ?widget.leading,
        if (widget.toolbar != null)
          Expanded(
            flex: 2,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: widget.toolbar!,
            ),
          )
        else if (widget.leading == null)
          const SizedBox(width: TRSpacing.extraSmall),
        if (widget.toolbar == null && scope == null) const Spacer(),
        if (scope != null) ...[
          if (widget.scopeIcon != null)
            Icon(
              widget.scopeIcon,
              size: TRSpacing.large,
              color: colors.textMuted,
            ),
          Expanded(
            child: Tooltip(
              message: scope,
              child: Text(
                scope,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: colors.textMuted),
              ),
            ),
          ),
        ],
        ?widget.accessory,
        if (widget.secondaryAction case final action?)
          TextFieldTapRegion(child: action),
        button,
      ],
    );
    final toolbar = TRUiDensityScope(
      density: TRUiDensityScope.of(context),
      controlSize: toolbarSize,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: TRSpacing.small),
        child: controls,
      ),
    );
    final editor = RawScrollbar(
      controller: _editorScroll,
      padding: EdgeInsets.zero,
      crossAxisMargin: TRSpacing.extraSmall,
      thickness: TRSpacing.extraSmall,
      radius: TRRadii.full,
      thumbColor: colors.borderStrong,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: TRSpacing.small),
        child: ScrollConfiguration(
          behavior: const _EditorScrollBehavior(),
          child: EmbeddedEditorScope(
            scrollController: _editorScroll,
            inset: editorStart,
            rowHeight: adaptive ? rowHeight : null,
            child: field,
          ),
        ),
      ),
    );
    final content = inline
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: TRSpacing.small,
            children: [
              Expanded(
                child: EmbeddedEditorScope(
                  scrollController: _editorScroll,
                  inset: null,
                  child: field,
                ),
              ),
              button,
            ],
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.attachments.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: TRSpacing.small,
                  ),
                  child: _TRChatAttachmentStrip(
                    halo: halo,
                    children: widget.attachments,
                  ),
                ),
              if (adaptive)
                _adaptiveEditor(
                  context,
                  editor,
                  toolbarSize,
                  glyphInset,
                  action,
                  halo,
                  reduced,
                )
              else ...[
                editor,
                toolbar,
              ],
            ],
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: TRSpacing.extraSmall,
      children: [
        MouseRegion(
          cursor: SystemMouseCursors.text,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            // A click on the frame's padding focuses the field.
            behavior: HitTestBehavior.translucent,
            onTap: widget.enabled ? _focus.requestFocus : null,
            child: AnimatedContainer(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : TRMotion.fast,
              curve: TRMotion.standard,
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(corner),
                border: Border.all(
                  // Typing focus is shown by the caret; the frame only
                  // strengthens, like a hovered field, so a click does not
                  // paint a keyboard focus ring.
                  color: (focused || _hovered) && widget.enabled
                      ? colors.borderStrong
                      : colors.border,
                  width: TRGeneratedBorders.defaultWidth,
                ),
              ),
              // Only the editor scroll rail spans the frame's inner width.
              padding: inline
                  ? const EdgeInsets.all(TRSpacing.small)
                  : EdgeInsets.only(
                      top: !adaptive && widget.attachments.isEmpty
                          ? TRSpacing.extraSmall
                          : TRSpacing.small -
                                (widget.attachments.isEmpty ? halo : 0),
                      bottom: TRSpacing.small - halo,
                    ),
              child: reduced || adaptive
                  ? content
                  : AnimatedSize(
                      duration: TRMotion.normal,
                      curve: TRMotion.standard,
                      alignment: Alignment.bottomCenter,
                      child: content,
                    ),
            ),
          ),
        ),
        if (hint != null)
          TRText(
            hint,
            variant: TRTextVariant.caption,
            color: TRTextColor.muted,
            align: TRTextAlign.center,
          ),
      ],
    );
  }
}

// EditableText explicitly re-enables automatic scrollbars for multiline
// fields. Suppress only its inner thumb; the frame paints the same position.
class _EditorScrollBehavior extends MaterialScrollBehavior {
  const _EditorScrollBehavior();

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;
}

/// The horizontally scrolling row of pending attachments above the field.
class _TRChatAttachmentStrip extends StatefulWidget {
  const _TRChatAttachmentStrip({required this.children, required this.halo});
  final double halo;
  final List<Widget> children;

  @override
  State<_TRChatAttachmentStrip> createState() => _TRChatAttachmentStripState();
}

class _TRChatAttachmentStripState extends State<_TRChatAttachmentStrip> {
  final _scroll = ScrollController(keepScrollOffset: false);

  @override
  void initState() {
    super.initState();
    _revealEnd(animate: false);
  }

  @override
  void didUpdateWidget(_TRChatAttachmentStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.children.length > oldWidget.children.length) {
      _revealEnd(animate: true);
    }
  }

  void _revealEnd({required bool animate}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final position = _scroll.position;
      if (position.extentAfter == 0) return;
      if (!animate || MediaQuery.disableAnimationsOf(context)) {
        _scroll.jumpTo(position.maxScrollExtent);
      } else {
        _scroll.animateTo(
          position.maxScrollExtent,
          duration: TRMotion.normal,
          curve: TRMotion.standard,
        );
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(
    BuildContext context,
  ) => NotificationListener<ScrollMetricsNotification>(
    onNotification: (notification) {
      // Resizing or deleting a tile can change the edges without scrolling.
      if (notification.depth == 0) setState(() {});
      return false;
    },
    child: ListenableBuilder(
      listenable: _scroll,
      builder: (context, child) => ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (bounds) {
          final position = _scroll.position;
          final width = (TRSpacing.extraLarge / bounds.width).clamp(0.0, 0.5);
          final rtl = position.axisDirection == AxisDirection.left;
          final left = rtl ? position.extentAfter : position.extentBefore;
          final right = rtl ? position.extentBefore : position.extentAfter;
          Color edge(double remaining) => Colors.white.withValues(
            alpha: 1 - (remaining / TRSpacing.extraLarge).clamp(0.0, 1.0),
          );
          return LinearGradient(
            colors: [edge(left), Colors.white, Colors.white, edge(right)],
            stops: [0, width, 1 - width, 1],
          ).createShader(bounds);
        },
        child: child,
      ),
      child: SingleChildScrollView(
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        // Reserve the overhanging remove badges inside the clipped viewport.
        padding: EdgeInsets.fromLTRB(
          TRSpacing.small,
          TRSpacing.small,
          TRSpacing.small,
          TRSpacing.small - widget.halo,
        ),
        child: Row(spacing: TRSpacing.medium, children: widget.children),
      ),
    ),
  );
}
