import '../../internal/disclosure.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/gestures.dart' show kPrimaryButton;
import '../../internal/disclosure_feedback.dart';
import 'package:flutter/services.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../../generated/tokens.g.dart';
import '../../internal/loading_motion.dart';
import '../../internal/optical.dart';
import '../../layout_flow.dart';
import '../../internal/motion_boundary.dart';
import '../../theme.dart';
import '../../tokens.dart';
import '../../types.dart';
import '../../ui_density.dart';
import '../button/button.dart';
import '../focus_ring/focus_ring.dart';
import '../spinner/spinner.dart';
import '../text/text.dart';

export 'chat_composer.dart';
export 'chat_parts.dart';
export 'chat_request_card.dart';
export 'chat_request_parts.dart';

/// Reading styles follow text density, not the toolbar size. Renderers own block
/// layout and links, and should let MediaQuery scale the text exactly once.
/// These roles inherit the transcript foreground unless explicitly colored.
abstract final class TRChatTypography {
  /// Reading and bubble copy share a font size, not their line height.
  static TextStyle bodyOf(BuildContext context) =>
      TRUiDensityScope.of(context) == TRUiDensity.comfortable
      ? body.copyWith(
          fontSize: TRGeneratedTypographySizes.readingBodyComfortable,
        )
      : body;
  static TextStyle codeOf(BuildContext context) =>
      TRUiDensityScope.of(context) == TRUiDensity.comfortable
      ? code.copyWith(
          fontSize: TRGeneratedTypographySizes.readingCodeComfortable,
        )
      : code;
  static final body = TRTypography.body.copyWith(
    height: TRGeneratedTypographyLineHeights.reading,
  );
  static final h1 = TRTypography.headingSm.copyWith(
    fontSize: TRGeneratedTypographySizes.readingTitle,
    height: TRGeneratedTypographyLineHeights.md,
  );
  static final h2 = h1.copyWith(fontSize: TRGeneratedTypographySizes.lg);
  static final h3 = h1.copyWith(fontSize: TRGeneratedTypographySizes.md);
  static const code = TRTypography.code;
  static const blockSpacing = TRGeneratedSpacing.lg;
  static const listIndent = TRGeneratedSpacing.xl;
  static const columnWidth = TRGeneratedLayerMetrics.appShellSmBreakpoint;
}

/// Owns the horizontal gutter of a full-width transcript row. Wrap message
/// content and actions separately, inside the same reading-width constraint.
/// For actions, pass a button or a compact Row directly. The leading ghost
/// icon (trailing for user messages) uses the gutter for its transparent hit
/// margin. Focus, semantics and the full target stay with the original control.
class TRChatInset extends StatelessWidget {
  const TRChatInset({required this.child, super.key})
    : user = false,
      _actions = false;
  const TRChatInset.actions({required this.child, this.user = false, super.key})
    : _actions = true;

  static const horizontal = TRLayoutGap.pageBlock;
  final Widget child;
  final bool user;
  final bool _actions;

  @override
  Widget build(BuildContext context) {
    if (!_actions) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: horizontal),
        child: child,
      );
    }
    final edge = edgePadding(
      horizontal,
      opticalInset(context, child, start: !user),
    );
    return Padding(
      padding: EdgeInsetsDirectional.only(
        start: user ? horizontal : edge,
        end: user ? edge : horizontal,
      ),
      child: child,
    );
  }
}

/// One assistant response. Progress and small actions share a single rail.
/// Allow wrapped or scaled status text to grow rather than clipping it.
class TRChatResponse extends StatelessWidget {
  const TRChatResponse({this.body, this.footer, super.key})
    : assert(body != null || footer != null);

  final Widget? body;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: TRSpacing.extraSmall,
    children: [
      if (body case final content?)
        DefaultTextStyle.merge(
          style: TRChatTypography.bodyOf(context),
          child: content,
        ),
      if (footer case final child?)
        ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: TRGeneratedControlMetrics.mdHeight,
          ),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            heightFactor: 1,
            child: child,
          ),
        ),
    ],
  );
}

/// Visual state of a tool or status entry in a chat transcript.
enum TRChatToolStatus { running, succeeded, failed, denied }

/// Semantic emphasis of a leading visual in a chat message row.
enum TRChatMessageTone { defaultTone, muted, primary, danger }

/// How a chat message's leading visual aligns with its content.
enum TRChatMessageAlignment { firstLine, center }

