part of 'app_shell_widget.dart';

// @tinyrack-preview app-shell
/// Responsive application chrome composed from typed Tinyrack shell parts.
class TRAppShell extends StatefulWidget {
  const TRAppShell({
    required this.main,
    this.anchorTargets = const {},
    this.breakpoint = TRAppShellBreakpoint.lg,
    this.chrome = TRAppShellChrome.app,
    this.controller,
    this.currentPath,
    this.defaultMobileOpen = false,
    this.defaultSidebarMode = TRAppShellSidebarMode.expanded,
    this.hash = '',
    this.header,
    this.layout = TRAppShellLayout.headerFirst,
    this.loadingLabel = 'Loading page',
    this.locationKey,
    this.mobileDrawerSide = TRAppShellMobileDrawerSide.start,
    this.mobileSidebar = TRAppShellMobileSidebar.drawer,
    this.navigationKind = TRAppShellNavigationKind.push,
    this.onMobileOpenChanged,
    this.onSidebarModeChanged,
    this.outline,
    this.pageScroll = TRAppShellPageScroll.container,
    this.pendingPath,
    this.railWidth = TRGeneratedLayerMetrics.appShellRailWidth,
    this.resizeToAvoidBottomInset = true,
    this.sidebar,
    this.swipeMobileDrawer = false,
    this.sidebarWidth = TRGeneratedLayerMetrics.appShellSidebarWidth,
    this.useRootNavigator = true,
    super.key,
  });

  final Map<String, GlobalKey> anchorTargets;
  final TRAppShellBreakpoint breakpoint;
  final TRAppShellChrome chrome;
  final TRAppShellController? controller;
  final String? currentPath;
  final bool defaultMobileOpen;
  final TRAppShellSidebarMode defaultSidebarMode;
  final String hash;
  final TRAppShellHeader? header;
  final TRAppShellLayout layout;
  final String loadingLabel;
  final String? locationKey;
  final TRAppShellMain main;
  final TRAppShellMobileDrawerSide mobileDrawerSide;
  final TRAppShellMobileSidebar mobileSidebar;
  final TRAppShellNavigationKind navigationKind;
  final ValueChanged<bool>? onMobileOpenChanged;
  final ValueChanged<TRAppShellSidebarMode>? onSidebarModeChanged;
  final TRAppShellOutline? outline;
  final TRAppShellPageScroll pageScroll;
  final String? pendingPath;
  final double railWidth;

  /// Whether the shell keeps its layout above the software keyboard.
  ///
  /// The surface itself remains viewport-sized so its background still paints
  /// edge to edge. Only the composed header, sidebar, and main layout are
  /// constrained above [MediaQueryData.viewInsets].
  final bool resizeToAvoidBottomInset;

  final TRAppShellSidebar? sidebar;

  /// Allow touch drags across the mobile surface. Horizontal descendants get
  /// first refusal. Only a committed opening creates a modal history entry.
  final bool swipeMobileDrawer;
  final double sidebarWidth;
  final bool useRootNavigator;

  @override
  State<TRAppShell> createState() => _TRAppShellState();
}

