import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../generated/tokens.g.dart';

/// Only repeating decorations share this cadence. Interactive transitions keep
/// using vsync. Muted subtrees must unsubscribe, not just ignore notifications.
ValueListenable<double> loadingMotion(
  BuildContext context, {
  bool enabled = true,
}) {
  if (!enabled ||
      MediaQuery.disableAnimationsOf(context) ||
      !TickerMode.valuesOf(context).enabled) {
    return const AlwaysStoppedAnimation<double>(0);
  }
  return _LoadingClock.instance;
}

class _LoadingClock extends ChangeNotifier
    with WidgetsBindingObserver
    implements ValueListenable<double> {
  static final instance = _LoadingClock();
  Timer? _timer;
  int _elapsed = 0;

  @override
  double get value => _elapsed / TRGeneratedMotion.loading.inMicroseconds;

  @override
  void addListener(VoidCallback listener) {
    final first = !hasListeners;
    super.addListener(listener);
    if (first) {
      WidgetsBinding.instance.addObserver(this);
      _schedule(WidgetsBinding.instance.lifecycleState);
    }
  }

  @override
  void removeListener(VoidCallback listener) {
    super.removeListener(listener);
    if (!hasListeners) {
      WidgetsBinding.instance.removeObserver(this);
      _timer?.cancel();
      _timer = null;
      _elapsed = 0;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _schedule(state);

  void _schedule(AppLifecycleState? state) {
    _timer?.cancel();
    _timer = null;
    final fps = switch (state) {
      AppLifecycleState.hidden ||
      AppLifecycleState.paused ||
      AppLifecycleState.detached => 0,
      AppLifecycleState.inactive => 10,
      AppLifecycleState.resumed || null => 30,
    };
    if (fps == 0 || !hasListeners) return;
    final interval = Duration(
      microseconds: Duration.microsecondsPerSecond ~/ fps,
    );
    var previous = 0;
    // Timer.tick accounts for missed periods without replaying missed frames.
    _timer = Timer.periodic(interval, (timer) {
      _elapsed =
          (_elapsed + (timer.tick - previous) * interval.inMicroseconds) %
          TRGeneratedMotion.loading.inMicroseconds;
      previous = timer.tick;
      notifyListeners();
    });
  }
}
