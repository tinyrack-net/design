import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// The page transition every Tinyrack surface uses.
///
/// Tinyrack installs one public builder for every [TargetPlatform], then uses
/// the platform capability that matters for navigation: Android receives its
/// predictive Back transition and other platforms receive Material forward
/// fade motion.
///
/// Android delegates to Flutter's predictive Back transition so the routed
/// page follows the system gesture. Other platforms use the Material forward
/// fade. Overlay scale motion remains owned by dialogs and drawers.
class TRPageTransitionsBuilder extends PageTransitionsBuilder {
  /// Creates the shared Tinyrack page transition.
  const TRPageTransitionsBuilder() : _enabled = true;

  /// Creates a builder that preserves the Page route without visual motion.
  const TRPageTransitionsBuilder.none() : _enabled = false;

  final bool _enabled;

  @override
  Duration get transitionDuration => _enabled ? TRMotion.slow : Duration.zero;

  @override
  Widget buildTransitions<T>(
    PageRoute<T>? route,
    BuildContext? context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (!_enabled ||
        (context != null && MediaQuery.disableAnimationsOf(context))) {
      return child;
    }
    if (context == null || route == null) return child;
    final builder = Theme.of(context).platform == TargetPlatform.android
        ? const PredictiveBackPageTransitionsBuilder()
        : const FadeForwardsPageTransitionsBuilder();
    final transition = builder.buildTransitions<T>(
      route,
      context,
      animation,
      secondaryAnimation,
      child,
    );
    return _CoveredBackGuard(route: route, child: transition);
  }
}

/// Whether [route] is the current route of its navigator and of every
/// navigator that encloses it.
///
/// A page in a nested navigator stays its navigator's current route while a
/// sheet or dialog sits above that navigator in an enclosing one. Only a
/// route that is topmost everywhere may take the system back gesture; any
/// other must leave it to the overlay above, which Back then closes.
///
/// Call it from an active element (a build or an event), not from dispose.
bool trRouteIsTopmost(Route<dynamic> route) =>
    route.isCurrent && _enclosingRoutes(route).every((r) => r.isCurrent);

List<ModalRoute<dynamic>> _enclosingRoutes(Route<dynamic> route) {
  final result = <ModalRoute<dynamic>>[];
  var navigator = route.navigator;
  while (navigator != null && navigator.mounted) {
    final outer = ModalRoute.of(navigator.context);
    if (outer == null) break;
    result.add(outer);
    navigator = outer.navigator;
  }
  return result;
}

/// Keeps a page that is covered from an enclosing navigator from taking the
/// system back gesture.
///
/// Flutter lets a page take a back gesture when it is the current route of
/// its own navigator. A page in a nested navigator stays current while a
/// sheet or dialog sits above that navigator, so the gesture closed the page
/// under the sheet. The guard registers a [PopEntry] whose answer is computed
/// when asked: while an enclosing route is covered it vetoes popping, which
/// turns [ModalRoute.popGestureEnabled] off, and the gesture falls through to
/// the overlay above. The page's widget tree never changes, so covering it
/// keeps its state.
class _CoveredBackGuard extends StatefulWidget {
  const _CoveredBackGuard({required this.route, required this.child});

  final PageRoute<dynamic> route;
  final Widget child;

  @override
  State<_CoveredBackGuard> createState() => _CoveredBackGuardState();
}

class _CoveredBackGuardState extends State<_CoveredBackGuard>
    implements PopEntry<Object?> {
  final _canPop = _UncoveredNotifier();
  ModalRoute<dynamic>? _registered;

  @override
  ValueListenable<bool> get canPopNotifier => _canPop;

  @override
  void onPopInvokedWithResult(bool didPop, Object? result) {}

  @override
  // ignore: deprecated_member_use
  void onPopInvoked(bool didPop) {}

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _attach();
  }

  @override
  void didUpdateWidget(_CoveredBackGuard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _attach();
  }

  void _attach() {
    // Enclosing routes are looked up while this element is active; reading
    // `isCurrent` on them later needs no lookup.
    _canPop.enclosing = _enclosingRoutes(widget.route);
    if (identical(_registered, widget.route)) return;
    _registered?.unregisterPopEntry(this);
    _registered = widget.route..registerPopEntry(this);
  }

  @override
  void dispose() {
    _canPop.enclosing = const [];
    _registered?.unregisterPopEntry(this);
    _canPop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Rebuilt when an enclosing route changes (ModalRoute.of dependency).
    _canPop.enclosing = _enclosingRoutes(widget.route);
    return widget.child;
  }
}

/// `true` unless an enclosing route is covered, read at the moment the
/// navigator asks (a gesture start or a pop).
class _UncoveredNotifier extends ChangeNotifier
    implements ValueListenable<bool> {
  List<ModalRoute<dynamic>> enclosing = const [];

  @override
  bool get value => enclosing.every((r) => !r.isActive || r.isCurrent);
}