class _TRAppShellState extends State<TRAppShell>
    with SingleTickerProviderStateMixin {
  late final _preview = AnimationController(vsync: this);
  bool _tracking = false;
  double _sign = 1;
  double _extent = 1;
  _SwipeDrawerRoute? _dragRoute;
  AnimationController get _progress => _dragRoute?.progress ?? _preview;
  TRAppShellController? _internalController;
  final ScrollController _mainScrollController = ScrollController();
  final Map<String, double> _scrollPositions = {};
  _SwipeDrawerRoute? _drawerRoute;
  bool _drawerCloseUpdatesController = true;
  late bool _lastMobileOpen;
  late TRAppShellSidebarMode _lastSidebarMode;

  TRAppShellController get _controller =>
      widget.controller ??
      (_internalController ??= TRAppShellController(
        mobileOpen: widget.defaultMobileOpen,
        sidebarMode: widget.defaultSidebarMode,
      ));

  String get _scrollKey => widget.locationKey ?? widget.currentPath ?? '';

  bool get _isPending =>
      widget.pendingPath != null &&
      widget.currentPath != null &&
      widget.pendingPath != widget.currentPath;

  @override
  void initState() {
    super.initState();
    _lastMobileOpen = _controller.mobileOpen;
    _lastSidebarMode = _controller.sidebarMode;
    _controller.addListener(_handleControllerChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _restoreScroll());
  }

  @override
  void didUpdateWidget(TRAppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The Navigator caches a modal page independently of the shell. On
    // rotation it can rebuild before the host supplies the new drawer width.
    final drawer = _drawerRoute;
    if (drawer != null && oldWidget.sidebarWidth != widget.sidebarWidth) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && identical(drawer, _drawerRoute) && drawer.isActive) {
          drawer.changedExternalState();
        }
      });
    }
    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _internalController)?.removeListener(
        _handleControllerChanged,
      );
      if (widget.controller != null) {
        _internalController?.dispose();
        _internalController = null;
      }
      _lastMobileOpen = _controller.mobileOpen;
      _lastSidebarMode = _controller.sidebarMode;
      _controller.addListener(_handleControllerChanged);
    }
    final oldScrollKey = oldWidget.locationKey ?? oldWidget.currentPath ?? '';
    if (oldScrollKey != _scrollKey ||
        oldWidget.hash != widget.hash ||
        oldWidget.navigationKind != widget.navigationKind) {
      final controller = _activeScrollController;
      if (controller?.hasClients ?? false) {
        _scrollPositions[oldScrollKey] = controller!.offset;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) => _restoreScroll());
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_handleControllerChanged);
    _internalController?.dispose();
    _mainScrollController.dispose();
    _preview.dispose();
    final route = _drawerRoute;
    if (route != null && route.isActive) route.navigator?.removeRoute(route);
    super.dispose();
  }

  ScrollController? get _activeScrollController {
    if (widget.pageScroll == TRAppShellPageScroll.primary) {
      return PrimaryScrollController.maybeOf(context);
    }
    return widget.main.scrollController ?? _mainScrollController;
  }

  void _handleControllerChanged() {
    final mobileOpen = _controller.mobileOpen;
    final sidebarMode = _controller.sidebarMode;
    if (mobileOpen != _lastMobileOpen) {
      _lastMobileOpen = mobileOpen;
      widget.onMobileOpenChanged?.call(mobileOpen);
    }
    if (sidebarMode != _lastSidebarMode) {
      _lastSidebarMode = sidebarMode;
      widget.onSidebarModeChanged?.call(sidebarMode);
    }
    if (mounted) setState(() {});
  }

  void _recordScroll(double offset) {
    _scrollPositions[_scrollKey] = offset;
  }

  void _restoreScroll() {
    if (!mounted) return;
    final hash = widget.hash.replaceFirst(RegExp(r'^#'), '');
    if (hash.isNotEmpty) {
      String decoded;
      try {
        decoded = Uri.decodeComponent(hash);
      } on FormatException {
        decoded = hash;
      }
      final target = widget.anchorTargets[decoded]?.currentContext;
      if (target != null) {
        Scrollable.ensureVisible(target, alignment: 0);
        return;
      }
    }
    final controller = _activeScrollController;
    if (controller == null || !controller.hasClients) return;
    final target = widget.navigationKind == TRAppShellNavigationKind.pop
        ? (_scrollPositions[_scrollKey] ?? 0)
        : 0.0;
    controller.jumpTo(target.clamp(0, controller.position.maxScrollExtent));
  }

  @override
  Widget build(BuildContext context) {
    final viewportWidth = MediaQuery.sizeOf(context).width;
    var bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    if (!widget.resizeToAvoidBottomInset) bottomInset = 0;
    final mobile = widget.breakpoint.isMobile(viewportWidth);
    final drawerActive =
        mobile &&
        widget.mobileSidebar == TRAppShellMobileSidebar.drawer &&
        widget.sidebar != null &&
        widget.chrome != TRAppShellChrome.splash &&
        widget.chrome != TRAppShellChrome.standalone;
    _scheduleDrawerSync(drawerActive);

    final effectiveSidebarMode =
        mobile && widget.mobileSidebar == TRAppShellMobileSidebar.rail
        ? TRAppShellSidebarMode.rail
        : _controller.sidebarMode;
    final scope = _TRAppShellScope(
      controller: _controller,
      drawerActive: drawerActive,
      isDrawerSurface: false,
      isPending: _isPending,
      mainScrollController: widget.pageScroll == TRAppShellPageScroll.container
          ? (widget.main.scrollController ?? _mainScrollController)
          : null,
      mobile: mobile,
      mobileDrawerSide: widget.mobileDrawerSide,
      onMainScroll: _recordScroll,
      pageScroll: widget.pageScroll,
      railWidth: widget.railWidth,
      sidebarMode: effectiveSidebarMode,
      sidebarWidth: widget.sidebarWidth,
      shellChrome: widget.chrome,
      child: Material(
        type: MaterialType.canvas,
        color: context.tinyrackTheme.surface,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Padding(
              padding: EdgeInsets.only(bottom: bottomInset),
              child: _buildLayout(mobile: mobile),
            ),
            if (_isPending)
              PositionedDirectional(
                start: 0,
                end: 0,
                top: MediaQuery.paddingOf(context).top,
                child: Semantics(
                  label: widget.loadingLabel,
                  liveRegion: true,
                  child: SizedBox(
                    height: TRGeneratedSpacing.xs,
                    child: LinearProgressIndicator(
                      backgroundColor: Colors.transparent,
                      color: context.tinyrackTheme.primaryForeground,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    if (!widget.swipeMobileDrawer || !drawerActive) return scope;
    final left = _fromLeft(Directionality.of(context));
    return _gesture(
      child: Stack(
        fit: StackFit.expand,
        children: [
          scope,
          AnimatedBuilder(
            animation: _preview,
            child: Builder(
              builder: (context) => _drawerPage(context, widget.sidebar!),
            ),
            builder: (context, drawer) {
              if (_preview.value == 0) return const SizedBox.shrink();
              return IgnorePointer(
                child: ExcludeSemantics(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(
                        color: context.tinyrackTheme.scrim.withValues(
                          alpha: context.tinyrackTheme.scrim.a * _preview.value,
                        ),
                      ),
                      Transform.translate(
                        offset: Offset(
                          (left ? -1 : 1) * _extent * (1 - _preview.value),
                          0,
                        ),
                        child: drawer,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildLayout({required bool mobile}) {
    if (widget.chrome == TRAppShellChrome.standalone) {
      return SafeArea(child: widget.main);
    }

    // Inset each column inside its painted surface, not the entire shell.
    final sidebar = widget.sidebar;
    final showSidebar =
        sidebar != null &&
        widget.chrome != TRAppShellChrome.splash &&
        (!mobile || widget.mobileSidebar == TRAppShellMobileSidebar.rail);
    final header = widget.header;
    final sharedHeader =
        showSidebar &&
        widget.layout == TRAppShellLayout.headerFirst &&
        header != null;
    final insetStart = !showSidebar || sidebar.collapsed;
    final ltr = Directionality.of(context) == TextDirection.ltr;
    final content = SafeArea(
      left: !ltr || insetStart,
      right: ltr || insetStart,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!sharedHeader) ?header,
          Expanded(child: _mainWithOutline()),
        ],
      ),
    );
    if (!showSidebar) return content;
    final columns = Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        sidebar,
        Expanded(child: content),
      ],
    );
    if (!sharedHeader) return columns;
    return SafeArea(
      bottom: false,
      left: false,
      right: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SafeArea(bottom: false, child: header),
          Expanded(child: columns),
        ],
      ),
    );
  }

  Widget _mainWithOutline() {
    final outline = widget.outline;
    if (outline == null || widget.chrome != TRAppShellChrome.docs) {
      return widget.main;
    }
    if (MediaQuery.sizeOf(context).width >= TRGeneratedBreakpoints.xl) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: widget.main),
          outline,
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(alignment: Alignment.topLeft, child: outline),
        Expanded(child: widget.main),
      ],
    );
  }

  void _scheduleDrawerSync(bool drawerActive) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncDrawer(drawerActive);
    });
  }

  void _syncDrawer(bool drawerActive) {
    if (!drawerActive || !widget.swipeMobileDrawer || _controller.mobileOpen) {
      if (_preview.isAnimating || _preview.value != 0) _preview.reset();
      if (!drawerActive) {
        _tracking = false;
        _dragRoute = null;
      }
    }
    final shouldOpen = drawerActive && _controller.mobileOpen;
    if (shouldOpen && _drawerRoute == null) {
      _openDrawerRoute();
      return;
    }
    if (!shouldOpen && _drawerRoute != null) {
      _closeDrawerRoute(updateController: drawerActive);
    }
  }

  bool _fromLeft(TextDirection direction) =>
      (direction == TextDirection.ltr) ==
      (widget.mobileDrawerSide == TRAppShellMobileDrawerSide.start);

  Widget _drawerPage(BuildContext routeContext, Widget sidebar) {
    final direction = Directionality.of(context);
    final colors = context.tinyrackTheme;
    final page = Directionality(
      textDirection: direction,
      child: _TRAppShellScope(
        controller: _controller,
        drawerActive: true,
        isDrawerSurface: true,
        isPending: _isPending,
        mainScrollController: null,
        mobile: true,
        mobileDrawerSide: widget.mobileDrawerSide,
        onMainScroll: _recordScroll,
        pageScroll: widget.pageScroll,
        railWidth: widget.railWidth,
        sidebarMode: TRAppShellSidebarMode.expanded,
        sidebarWidth: widget.sidebarWidth,
        shellChrome: widget.chrome,
        child: Align(
          alignment: widget.mobileDrawerSide == TRAppShellMobileDrawerSide.start
              ? AlignmentDirectional.centerStart
              : AlignmentDirectional.centerEnd,
          child: Material(
            color: colors.surface,
            elevation: 0,
            child: TRLayerPartBoundary(
              name: 'drawerSurface',
              child: SizedBox(
                width: math.min(
                  widget.sidebarWidth,
                  MediaQuery.sizeOf(routeContext).width,
                ),
                height: MediaQuery.sizeOf(routeContext).height,
                child: sidebar,
              ),
            ),
          ),
        ),
      ),
    );
    return page;
  }

  void _openDrawerRoute({bool settled = false}) {
    final sidebar = widget.sidebar;
    if (sidebar == null || _drawerRoute != null) return;
    final navigator = Navigator.of(
      context,
      rootNavigator: widget.useRootNavigator,
    );
    final themes = InheritedTheme.capture(from: context, to: navigator.context);
    final direction = Directionality.of(context);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final colors = context.tinyrackTheme;
    late final _SwipeDrawerRoute route;
    route = _SwipeDrawerRoute(
      settled: settled,
      barrierColor: colors.scrim,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      pageBuilder: (routeContext, animation, secondaryAnimation) {
        return themes.wrap(
          _drawerPage(
            routeContext,
            widget.swipeMobileDrawer
                ? _gesture(route: route, child: sidebar)
                : sidebar,
          ),
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        if (disableAnimations && !widget.swipeMobileDrawer) return child;
        final logicalStart =
            widget.mobileDrawerSide == TRAppShellMobileDrawerSide.start;
        final fromLeft = direction == TextDirection.ltr
            ? logicalStart
            : !logicalStart;
        final curved = widget.swipeMobileDrawer
            ? animation
            : CurvedAnimation(
                parent: animation,
                curve: TRMotion.easeOut,
                reverseCurve: TRMotion.standard,
              );
        return SlideTransition(
          position: Tween<Offset>(
            begin: Offset(
              (fromLeft ? -1 : 1) *
                  math.min(
                    1.0,
                    widget.sidebarWidth / MediaQuery.sizeOf(context).width,
                  ),
              0,
            ),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        );
      },
      transitionDuration: disableAnimations ? Duration.zero : TRMotion.slow,
      traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop,
    );
    _drawerRoute = route;
    _drawerCloseUpdatesController = true;
    navigator.push<void>(route).whenComplete(() {
      if (!mounted || !identical(_drawerRoute, route)) return;
      _tracking = false;
      _dragRoute = null;
      _drawerRoute = null;
      if (_drawerCloseUpdatesController && _controller.mobileOpen) {
        _controller.closeMobileNavigation();
      }
      _drawerCloseUpdatesController = true;
    });
  }

  void _closeDrawerRoute({required bool updateController}) {
    final route = _drawerRoute;
    if (route == null) return;
    _drawerCloseUpdatesController = updateController;
    if (route.isCurrent) {
      route.navigator?.pop();
    } else if (route.isActive) {
      route.navigator?.removeRoute(route);
    }
  }
}
