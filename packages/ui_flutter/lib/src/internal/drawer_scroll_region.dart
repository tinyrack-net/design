import 'package:flutter/gestures.dart';
import 'package:flutter/foundation.dart' show precisionErrorTolerance;
import 'package:flutter/rendering.dart' show RendererBinding;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:material_ui/material_ui.dart';

/// The drawer side of a [TRInternalDrawerGestureRegion].
abstract interface class TRInternalDrawerDragTarget {
  /// Whether a drag of [primaryDelta] grows the drawer before any content
  /// scrolls (an upward drag on a bottom sheet below its largest snap).
  bool shouldDragBeforeScroll(double primaryDelta);

  /// Applies [primaryDelta] to the drawer and returns the unused delta.
  double dragDrawer(double primaryDelta);

  /// Settles the drawer after a drag: snap, or dismiss on a fling.
  void endDrawerDrag(DragEndDetails details);
}

/// Owns every touch drag on a drawer surface and decides, once per gesture,
/// which surface it moves: a scroll view inside the drawer or the drawer
/// itself.
///
/// The rule is fixed at the start of each gesture, so nested scroll views
/// never fight over one finger:
///
/// * An upward drag first grows a drawer that can still grow, then scrolls.
/// * Otherwise the innermost scroll view under the finger that can move in
///   the drag's direction owns the whole gesture. Reaching its end stops it;
///   it does not hand the rest of the gesture to an outer scroll view or to
///   the drawer. A new gesture that starts at the end moves the next one out.
/// * A gesture that no scroll view can take resizes or dismisses the drawer.
///
/// Scroll views inside the region register themselves through the region's
/// [ScrollBehavior] (every [Scrollable] asks its behavior for physics), so
/// product content needs no wiring. Their own touch drags are turned off and
/// the region drives them through [ScrollPosition.drag], which keeps their
/// physics, overscroll and fling. Mouse wheels and trackpads keep their
/// native handling.
class TRInternalDrawerGestureRegion extends StatefulWidget {
  const TRInternalDrawerGestureRegion({
    required this.drawer,
    required this.child,
    super.key,
  });

  /// Null when the drawer itself cannot be dragged; nested scroll views are
  /// still arbitrated.
  final TRInternalDrawerDragTarget? drawer;
  final Widget child;

  @override
  State<TRInternalDrawerGestureRegion> createState() =>
      _TRInternalDrawerGestureRegionState();
}

enum _Owner { none, drawer, drawerThenScroll, scroll }