// @tinyrack-preview chat
/// A start-aligned chat row with a shared leading icon rail.
class TRChatMessageRow extends StatelessWidget {
  const TRChatMessageRow({
    required this.icon,
    required this.child,
    this.tone = TRChatMessageTone.muted,
    this.alignment = TRChatMessageAlignment.firstLine,
    this.textVariant = TRTextVariant.body,
    this.semanticLabel,
    super.key,
  });

  final IconData icon;
  final Widget child;
  final TRChatMessageTone tone;

  /// Aligns the leading icon to the first text line by default. Use [TRChatMessageAlignment.center]
  /// when [child] is a compound surface rather than prose.
  final TRChatMessageAlignment alignment;

  /// Typography role that defines the first-line extent.
  final TRTextVariant textVariant;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final iconSize = TRVisualSize.sm.iconSize;
    final lineExtent = _scaledLineExtent(context, textVariant);
    final firstLine = alignment == TRChatMessageAlignment.firstLine;
    final leadingInset = firstLine && lineExtent > iconSize
        ? (lineExtent - iconSize) / 2
        : 0.0;
    final contentInset = firstLine && iconSize > lineExtent
        ? (iconSize - lineExtent) / 2
        : 0.0;
    final row = Padding(
      padding: EdgeInsets.symmetric(vertical: TRSpacing.of(context).xs),
      child: Row(
        crossAxisAlignment: firstLine
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          Padding(
            padding: EdgeInsets.only(top: leadingInset),
            child: SizedBox(
              width: TRGeneratedControlMetrics.mdIconSize,
              child: Icon(
                icon,
                size: iconSize,
                color: switch (tone) {
                  TRChatMessageTone.defaultTone => context.tinyrackTheme.text,
                  TRChatMessageTone.muted => context.tinyrackTheme.textMuted,
                  TRChatMessageTone.primary =>
                    context.tinyrackTheme.primaryForeground,
                  TRChatMessageTone.danger =>
                    context.tinyrackTheme.dangerForeground,
                },
              ),
            ),
          ),
          SizedBox(width: TRSpacing.of(context).sm),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: contentInset),
              child: child,
            ),
          ),
        ],
      ),
    );
    final label = semanticLabel;
    return label == null
        ? row
        : Semantics(
            container: true,
            label: label,
            excludeSemantics: true,
            child: row,
          );
  }
}

double _scaledLineExtent(BuildContext context, TRTextVariant variant) {
  final style = switch (variant) {
    TRTextVariant.caption => TRGeneratedTextStyles.caption,
    TRTextVariant.label => TRGeneratedTextStyles.label,
    TRTextVariant.body => TRGeneratedTextStyles.body,
    TRTextVariant.bodySm => TRGeneratedTextStyles.bodySm,
    TRTextVariant.code => TRGeneratedTextStyles.code,
    TRTextVariant.headingSm => TRGeneratedTextStyles.headingSm,
    TRTextVariant.headingMd => TRGeneratedTextStyles.headingMd,
    TRTextVariant.headingLg => TRGeneratedTextStyles.headingLg,
    TRTextVariant.display => TRGeneratedTextStyles.display,
    TRTextVariant.displayLg => TRGeneratedTextStyles.displayLg,
  };
  return MediaQuery.textScalerOf(context).scale(style.fontSize!) *
      style.height!;
}

/// An end-aligned bubble for user-authored chat content.
class TRChatUserBubble extends StatelessWidget {
  const TRChatUserBubble({
    required this.child,
    this.semanticLabel,
    this.maxWidth = TRGeneratedMeasurements.measureLg,
    super.key,
  });

  /// The parent still constrains the bubble on narrow screens.
  final double maxWidth;

  final Widget child;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final bubble = Align(
      alignment: AlignmentDirectional.centerEnd,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: context.tinyrackTheme.surfaceMuted,
            borderRadius: BorderRadius.all(
              Radius.circular(TRRadii.of(context).chat),
            ),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: TRSpacing.of(context).bubbleInline,
              vertical: TRSpacing.of(context).bubbleBlock,
            ),
            child: DefaultTextStyle.merge(
              style: TRTypography.body.copyWith(
                fontSize: TRChatTypography.bodyOf(context).fontSize,
                color: context.tinyrackTheme.text,
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
    final label = semanticLabel;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: TRSpacing.of(context).xs),
      child: label == null
          ? bubble
          : Semantics(container: true, label: label, child: bubble),
    );
  }
}

