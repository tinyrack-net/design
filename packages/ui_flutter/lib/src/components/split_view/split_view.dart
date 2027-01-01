import '../../tokens.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../generated/tokens.g.dart';
import '../../theme.dart';

/// A controlled two-pane layout with an accessible resizable separator.
class TRSplitView extends StatefulWidget {
  const TRSplitView({
    required this.first,
    required this.second,
    required this.ratio,
    required this.separatorLabel,
    required this.onRatioChanged,
    this.onRatioChangeEnd,
    this.axis = Axis.horizontal,
    this.insetDivider = false,
    this.minFirstExtent = TRGeneratedMeasurements.splitPaneMinExtent,
    this.minSecondExtent = TRGeneratedMeasurements.splitPaneMinExtent,
    super.key,
  }) : assert(ratio >= 0 && ratio <= 1),
       assert(minFirstExtent >= 0),
       assert(minSecondExtent >= 0);

  final Widget first;
  final Widget second;
  final Axis axis;

  /// Keep unframed content clear of the drag target. The splitter owns both
  /// inner gutters; callers own the outer edges. Extents include the gutter.
  final bool insetDivider;
  final double ratio;
  final String separatorLabel;
  final double minFirstExtent;
  final double minSecondExtent;
  final ValueChanged<double> onRatioChanged;
  final ValueChanged<double>? onRatioChangeEnd;

  @override
  State<TRSplitView> createState() => _TRSplitViewState();
}

class _TRSplitViewState extends State<TRSplitView> {
  final FocusNode _focusNode = FocusNode();
  bool _hovered = false;
  bool _focused = false;
  bool _dragging = false;
  double? _dragRatio;
  double? _lastReportedRatio;

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  double _clamp(double ratio, double available) {
    if (available <= 0) return 0.5;
    if (widget.minFirstExtent + widget.minSecondExtent > available) {
      return ratio.clamp(0.0, 1.0);
    }
    return ratio.clamp(
      widget.minFirstExtent / available,
      1 - widget.minSecondExtent / available,
    );
  }

