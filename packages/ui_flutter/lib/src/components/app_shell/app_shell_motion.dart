part of 'app_shell_widget.dart';

// Pushing a route cancels all active pointers. Preview inside the shell until
// the finger and spring finish, then hand off to the ordinary modal route.
class _SwipeDrawerRoute extends RawDialogRoute<void> {
  _SwipeDrawerRoute({
    required this.settled,
    required super.pageBuilder,
    required super.barrierColor,
    required super.barrierDismissible,
    required super.barrierLabel,
    required super.transitionBuilder,
    required super.transitionDuration,
    required super.traversalEdgeBehavior,
  });

  final bool settled;
  AnimationController get progress => controller!;

  @override
  AnimationController createAnimationController() {
    final animation = super.createAnimationController();
    if (settled) animation.value = 1;
    return animation;
  }
}

extension _MobileDrag on _TRAppShellState {
  Widget _gesture({required Widget child, _SwipeDrawerRoute? route}) =>
      GestureDetector(
        behavior: HitTestBehavior.translucent,
        supportedDevices: const {PointerDeviceKind.touch},
        excludeFromSemantics: true,
        dragStartBehavior: DragStartBehavior.down,
        onHorizontalDragStart: (_) {
          if (!mounted ||
              _drawerRoute != route ||
              (route != null && !route.isCurrent)) {
            return;
          }
          _sign = _fromLeft(Directionality.of(context)) ? 1 : -1;
          _extent = math.min(
            widget.sidebarWidth,
            MediaQuery.sizeOf(context).width,
          );
          _dragRoute = route;
          _tracking = true;
          _progress.stop();
        },
        onHorizontalDragUpdate: (details) {
          if (!_tracking || !mounted || _dragRoute != route) return;
          _progress.value += details.delta.dx * _sign / _extent;
        },
        onHorizontalDragCancel: () => _settle(route, 0, cancel: true),
        onHorizontalDragEnd: (details) =>
            _settle(route, (details.primaryVelocity ?? 0) * _sign),
        child: child,
      );

  void _settle(_SwipeDrawerRoute? route, double speed, {bool cancel = false}) {
    if (!_tracking || !mounted || _dragRoute != route) return;
    _tracking = false;
    final progress = _progress;
    final open = cancel
        ? route != null
        : speed.abs() >= 500
        ? speed > 0
        : progress.value >= .5;
    final target = open ? 1.0 : 0.0;
    void commit() {
      if (!mounted || _drawerRoute != route || _tracking) return;
      if (route == null && open) {
        _preview.reset();
        _controller.openMobileNavigation();
        _openDrawerRoute(settled: true);
      } else if (route != null && !open && route.isCurrent) {
        route.navigator!.pop();
      }
    }

    if (MediaQuery.disableAnimationsOf(context) || progress.value == target) {
      progress.value = target;
      commit();
      return;
    }
    final simulation = SpringSimulation(
      SpringDescription.withDampingRatio(mass: 1, stiffness: 850, ratio: 1),
      progress.value,
      target,
      (speed / _extent).clamp(-8, 8),
      snapToEnd: true,
    );
    progress.animateWith(simulation).then((_) => commit());
  }
}