/// An expandable chat tool row with a compact action and status summary.
class TRChatToolDisclosure extends StatefulWidget {
  const TRChatToolDisclosure({
    required this.icon,
    required this.label,
    required this.status,
    required this.statusLabel,
    required this.details,
    this.secondaryLabel,
    this.subject,
    this.compactSuccess = false,
    this.compact = false,
    this.nested = false,
    this.inlineSubject = false,
    this.joinBefore = false,
    this.joinAfter = false,
    this.issueLabel,
    this.pinnedInset,
    this.open,
    this.defaultOpen = false,
    this.onOpenChange,
    super.key,
  }) : onPressed = null;

  /// Open a single activity directly without an intermediate disclosure.
  /// Adjacent rows need no gap. Status remains in the accessible button name.
  const TRChatToolDisclosure.action({
    required this.icon,
    required this.label,
    required this.status,
    required this.statusLabel,
    required VoidCallback this.onPressed,
    this.compact = true,
    this.compactSuccess = true,
    this.nested = false,
    this.inlineSubject = false,
    this.joinBefore = false,
    this.joinAfter = false,
    this.issueLabel,
    this.secondaryLabel,
    this.subject,
    super.key,
  }) : open = null,
       pinnedInset = null,
       defaultOpen = false,
       onOpenChange = null,
       details = const SizedBox.shrink();

  final VoidCallback? onPressed;

  /// Leading glyph of a standard row. Compact history shows its status there.
  final IconData icon;
  final String label;

  /// Optional short detail, such as elapsed time. Compact rows show it at the
  /// end of the line, standard rows after [label].
  final String? secondaryLabel;

  /// Optional target, on a second line in standard and [nested] rows and
  /// beside the label in other compact ones. The host decides what to reveal.
  final String? subject;

  /// Concise problems in a compact row, shown instead of [statusLabel].
  final String? issueLabel;

  final TRChatToolStatus status;
  final String statusLabel;

  /// Replace repeated success labels with a check in lists of steps.
  /// The accessible name always includes the full status.
  final bool compactSuccess;

  /// Dense, low-emphasis row for transcript history. It owns the clearance to
  /// neighboring messages, inside its touch target, so no outer gap is needed.
  final bool compact;

  /// A compact row listed inside another disclosure's details.
  final bool nested;

  /// Keep a nested compact target beside its label, truncating before the
  /// trailing status and chevron. The row remains a single accessible button.
  final bool inlineSubject;

  /// Keeps the header of an open disclosure this far below the top of the
  /// enclosing viewport while its details scroll, so it can always be closed.
  final double? pinnedInset;

  /// Another compact activity row touches this edge. Drops its clearance.
  final bool joinBefore, joinAfter;
  final Widget details;
  final bool? open;
  final bool defaultOpen;
  final ValueChanged<bool>? onOpenChange;

  @override
  State<TRChatToolDisclosure> createState() => _TRChatToolDisclosureState();
}

class _TRChatToolDisclosureState extends State<TRChatToolDisclosure> {
  late bool _uncontrolledOpen = widget.defaultOpen;
  bool _focused = false;
  bool _hovered = false;
  int? _pointer;
  final _pinned = GlobalKey();

  /// Closing a pinned header must leave it where the reader pressed it.
  void _unpin() {
    final box = _pinned.currentContext?.findRenderObject();
    final position = Scrollable.maybeOf(context)?.position;
    if (box is! _RenderPinnedDisclosure || position == null) return;
    final shift = box._shift;
    if (shift > 0) position.jumpTo(position.pixels - shift);
  }

  void _release() {
    if (_pointer != null) setState(() => _pointer = null);
  }

  void _end(PointerEvent event) {
    if (event.pointer == _pointer) _release();
  }

