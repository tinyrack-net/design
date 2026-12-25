part of 'pane_header.dart';

/// A pane with independently floating [TRPaneHeader] controls. The parent
/// supplies safe area insets. Add [topInsetOf] to the primary list's *scrolling*
/// padding, not outside its viewport. Other controls keep their own hit targets.
/// Use [keepTitle] for interactive titles or persistent status indicators.
class TRFloatingPane extends StatefulWidget {
  const TRFloatingPane({
    required this.header,
    required this.body,
    this.scrollController,
    this.keepTitle = false,
    this.titleSurface = true,
    this.alwaysFloating = false,
    super.key,
  });
  final Widget header, body;

  /// The caller-owned controller of the body's single downward list. Supply
  /// it for restored or nonzero offsets so the first paint matches the list.
  /// Subsequent motion is tracked via scroll notifications as usual.
  ///
  /// ```dart
  /// TRFloatingPane(
  ///   header: header,
  ///   scrollController: controller,
  ///   body: ListView(controller: controller, children: rows),
  /// )
  /// ```
  final ScrollController? scrollController;
  final bool keepTitle, alwaysFloating;

  /// Set false with [keepTitle] to fade only the body beneath the
  /// header instead of a separate title surface. The title keeps its resting
  /// spacing and semantics. Leading and trailing controls retain their surfaces.
  final bool titleSurface;

  /// Zero outside a pane. A nested pane owns its own viewport.
  static double topInsetOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_PaneInset>()?.height ?? 0;

  @override
  State<TRFloatingPane> createState() => _TRFloatingPaneState();
}

class _TRFloatingPaneState extends State<TRFloatingPane> {
  final _header = GlobalKey();
  double? _height;
  final _progress = ValueNotifier<double>(0);

  void _measure() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // A cached route can be mounted without ever being laid out.
      final box = _header.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.attached || !box.hasSize) return;
      final height = box.size.height;
      if (height != _height) setState(() => _height = height);
    });
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  double _fraction(ScrollMetrics metrics) =>
      (metrics.extentBefore / TRSpacing.twoExtraLarge).clamp(0.0, 1.0);

  bool _track(ScrollMetrics metrics, int depth) {
    if (depth != 0 || metrics.axisDirection != AxisDirection.down) return false;
    _progress.value = _fraction(metrics);
    return false;
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      NotificationListener<ScrollMetricsNotification>(
        onNotification: (n) => _track(n.metrics, n.depth),
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) => _track(n.metrics, n.depth),
          child: _PaneInset(
            height: _height ?? TRPaneHeader.restingHeightOf(context),
            child: widget.keepTitle && !widget.titleSurface
                ? _HeaderFade(
                    height: _height ?? TRPaneHeader.restingHeightOf(context),
                    child: widget.body,
                  )
                : widget.body,
          ),
        ),
      ),
      Positioned.fill(
        bottom: null,
        child: NotificationListener<SizeChangedLayoutNotification>(
          onNotification: (_) {
            _measure();
            return true;
          },
          child: LayoutBuilder(
            builder: (_, constraints) {
              _measure();
              return SizeChangedLayoutNotifier(
                key: _header,
                child: ValueListenableBuilder<double>(
                  valueListenable: _progress,
                  child: widget.header,
                  builder: (context, value, child) {
                    // Stack lays out the body before this positioned header.
                    // Initial metrics notifications arrive after first paint.
                    final positions = widget.scrollController?.positions;
                    if (positions != null && positions.length == 1) {
                      final position = positions.single;
                      if (position.hasPixels &&
                          position.hasContentDimensions &&
                          position.axisDirection == AxisDirection.down) {
                        value = _fraction(position);
                      }
                    }
                    return _FloatState(
                      progress: widget.alwaysFloating ? 1 : value,
                      keepTitle: widget.keepTitle,
                      titleSurface: widget.titleSurface,
                      child: child!,
                    );
                  },
                ),
              );
            },
          ),
        ),
      ),
    ],
  );
}