  void _report(double ratio, double available) {
    final next = _clamp(ratio, available);
    _lastReportedRatio = next;
    widget.onRatioChanged(next);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final dividerExtent = TRGeneratedBorders.defaultWidth;
      final interactionExtent = TRSpacing.of(context).sm;
      final total = widget.axis == Axis.horizontal
          ? constraints.maxWidth
          : constraints.maxHeight;
      final available = (total - dividerExtent).clamp(0.0, double.infinity);
      final ratio = _clamp(_dragRatio ?? widget.ratio, available);
      final firstExtent = available * ratio;
      final secondExtent = available - firstExtent;
      final direction = Directionality.of(context);
      Widget pane(Widget child, bool first) {
        if (!widget.insetDivider) return child;
        final gap = TRSpacing.of(context).lg;
        return Padding(
          padding: widget.axis == Axis.horizontal
              ? EdgeInsetsDirectional.only(
                  start: first ? 0 : gap,
                  end: first ? gap : 0,
                )
              : EdgeInsets.only(top: first ? 0 : gap, bottom: first ? gap : 0),
          child: child,
        );
      }

      final first = SizedBox(
        width: widget.axis == Axis.horizontal ? firstExtent : null,
        height: widget.axis == Axis.vertical ? firstExtent : null,
        child: pane(widget.first, true),
      );
      final second = SizedBox(
        width: widget.axis == Axis.horizontal ? secondExtent : null,
        height: widget.axis == Axis.vertical ? secondExtent : null,
        child: pane(widget.second, false),
      );
      final separator = _separator(
        context,
        available: available,
        ratio: ratio,
        direction: direction,
      );
      final layout = widget.axis == Axis.horizontal
          ? Row(
              children: <Widget>[
                first,
                SizedBox(width: dividerExtent),
                second,
              ],
            )
          : Column(
              children: <Widget>[
                first,
                SizedBox(height: dividerExtent),
                second,
              ],
            );
      final interactionOffset =
          firstExtent - (interactionExtent - dividerExtent) / 2;
      return Stack(
        fit: StackFit.passthrough,
        children: <Widget>[
          layout,
          if (widget.axis == Axis.horizontal)
            PositionedDirectional(
              start: interactionOffset,
              width: interactionExtent,
              height: constraints.maxHeight,
              child: separator,
            )
          else
            Positioned(
              top: interactionOffset,
              width: constraints.maxWidth,
              height: interactionExtent,
              child: separator,
            ),
        ],
      );
    },
  );

  Widget _separator(
    BuildContext context, {
    required double available,
    required double ratio,
    required TextDirection direction,
  }) {
    final colors = context.tinyrackTheme;
    final horizontal = widget.axis == Axis.horizontal;
    final cursor = horizontal
        ? SystemMouseCursors.resizeLeftRight
        : SystemMouseCursors.resizeUpDown;
    void adjust(double delta) {
      final directionSign = horizontal && direction == TextDirection.rtl
          ? -1.0
          : 1.0;
      // Accumulate on the live drag value, not the ratio this build rendered:
      // a pointer can deliver several moves before the next frame. Keep the
      // stored value unclamped so travel past a minimum extent is owed back
      // before the divider follows the pointer again.
      final base = _dragRatio ?? widget.ratio;
      final next = base + delta * directionSign / available;
      setState(() => _dragRatio = next);
      _report(next, available);
    }

    void resetDrag() {
      setState(() {
        _dragging = false;
        _dragRatio = null;
        _lastReportedRatio = null;
      });
    }

    void startDrag(DragStartDetails _) => setState(() => _dragging = true);
    void cancelDrag() {
      if (_dragging) resetDrag();
    }

    void finish() {
      widget.onRatioChangeEnd?.call(_lastReportedRatio ?? ratio);
      resetDrag();
    }

    final active = _dragging || _focused;
    final lineColor = active
        ? colors.focus
        : _hovered
        ? colors.borderStrong
        : colors.border;
    final gripColor = active
        ? colors.focus
        : _hovered
        ? colors.text
        : colors.textMuted;
    final thickness = TRSpacing.of(context).xs;
    final length = TRSpacing.of(context).size2xl;
    final line = Center(
      child: SizedBox(
        width: horizontal ? TRGeneratedBorders.defaultWidth : double.infinity,
        height: horizontal ? double.infinity : TRGeneratedBorders.defaultWidth,
        child: ColoredBox(color: lineColor),
      ),
    );
    return Semantics(
      label: widget.separatorLabel,
      slider: true,
      value: '${(ratio * 100).round()}%',
      increasedValue: '${((ratio + 0.05).clamp(0, 1) * 100).round()}%',
      decreasedValue: '${((ratio - 0.05).clamp(0, 1) * 100).round()}%',
      onIncrease: () {
        adjust(TRSpacing.of(context).lg);
        finish();
      },
      onDecrease: () {
        adjust(-TRSpacing.of(context).lg);
        finish();
      },
      child: Focus(
        focusNode: _focusNode,
        onFocusChange: (value) => setState(() => _focused = value),
        onKeyEvent: (_, event) {
          if (event is! KeyDownEvent) return KeyEventResult.ignored;
          final increase = horizontal
              ? event.logicalKey == LogicalKeyboardKey.arrowRight
              : event.logicalKey == LogicalKeyboardKey.arrowDown;
          final decrease = horizontal
              ? event.logicalKey == LogicalKeyboardKey.arrowLeft
              : event.logicalKey == LogicalKeyboardKey.arrowUp;
          if (!increase && !decrease) return KeyEventResult.ignored;
          adjust(
            increase ? TRSpacing.of(context).lg : -TRSpacing.of(context).lg,
          );
          finish();
          return KeyEventResult.handled;
        },
        child: MouseRegion(
          cursor: cursor,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            key: const ValueKey<String>('tr-split-view-separator'),
            behavior: HitTestBehavior.opaque,
            onTap: _focusNode.requestFocus,
            onHorizontalDragStart: horizontal ? startDrag : null,
            onHorizontalDragCancel: horizontal ? cancelDrag : null,
            onVerticalDragStart: horizontal ? null : startDrag,
            onVerticalDragCancel: horizontal ? null : cancelDrag,
            onHorizontalDragUpdate: horizontal
                ? (details) => adjust(details.delta.dx)
                : null,
            onHorizontalDragEnd: horizontal ? (_) => finish() : null,
            onVerticalDragUpdate: horizontal
                ? null
                : (details) => adjust(details.delta.dy),
            onVerticalDragEnd: horizontal ? null : (_) => finish(),
            child: Stack(
              alignment: Alignment.center,
              children: [
                line,
                SizedBox(
                  width: horizontal ? thickness : length,
                  height: horizontal ? length : thickness,
                  child: DecoratedBox(
                    key: const ValueKey('tr-split-view-grip'),
                    decoration: BoxDecoration(
                      color: gripColor,
                      borderRadius: BorderRadius.circular(
                        TRGeneratedRadii.full,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