  @override
  Widget build(BuildContext context) {
    final open = widget.open ?? _uncontrolledOpen;
    final colors = context.tinyrackTheme;
    final displayLabel = switch (widget.secondaryLabel) {
      final secondary? when secondary.isNotEmpty =>
        '${widget.label} $secondary',
      _ => widget.label,
    };

    void toggle() {
      if (widget.onPressed case final action?) {
        action();
        return;
      }
      final next = !open;
      if (!next) _unpin();
      if (widget.open == null) setState(() => _uncontrolledOpen = next);
      widget.onOpenChange?.call(next);
    }

    final pressed = _pointer != null;
    final header = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() {
        _hovered = false;
        _pointer = null;
      }),
      child: Listener(
        onPointerDown: (event) {
          if (_pointer == null && event.buttons == kPrimaryButton) {
            setState(() => _pointer = event.pointer);
          }
        },
        onPointerUp: _end,
        onPointerCancel: _end,
        child: Semantics(
          container: true,
          button: true,
          expanded: widget.onPressed == null ? open : null,
          label: [
            widget.label,
            if (widget.secondaryLabel case final secondary?
                when secondary.isNotEmpty)
              secondary,
            if (widget.subject case final subject? when subject.isNotEmpty)
              subject,
            if (widget.issueLabel case final issue? when issue.isNotEmpty)
              issue,
            widget.statusLabel,
          ].join(', '),
          excludeSemantics: true,
          onTap: toggle,
          child: FocusableActionDetector(
            mouseCursor: SystemMouseCursors.click,
            onFocusChange: (value) => setState(() => _focused = value),
            shortcuts: const {
              SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
              SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
            },
            actions: {
              ActivateIntent: CallbackAction<ActivateIntent>(
                onInvoke: (_) {
                  toggle();
                  return null;
                },
              ),
            },
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: toggle,
              onTapCancel: _release,
              child: _CompactClearance(
                before: widget.compact && !widget.nested && !widget.joinBefore,
                after: widget.compact && !widget.nested && !widget.joinAfter,
                child: TRFocusRing(
                  focused: _focused,
                  child: DisclosureFeedback(
                    pressed: pressed,
                    color: pressed
                        ? colors.surfacePressed
                        : _hovered
                        ? colors.surfaceHover
                        : Colors.transparent,
                    child: widget.compact
                        ? _CompactActivityHeader(
                            label: widget.label,
                            secondary: widget.secondaryLabel,
                            subject: widget.subject,
                            issue: widget.issueLabel,
                            status: widget.status,
                            statusLabel: widget.statusLabel,
                            stacked: widget.nested && !widget.inlineSubject,
                            open: open,
                          )
                        : _ActivityHeader(
                            label: displayLabel,
                            subject: widget.subject,
                            status: widget.status,
                            statusLabel: widget.statusLabel,
                            icon: widget.icon,
                            compactSuccess: widget.compactSuccess,
                            open: open,
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    // Details can contain other disclosures or copy buttons. Keep their
    // gestures, focus and accessibility nodes independent of the header.
    // Dragging away cancels activation; it must not select the label
    // when the transcript owns a SelectionArea. Details stay selectable.
    final title = SelectionContainer.disabled(child: header);
    if (widget.onPressed != null) return title;
    return _PinnedDisclosure(
      key: _pinned,
      position: Scrollable.maybeOf(context)?.position,
      inset: open ? widget.pinnedInset : null,
      color: colors.surface,
      header: title,
      details: DisclosureRegion(
        open: open,
        child: widget.compact
            ? _CompactDetails(nested: widget.nested, child: widget.details)
            : Padding(
                padding: EdgeInsetsDirectional.only(
                  top: TRSpacing.of(context).sm,
                  bottom: TRSpacing.of(context).md,
                  start:
                      TRGeneratedControlMetrics.mdIconSize +
                      TRSpacing.of(context).sm,
                ),
                child: widget.details,
              ),
      ),
    );
  }
}

/// Space around the painted row that still belongs to its touch target.
class _CompactClearance extends StatelessWidget {
  const _CompactClearance({
    required this.before,
    required this.after,
    required this.child,
  });
  final bool before, after;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(
      top: before ? TRGeneratedControlMetrics.mdGap : 0,
      bottom: after ? TRGeneratedControlMetrics.mdGap : 0,
    ),
    child: child,
  );
}

/// A rule marks where a group ends. Rows inside it add no second rule.
class _CompactDetails extends StatelessWidget {
  const _CompactDetails({required this.nested, required this.child});
  final bool nested;
  final Widget child;

  @override
  Widget build(BuildContext context) => nested
      ? Padding(
          padding: EdgeInsetsDirectional.only(
            start:
                TRGeneratedControlMetrics.mdIconSize + TRSpacing.of(context).sm,
            top: TRSpacing.of(context).xs,
            bottom: TRSpacing.of(context).sm,
          ),
          child: child,
        )
      : Padding(
          padding: EdgeInsets.only(bottom: TRSpacing.of(context).md),
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: BorderDirectional(
                start: BorderSide(color: context.tinyrackTheme.border),
              ),
            ),
            child: Padding(
              padding: EdgeInsetsDirectional.only(
                start: TRSpacing.of(context).md,
                // Keep the nested feedback outset inside the animated clip.
                end: TRSpacing.small,
              ),
              child: child,
            ),
          ),
        );
}

/// One quiet line on fixed rails: status first, then the text, with problems,
/// time and the chevron at the end. Preparation shares it without a chevron.
class _CompactActivityHeader extends StatelessWidget {
  const _CompactActivityHeader({
    required this.label,
    required this.status,
    required this.statusLabel,
    this.secondary,
    this.subject,
    this.issue,
    this.open,
    this.stacked = false,
  });
  final String label, statusLabel;
  final String? secondary, subject, issue;
  final TRChatToolStatus status;
  final bool? open;

  /// Show the subject on its own line, for steps told apart by their target.
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final colors = context.tinyrackTheme;
    // Both resolve to the same small size, below the reading text.
    final variant = TRUiDensityScope.of(context) == TRUiDensity.comfortable
        ? TRTextVariant.caption
        : TRTextVariant.bodySm;
    final style = TRTypography.resolve(
      context,
      variant,
    ).copyWith(color: colors.textMuted);
    final settled =
        status == TRChatToolStatus.failed || status == TRChatToolStatus.denied;
    final problem = issue ?? (settled ? statusLabel : null);
    final target = subject != null && subject!.isNotEmpty ? subject : null;
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: TRGeneratedControlMetrics.mdHeight,
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: TRSpacing.of(context).xs),
        child: LayoutBuilder(
          builder: (context, constraints) => Row(
            children: [
              SizedBox(
                width: TRGeneratedControlMetrics.mdIconSize,
                child: Center(
                  child: _TRChatStatusGlyph(
                    // One failed step is ordinary: the work goes on after it.
                    icon: switch (status) {
                      TRChatToolStatus.succeeded => LucideIcons.check,
                      TRChatToolStatus.failed => LucideIcons.x,
                      _ => null,
                    },
                    status: status,
                    quiet: true,
                  ),
                ),
              ),
              SizedBox(width: TRSpacing.of(context).sm),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text.rich(
                      TextSpan(
                        text: label,
                        children: [
                          if (target != null && !stacked)
                            TextSpan(
                              text: ' $target',
                              style: TextStyle(color: colors.textPlaceholder),
                            ),
                        ],
                      ),
                      style: style,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (target != null && stacked)
                      TRText(
                        target,
                        variant: TRTextVariant.caption,
                        color: TRTextColor.muted,
                        truncate: true,
                      ),
                  ],
                ),
              ),
              if (problem != null && problem.isNotEmpty) ...[
                SizedBox(width: TRSpacing.of(context).sm),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: constraints.maxWidth / 3,
                  ),
                  child: TRText(
                    problem,
                    variant: variant,
                    color: TRTextColor.muted,
                    truncate: true,
                  ),
                ),
              ],
              if (secondary case final text? when text.isNotEmpty) ...[
                SizedBox(width: TRSpacing.of(context).sm),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: constraints.maxWidth / 3,
                  ),
                  child: TRText(
                    text,
                    variant: variant,
                    color: TRTextColor.muted,
                    truncate: true,
                  ),
                ),
              ],
              if (open case final open?) ...[
                SizedBox(width: TRSpacing.of(context).xs),
                DisclosureChevron(
                  open: open,
                  size: TRGeneratedControlMetrics.smIconSize,
                  color: colors.textMuted,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Stacks a header and its details, and holds the header [inset] below the top
/// of the enclosing viewport while the details scroll beneath it. The header
/// never leaves the bounds of its own disclosure.
class _PinnedDisclosure extends MultiChildRenderObjectWidget {
  _PinnedDisclosure({
    super.key,
    required this.position,
    required this.inset,
    required this.color,
    required Widget header,
    required Widget details,
  }) : super(children: [header, details]);
  final ScrollPosition? position;
  final double? inset;
  final Color color;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderPinnedDisclosure(position, inset, color);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderPinnedDisclosure renderObject,
  ) => renderObject.update(position, inset, color);
}

class _PinnedParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderPinnedDisclosure extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _PinnedParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _PinnedParentData> {
  _RenderPinnedDisclosure(this._position, this._inset, this._color);
  ScrollPosition? _position;
  double? _inset;
  Color _color;

  void update(ScrollPosition? position, double? inset, Color color) {
    if (position != _position) {
      if (attached) {
        _position?.removeListener(_scrolled);
        position?.addListener(_scrolled);
      }
      _position = position;
    }
    if (inset == _inset && color == _color) return;
    _inset = inset;
    _color = color;
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  void _scrolled() {
    if (_inset == null) return;
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _position?.addListener(_scrolled);
  }

  @override
  void detach() {
    _position?.removeListener(_scrolled);
    super.detach();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _PinnedParentData) {
      child.parentData = _PinnedParentData();
    }
  }

  double get _shift {
    final inset = _inset;
    final header = firstChild;
    final viewport = RenderAbstractViewport.maybeOf(this);
    if (inset == null || header == null || viewport == null) return 0;
    final top = localToGlobal(Offset.zero, ancestor: viewport).dy;
    final room = size.height - header.size.height;
    return room <= 0 ? 0 : (inset - top).clamp(0.0, room);
  }

  @override
  void performLayout() {
    final width = constraints.maxWidth;
    final inner = BoxConstraints.tightFor(width: width);
    var y = 0.0;
    for (var child = firstChild; child != null; child = childAfter(child)) {
      child.layout(inner, parentUsesSize: true);
      (child.parentData! as _PinnedParentData).offset = Offset(0, y);
      y += child.size.height;
    }
    size = constraints.constrain(Size(width, y));
  }

  @override
  double computeMinIntrinsicHeight(double width) => _sum(width);
  @override
  double computeMaxIntrinsicHeight(double width) => _sum(width);
  double _sum(double width) {
    var height = 0.0;
    for (var child = firstChild; child != null; child = childAfter(child)) {
      height += child.getMaxIntrinsicHeight(width);
    }
    return height;
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final inner = BoxConstraints.tightFor(width: constraints.maxWidth);
    var height = 0.0;
    for (var child = firstChild; child != null; child = childAfter(child)) {
      height += child.getDryLayout(inner).height;
    }
    return constraints.constrain(Size(constraints.maxWidth, height));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final header = firstChild!;
    final details = childAfter(header)!;
    context.paintChild(
      details,
      offset + (details.parentData! as _PinnedParentData).offset,
    );
    final shift = _shift;
    final at = offset + Offset(0, shift);
    // Only cover the details while they actually pass beneath the header.
    if (shift > 0) {
      context.canvas.drawRect(at & header.size, Paint()..color = _color);
    }
    context.paintChild(header, at);
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    super.applyPaintTransform(child, transform);
    if (child == firstChild) transform.translateByDouble(0, _shift, 0, 1);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final header = firstChild!;
    final details = childAfter(header)!;
    bool hit(RenderBox child, Offset at) => result.addWithPaintOffset(
      offset: at,
      position: position,
      hitTest: (result, local) => child.hitTest(result, position: local),
    );
    final at = Offset(0, _shift);
    if (hit(header, at)) return true;
    // A pinned header is opaque: never press a step hidden behind it.
    if ((at & header.size).contains(position)) return false;
    return hit(details, (details.parentData! as _PinnedParentData).offset);
  }
}

/// The header of a standard, full-width tool row.
class _ActivityHeader extends StatelessWidget {
  const _ActivityHeader({
    required this.label,
    required this.status,
    required this.statusLabel,
    this.subject,
    required this.icon,
    required this.open,
    this.compactSuccess = false,
  });
  final String label, statusLabel;
  final String? subject;
  final TRChatToolStatus status;
  final IconData icon;
  final bool open;
  final bool compactSuccess;
  @override
  Widget build(BuildContext context) {
    final colors = context.tinyrackTheme;
    final statusColor = _statusColor(colors, status);
    return ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: MediaQuery.sizeOf(context).width >= 600
            ? TRGeneratedControlMetrics.lgHeight
            : TRGeneratedControlMetrics.xlHeight,
      ),
      child: Padding(
        // The leading rail starts at the transcript edge, like
        // TRChatStatusRow. Only the chevron needs an end inset.
        padding: EdgeInsetsDirectional.only(
          end: TRSpacing.of(context).xs,
          top: TRSpacing.of(context).sm,
          bottom: TRSpacing.of(context).sm,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) => Row(
            children: [
              SizedBox(
                width: TRGeneratedControlMetrics.mdIconSize,
                child: Icon(
                  icon,
                  size: TRVisualSize.sm.iconSize,
                  color: statusColor,
                ),
              ),
              SizedBox(width: TRSpacing.of(context).sm),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _ActivityLabel(
                      label: label,
                      status: status,
                      truncate: true,
                    ),
                    if (subject case final text? when text.isNotEmpty)
                      TRText(
                        text,
                        variant: TRTextVariant.caption,
                        color: TRTextColor.muted,
                        truncate: true,
                      ),
                  ],
                ),
              ),
              SizedBox(width: TRSpacing.of(context).sm),
              if (status != TRChatToolStatus.running) ...[
                if (compactSuccess && status == TRChatToolStatus.succeeded)
                  Icon(
                    LucideIcons.check,
                    size: TRVisualSize.sm.iconSize,
                    color: statusColor,
                  )
                else
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: constraints.maxWidth / 2,
                    ),
                    child: _ActivityLabel(
                      truncate: true,
                      label: statusLabel,
                      status: status,
                    ),
                  ),
                SizedBox(width: TRSpacing.of(context).xs),
              ],
              DisclosureChevron(
                open: open,
                size: TRGeneratedControlMetrics.mdIconSize,
                color: colors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A compact status entry in a chat transcript.
///
/// A status that reports something the reader can do about it — a step that
/// failed and can be run again, a load that can be retried — carries
/// [actionLabel] and [onAction]. Without them the row is inert, which is what
/// most statuses are.
class TRChatStatusRow extends StatelessWidget {
  /// A non-interactive running step before details exist. Matches a compact
  /// tool disclosure, including its accessible status and clearance.
  const TRChatStatusRow.preparing({
    required this.label,
    required String this.statusLabel,
    this.joinBefore = false,
    super.key,
  }) : _notice = false,
       status = TRChatToolStatus.running,
       icon = null,
       actionLabel = null,
       onAction = null;
  final String? statusLabel;

  /// The preceding row is a compact activity that touches this one.
  final bool joinBefore;

  /// Replaces preparation without moving previous messages. The notice is
  /// inert and may grow when the message wraps or text scaling increases.
  const TRChatStatusRow.notice({
    required this.label,
    required this.status,
    this.icon,
    super.key,
  }) : _notice = true,
       joinBefore = false,
       statusLabel = null,
       actionLabel = null,
       onAction = null;
  final bool _notice;

  const TRChatStatusRow({
    required this.label,
    required this.status,
    this.icon,
    this.actionLabel,
    this.onAction,
    super.key,
  }) : _notice = false,
       joinBefore = false,
       statusLabel = null,
       assert(
         (actionLabel == null) == (onAction == null),
         'An action needs both a label and a callback.',
       );

  final String label;
  final TRChatToolStatus status;
  final IconData? icon;

  /// Name of the action a reader can take, or null when there is none.
  final String? actionLabel;

  /// Called when the reader takes the action.
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    if (statusLabel case final trailing?) {
      return Semantics(
        container: true,
        role: SemanticsRole.status,
        label: '$label, $trailing',
        excludeSemantics: true,
        child: _CompactClearance(
          before: !joinBefore,
          after: true,
          child: _CompactActivityHeader(
            label: label,
            status: this.status,
            statusLabel: trailing,
          ),
        ),
      );
    }
    final action = onAction;
    // The status text is one accessible name; the action is a control of its
    // own beside it, so the container wraps only the part it describes.
    final status = Semantics(
      container: true,
      label: label,
      excludeSemantics: true,
      child: Row(
        children: [
          SizedBox(
            width: TRGeneratedControlMetrics.mdIconSize,
            child: Center(
              child: _TRChatStatusGlyph(icon: icon, status: this.status),
            ),
          ),
          SizedBox(width: TRSpacing.of(context).sm),
          Expanded(
            child: _ActivityLabel(label: label, status: this.status),
          ),
        ],
      ),
    );
    if (_notice) {
      return ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight:
              TRGeneratedControlMetrics.mdHeight +
              2 * TRGeneratedControlMetrics.mdGap,
        ),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          heightFactor: 1,
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: TRSpacing.of(context).xs),
            child: status,
          ),
        ),
      );
    }
    return Padding(
      padding: EdgeInsets.symmetric(vertical: TRSpacing.of(context).xs),
      child: action == null
          ? status
          : Row(
              children: [
                Expanded(child: status),
                SizedBox(width: TRSpacing.of(context).sm),
                TRButton(
                  appearance: TRAppearance.ghost,
                  uiSize: TRUiDensityScope.secondaryActionSize(context),
                  onPressed: action,
                  child: TRText(actionLabel!, variant: TRTextVariant.bodySm),
                ),
              ],
            ),
    );
  }
}