class _HeaderFade extends StatelessWidget {
  const _HeaderFade({required this.height, required this.child});
  final double height;
  final Widget child;

  // Only attenuate the underlapping content. The shell, not the header,
  // owns the background (a drawer need not use the page surface).
  @override
  Widget build(BuildContext context) => ShaderMask(
    blendMode: BlendMode.dstIn,
    // Preserve some context behind the title, then restore full contrast
    // inside the header. Do not attenuate the first unobstructed row.
    shaderCallback: (bounds) => LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      stops: const [0, .25, .5, .625, .78, .9, 1],
      colors: [
        Colors.transparent,
        Colors.white.withValues(alpha: .06),
        Colors.white.withValues(alpha: .18),
        Colors.white.withValues(alpha: .36),
        Colors.white.withValues(alpha: .72),
        Colors.white.withValues(alpha: .94),
        Colors.white,
      ],
    ).createShader(Rect.fromLTWH(0, 0, bounds.width, height)),
    child: child,
  );
}

class _PaneInset extends InheritedWidget {
  const _PaneInset({required this.height, required super.child});
  final double height;
  @override
  bool updateShouldNotify(_PaneInset oldWidget) => height != oldWidget.height;
}

class _FloatState extends InheritedWidget {
  const _FloatState({
    required this.progress,
    required this.keepTitle,
    required this.titleSurface,
    required super.child,
  });
  final double progress;
  final bool keepTitle, titleSurface;
  static _FloatState? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_FloatState>();
  @override
  bool updateShouldNotify(_FloatState oldWidget) =>
      progress != oldWidget.progress ||
      keepTitle != oldWidget.keepTitle ||
      titleSurface != oldWidget.titleSurface;
}

class _FloatingTitle extends StatelessWidget {
  const _FloatingTitle({required this.child, required this.endsWithMenu});
  final bool endsWithMenu;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final state = _FloatState.of(context);
    if (state == null) return child;
    if (state.keepTitle) {
      if (!state.titleSurface) return child;
      return _FloatingGroup(
        child: Padding(
          // The square menu already owns the space after its glyph. Match
          // that inset before the label without shrinking the hit target.
          padding: endsWithMenu
              ? EdgeInsetsDirectional.only(
                  start: TRPaneHeader.glyphInsetOf(context),
                )
              : const EdgeInsets.symmetric(horizontal: TRSpacing.medium),
          child: child,
        ),
      );
    }
    final visibility = 1 - state.progress;
    return IgnorePointer(
      child: Opacity(
        opacity: visibility,
        alwaysIncludeSemantics: true,
        child: child,
      ),
    );
  }
}

class _FloatingGroup extends StatelessWidget {
  const _FloatingGroup({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final state = _FloatState.of(context);
    final session = HeaderControls.of(context);
    if (state == null && !session) return child;
    final progress = state?.progress ?? 0;
    final theme = context.tinyrackTheme;
    final color = Color.lerp(
      theme.surface,
      theme.surfaceHover,
      TRGeneratedOpacity.backdrop,
    )!;
    final radius = BorderRadius.circular(TRGeneratedRadii.full);
    return Stack(
      children: [
        if (session)
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.surfaceMuted,
                  borderRadius: radius,
                ),
              ),
            ),
          ),
        if (progress > 0)
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: radius,
                  boxShadow: [TRGeneratedShadows.raised.scale(progress)],
                ),
                child: ClipRRect(
                  borderRadius: radius,
                  child: BackdropFilter(
                    filter: ImageFilter.blur(
                      sigmaX: TRSpacing.medium * progress,
                      sigmaY: TRSpacing.medium * progress,
                    ),
                    child: ColoredBox(
                      color: color.withValues(
                        alpha: progress * TRGeneratedOpacity.hover,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        // Match the back button even for plain text and small accessories.
        // A minimum, not a clip: descriptions and scaled text can grow.
        ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: TRControlMetrics.heightOf(
              TRUiDensityScope.resolveSize(context, null),
            ),
          ),
          child: Center(widthFactor: 1, heightFactor: 1, child: child),
        ),
      ],
    );
  }
}
