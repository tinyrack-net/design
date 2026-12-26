import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../generated/tokens.g.dart';
import '../../layer_size.dart';
import '../../types.dart';
import '../drawer/drawer.dart';
import 'popover.dart';

/// Named widths of a wide [TRAdaptivePanel]. A sheet always fills the screen.
enum TRPanelWidth {
  small(TRGeneratedMeasurements.overlayWidthSm),
  medium(TRGeneratedMeasurements.measureXl),
  large(TRGeneratedMeasurements.overlayWidthMd);

  const TRPanelWidth(this._extent);
  final double _extent;
}

/// Opens and closes the [TRAdaptivePanel] it is attached to.
class TRPanelController extends ChangeNotifier {
  _TRAdaptivePanelState? _panel;

  bool get isOpen => _panel?._isOpen ?? false;
  void open() => _panel?._open();
  void close() => _panel?._close();
  void toggle() => isOpen ? close() : open();

  void _changed() => notifyListeners();
}

/// Secondary settings or details of the current page: a popover beside its
/// trigger on wide screens and a bottom sheet on compact ones.
///
/// The panel owns the presentation, its route and its lifetime, so both forms
/// share one title, body and footer. Builders run inside the open surface and
/// again whenever the panel rebuilds.
class TRAdaptivePanel extends StatefulWidget {
  const TRAdaptivePanel({
    required this.title,
    required this.triggerBuilder,
    required this.contentBuilder,
    this.actionsBuilder,
    this.controller,
    this.onOpen,
    this.placement = TRLayerPlacement.bottomStart,
    this.width = TRPanelWidth.small,
    super.key,
  });

  final Widget title;

  /// Builds the labelled control. Call `toggle` from its press handler.
  final Widget Function(BuildContext context, VoidCallback toggle)
  triggerBuilder;
  final WidgetBuilder contentBuilder;

  /// Builds footer commands. Call `close` once a command completes the panel.
  final Widget Function(BuildContext context, VoidCallback close)?
  actionsBuilder;
  final TRPanelController? controller;

  /// Runs before the content is built for a new opening, e.g. to reset a draft.
  final VoidCallback? onOpen;

  /// Position of the wide popover.
  final TRLayerPlacement placement;
  final TRPanelWidth width;

  @override
  State<TRAdaptivePanel> createState() => _TRAdaptivePanelState();
}

class _TRAdaptivePanelState extends State<TRAdaptivePanel> {
  // The sheet is a route outside this subtree and follows it explicitly.
  final _revision = ValueNotifier(0);
  bool _popover = false;
  bool _sheet = false;
  ModalRoute<void>? _route;

  bool get _isOpen => _popover || _sheet;
  bool get _compact =>
      MediaQuery.sizeOf(context).width < TRGeneratedBreakpoints.adaptiveCompact;

  @override
  void initState() {
    super.initState();
    widget.controller?._panel = this;
  }

  @override
  void didUpdateWidget(TRAdaptivePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _detach(oldWidget.controller);
      widget.controller?._panel = this;
    }
    if (!_sheet) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _revision.value++;
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A surface never outlives the size it was chosen for.
    if (_popover && _compact || _sheet && !_compact) {
      _popover = false;
      _removeSheet();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.controller?._changed();
      });
    }
  }

  @override
  void dispose() {
    _detach(widget.controller);
    _removeSheet();
    _revision.dispose();
    super.dispose();
  }

  // A replacement may already have attached itself.
  void _detach(TRPanelController? controller) {
    if (controller?._panel == this) controller!._panel = null;
  }

  void _removeSheet() {
    final route = _route;
    _route = null;
    _sheet = false;
    if (route == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (route.isActive) route.navigator?.removeRoute(route);
    });
  }

  void _setPopover(bool value) {
    if (_popover == value) return;
    if (value) widget.onOpen?.call();
    setState(() => _popover = value);
    widget.controller?._changed();
  }

  void _toggle() => _isOpen ? _close() : _open();

  void _open() {
    if (_isOpen) return;
    if (!_compact) return _setPopover(true);
    FocusScope.of(context).unfocus();
    widget.onOpen?.call();
    _sheet = true;
    widget.controller?._changed();
    unawaited(_showSheet());
  }

  Future<void> _showSheet() async {
    ModalRoute<void>? opened;
    await showTRDrawer<void>(
      context: context,
      builder: (context) {
        opened = ModalRoute.of<void>(context);
        if (_sheet && mounted) _route = opened;
        return ValueListenableBuilder(
          valueListenable: _revision,
          builder: (context, _, _) => !mounted
              ? const SizedBox.shrink()
              : TRDrawer(
                  title: widget.title,
                  content: Builder(builder: widget.contentBuilder),
                  actions: widget.actionsBuilder?.call(context, _close),
                ),
        );
      },
    );
    if (!mounted || opened != _route) return;
    _route = null;
    _sheet = false;
    widget.controller?._changed();
  }

  void _close() {
    if (_popover) return _setPopover(false);
    final route = _route;
    if (route == null || !route.isActive) return;
    // Another route, such as a picker, may sit above the sheet.
    if (route.isCurrent) {
      route.navigator?.pop();
    } else {
      route.navigator?.removeRoute(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    final trigger = widget.triggerBuilder(context, _toggle);
    if (_compact) return trigger;
    return TRPopover.controlled(
      open: _popover,
      onOpenChange: _setPopover,
      placement: widget.placement,
      layerSize: TRLayerSize(width: TRLayerWidth.fixed(widget.width._extent)),
      title: widget.title,
      trigger: trigger,
      content: Builder(builder: widget.contentBuilder),
      actions: widget.actionsBuilder?.call(context, _close),
    );
  }
}