// Keep the text rail fixed when a short activity replaces a long one.
// The enclosing header/status owns the accessible name, including during fades.
class _ActivityLabel extends StatelessWidget {
  const _ActivityLabel({
    required this.label,
    required this.status,
    this.truncate = false,
  });
  final String label;
  final TRChatToolStatus status;
  final bool truncate;

  @override
  Widget build(BuildContext context) {
    final text = TRText(
      label,
      key: ValueKey(label),
      variant: TRTextVariant.bodySm,
      color: status == TRChatToolStatus.failed
          ? TRTextColor.danger
          : TRTextColor.muted,
      truncate: truncate,
    );
    if (status != TRChatToolStatus.running ||
        MediaQuery.disableAnimationsOf(context)) {
      return text;
    }
    return _TRChatRunningText(
      child: AnimatedSwitcher(
        duration: TRMotion.normal,
        layoutBuilder: (current, previous) => Stack(
          alignment: AlignmentDirectional.centerStart,
          children: [...previous, ?current],
        ),
        child: text,
      ),
    );
  }
}

/// Leading glyph of a status row.
///
/// A running status without a caller icon shows a spinning [TRSpinner]. A
/// static loader glyph next to shimmering text reads as stuck: the eye looks
/// for rotation in a loader shape. Reduced motion keeps the static glyph.
class _TRChatStatusGlyph extends StatelessWidget {
  const _TRChatStatusGlyph({
    required this.icon,
    required this.status,
    this.quiet = false,
  });