class _TRInternalDrawerGestureRegionState
    extends State<TRInternalDrawerGestureRegion> {
  final _scrollables = <ScrollableState>{};
  late _RegionScrollBehavior _behavior;

  // One gesture at a time.
  List<ScrollableState> _candidates = const [];
  final _holds = <ScrollHoldController>[];
  _Owner _owner = _Owner.none;
  Drag? _drag;
  bool _drawerMoved = false;
  Axis _axis = Axis.vertical;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _behavior = _RegionScrollBehavior(ScrollConfiguration.of(context), this);
  }

  void _register(BuildContext scrollableContext) {
    if (scrollableContext case StatefulElement(
      state: final ScrollableState state,
    )) {
      _scrollables.add(state);
    }
  }

  /// Scrollables of [axis] under [global], innermost first.
  List<ScrollableState> _hit(Offset global, Axis? axis) {
    _scrollables.removeWhere((s) => !s.mounted);
    final result = HitTestResult();
    RendererBinding.instance.hitTestInView(
      result,
      global,
      View.of(context).viewId,
    );
    final path = <RenderObject, int>{};
    var index = 0;
    for (final entry in result.path) {
      if (entry.target case final RenderObject target) {
        path.putIfAbsent(target, () => index++);
      }
    }
    final hits = <(int, ScrollableState)>[];
    for (final state in _scrollables) {
      if (axis != null && state.widget.axis != axis) continue;
      // The first render object a Scrollable builds is the top of its own
      // subtree; it is on the path exactly when the pointer is over it.
      final render = state.context.findRenderObject();
      final at = render == null ? null : path[render];
      if (at != null) hits.add((at, state));
    }
    hits.sort((a, b) => a.$1.compareTo(b.$1));
    return [for (final (_, s) in hits) s];
  }

  static bool _canMove(ScrollableState s, double primaryDelta) {
    final p = s.position;
    if (!p.hasContentDimensions || !p.hasPixels) return false;
    // A finger moving up (negative delta) moves the content forward.
    final forward = primaryDelta < 0;
    final reversed = axisDirectionIsReversed(s.widget.axisDirection);
    return forward != reversed
        ? p.pixels < p.maxScrollExtent
        : p.pixels > p.minScrollExtent;
  }

  // Both axis recognizers see every pointer down; only the one that wins the
  // arena starts. The axis, and with it the candidate scroll views, is fixed
  // at that point.
  void _down(DragDownDetails details, Axis axis) {
    if (axis != Axis.vertical) return;
    _reset();
    // Touching a flinging list stops it, as a native list does.
    for (final s in _hit(details.globalPosition, null)) {
      if (s.position.isScrollingNotifier.value) {
        _holds.add(s.position.hold(() {}));
      }
    }
  }

  // Scroll views only follow the devices their behavior drags with (not a
  // mouse on desktop); the drawer follows every pointer.
  void _start(DragStartDetails details, Axis axis) {
    _axis = axis;
    _owner = _Owner.none;
    final kind = details.kind ?? PointerDeviceKind.touch;
    _candidates = _behavior.delegate.dragDevices.contains(kind)
        ? _hit(details.globalPosition, axis)
        : const [];
  }

  void _startScroll(ScrollableState s, Offset global) {
    for (final hold in _holds) {
      hold.cancel();
    }
    _holds.clear();
    _drag = s.position.drag(
      DragStartDetails(globalPosition: global),
      () => _drag = null,
    );
  }

  DragUpdateDetails _withDelta(DragUpdateDetails d, double delta) =>
      DragUpdateDetails(
        globalPosition: d.globalPosition,
        localPosition: d.localPosition,
        sourceTimeStamp: d.sourceTimeStamp,
        delta: _axis == Axis.vertical ? Offset(0, delta) : Offset(delta, 0),
        primaryDelta: delta,
      );

  void _update(DragUpdateDetails details) {
    final delta = details.primaryDelta ?? 0;
    if (delta == 0) return;
    final drawer = _axis == Axis.vertical ? widget.drawer : null;
    if (_owner == _Owner.none) {
      final scroller = _candidates.where((s) => _canMove(s, delta)).firstOrNull;
      if (drawer != null && drawer.shouldDragBeforeScroll(delta)) {
        _owner = _Owner.drawerThenScroll;
      } else if (scroller != null) {
        _owner = _Owner.scroll;
        _startScroll(scroller, details.globalPosition);
      } else {
        _owner = drawer == null ? _Owner.scroll : _Owner.drawer;
      }
    }
    switch (_owner) {
      case _Owner.drawer:
        _drawerMoved |= drawer!.dragDrawer(delta) != delta;
      case _Owner.drawerThenScroll:
        if (_drag == null) {
          var remaining = drawer!.dragDrawer(delta);
          _drawerMoved |= remaining != delta;
          // The drawer works in fractions of the viewport; ignore the
          // rounding left over from converting back to pixels.
          if (remaining.abs() < precisionErrorTolerance) remaining = 0;
          if (remaining == 0) return;
          final scroller = _candidates
              .where((s) => _canMove(s, remaining))
              .firstOrNull;
          if (scroller == null) return;
          _startScroll(scroller, details.globalPosition);
          _drag?.update(_withDelta(details, remaining));
        } else {
          _drag!.update(details);
        }
      case _Owner.scroll:
        _drag?.update(details);
      case _Owner.none:
        break;
    }
  }

  void _end(DragEndDetails details) {
    final drag = _drag;
    if (drag != null) {
      drag.end(details);
      if (_drawerMoved) {
        widget.drawer?.endDrawerDrag(
          DragEndDetails(velocity: Velocity.zero, primaryVelocity: 0),
        );
      }
    } else if (_drawerMoved || _owner == _Owner.drawer) {
      widget.drawer?.endDrawerDrag(details);
    }
    _reset();
  }

  void _cancel() {
    _drag?.cancel();
    if (_drawerMoved) {
      widget.drawer?.endDrawerDrag(
        DragEndDetails(velocity: Velocity.zero, primaryVelocity: 0),
      );
    }
    _reset();
  }

  void _reset() {
    for (final hold in _holds) {
      hold.cancel();
    }
    _holds.clear();
    _candidates = const [];
    _owner = _Owner.none;
    _drag = null;
    _drawerMoved = false;
  }

  @override
  void dispose() {
    _drag?.cancel();
    _reset();
    super.dispose();
  }

  GestureRecognizerFactory _recognizer<T extends DragGestureRecognizer>(
    T Function() create,
    Axis axis,
  ) => GestureRecognizerFactoryWithHandlers<T>(
    create,
    (r) => r
      ..dragStartBehavior = DragStartBehavior.down
      ..onDown = ((d) => _down(d, axis))
      ..onStart = ((d) => _start(d, axis))
      ..onUpdate = _update
      ..onEnd = _end
      ..onCancel = _cancel,
  );

  @override
  Widget build(BuildContext context) => RawGestureDetector(
    behavior: HitTestBehavior.translucent,
    gestures: {
      VerticalDragGestureRecognizer: _recognizer(
        VerticalDragGestureRecognizer.new,
        Axis.vertical,
      ),
      HorizontalDragGestureRecognizer: _recognizer(
        HorizontalDragGestureRecognizer.new,
        Axis.horizontal,
      ),
    },
    child: ScrollConfiguration(behavior: _behavior, child: widget.child),
  );
}

/// The region's behavior: the enclosing one, except that touch drags belong
/// to the region and every scroll view built with it registers itself.
class _RegionScrollBehavior extends ScrollBehavior {
  const _RegionScrollBehavior(this.delegate, this.region);

  final ScrollBehavior delegate;
  final _TRInternalDrawerGestureRegionState region;

  @override
  Set<PointerDeviceKind> get dragDevices => const <PointerDeviceKind>{};

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    // [Scrollable] asks with its own context whenever its configuration
    // changes, including through `copyWith` wrappers of this behavior.
    region._register(context);
    return delegate.getScrollPhysics(context);
  }

  @override
  TargetPlatform getPlatform(BuildContext context) =>
      delegate.getPlatform(context);

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => delegate.buildScrollbar(context, child, details);

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => delegate.buildOverscrollIndicator(context, child, details);

  @override
  Set<LogicalKeyboardKey> get pointerAxisModifiers =>
      delegate.pointerAxisModifiers;

  @override
  MultitouchDragStrategy getMultitouchDragStrategy(BuildContext context) =>
      delegate.getMultitouchDragStrategy(context);

  @override
  ScrollViewKeyboardDismissBehavior getKeyboardDismissBehavior(
    BuildContext context,
  ) => delegate.getKeyboardDismissBehavior(context);

  @override
  GestureVelocityTrackerBuilder velocityTrackerBuilder(BuildContext context) =>
      delegate.velocityTrackerBuilder(context);

  @override
  bool shouldNotify(_RegionScrollBehavior oldDelegate) =>
      oldDelegate.region != region ||
      delegate.shouldNotify(oldDelegate.delegate);
}