  /// Tell states apart by shape alone, as in compact history.
  final bool quiet;

  final IconData? icon;
  final TRChatToolStatus status;

  @override
  Widget build(BuildContext context) {
    if (icon == null &&
        status == TRChatToolStatus.running &&
        !MediaQuery.disableAnimationsOf(context)) {
      return const TRSpinner(
        uiSize: TRVisualSize.sm,
        variant: TRSpinnerVariant.muted,
      );
    }
    return Icon(
      icon ?? _statusIcon(status),
      size: TRVisualSize.sm.iconSize,
      color: quiet
          ? context.tinyrackTheme.textMuted
          : _statusColor(context.tinyrackTheme, status),
    );
  }
}

class _TRChatRunningText extends StatefulWidget {
  const _TRChatRunningText({required this.child});

  final Widget child;

  @override
  State<_TRChatRunningText> createState() => _TRChatRunningTextState();
}

class _TRChatRunningTextState extends State<_TRChatRunningText> {
  @override
  Widget build(BuildContext context) {
    final motion = loadingMotion(context);
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    final colors = context.tinyrackTheme;
    final textDirection = Directionality.of(context);
    return AnimatedBuilder(
      animation: motion,
      child: widget.child,
      builder: (context, child) => TRMotionBoundary(
        progress: motion.value,
        child: ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) {
            final progress = textDirection == TextDirection.ltr
                ? motion.value
                : 1 - motion.value;
            final center = bounds.width * (-1 + 3 * progress);
            return LinearGradient(
              colors: <Color>[
                colors.textMuted,
                Color.lerp(
                  colors.textMuted,
                  colors.text,
                  TRGeneratedOpacity.disabled,
                )!,
                colors.textMuted,
              ],
            ).createShader(
              Rect.fromLTWH(
                center - bounds.width,
                0,
                bounds.width * 2,
                bounds.height,
              ),
            );
          },
          child: child,
        ),
      ),
    );
  }
}

Color _statusColor(TinyrackThemeData colors, TRChatToolStatus status) =>
    switch (status) {
      TRChatToolStatus.running ||
      TRChatToolStatus.succeeded => colors.textMuted,
      TRChatToolStatus.failed => colors.dangerForeground,
      TRChatToolStatus.denied => colors.textMuted,
    };

IconData _statusIcon(TRChatToolStatus status) => switch (status) {
  TRChatToolStatus.running => LucideIcons.loaderCircle,
  TRChatToolStatus.succeeded => LucideIcons.circleCheck,
  TRChatToolStatus.failed => LucideIcons.circleX,
  TRChatToolStatus.denied => LucideIcons.ban,
};
