import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../generated/tokens.g.dart';
import '../../types.dart';
import '../dialog/dialog.dart';
import '../menu/menu.dart' show TRAdaptiveActions;
import '../drawer/drawer.dart';
import 'popover.dart';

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
    required this.triggerBuilder,
    required this.contentBuilder,
    this.title,
    this.actionsBuilder,
    this.contentScrolls = false,
    this.controller,
    this.locked = false,
    this.onOpen,
    this.placement = TRLayerPlacement.bottomStart,
    this.useRootOverlay = true,
    this.width = TRPanelWidth.small,
    super.key,
  });

  /// Omit it only when the content starts with its own heading.
  final Widget? title;

  /// The content is a list that owns its viewport. Its gestures never drag the
  /// sheet, and both forms give it a bounded height.
  final bool contentScrolls;

  /// Keeps an open panel in place while an operation inside it must finish.
  /// The owner can still close it through [controller].
  final bool locked;

  /// Whether the wide popover leaves a nested navigator.
  final bool useRootOverlay;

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

  /// Width of the wide popover. A sheet always fills the screen.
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
      context
          .dependOnInheritedWidgetOfExactType<TRAdaptiveActions>()
          ?.useSheet ??
      MediaQuery.sizeOf(context).width <
          TRGeneratedMeasurements.floatingSheetBreakpoint;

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
    // It reopens in the other form with the same content and draft.
    if (_popover && _compact || _sheet && !_compact) {
      _popover = false;
      _removeSheet();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_isOpen) _present();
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
    setState(() => _popover = value);
    widget.controller?._changed();
  }

  /// User gestures respect [TRAdaptivePanel.locked]; the controller does not.
  void _request(bool open) {
    if (open) {
      _open();
    } else if (!widget.locked) {
      _close();
    }
  }

  void _toggle() => _request(!_isOpen);

  void _open() {
    if (_isOpen) return;
    widget.onOpen?.call();
    _present();
  }

  void _present() {
    if (!_compact) return _setPopover(true);
    FocusScope.of(context).unfocus();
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
              : PopScope(
                  canPop: !widget.locked,
                  child: TRDrawer(
                    maxExtent: MediaQuery.viewInsetsOf(context).bottom > 0
                        ? 1
                        : TRGeneratedMeasurements.floatingSheetExtent,
                    dragBehavior: widget.contentScrolls
                        ? TRDrawerDragBehavior.handleOnly
                        : TRDrawerDragBehavior.surface,
                    showDragHandle: !widget.locked,
                    scrollContent: !widget.contentScrolls,
                    title: widget.title,
                    content: Builder(builder: widget.contentBuilder),
                    actions: widget.actionsBuilder?.call(context, _close),
                  ),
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
    if (route.isCurrent && !widget.locked) {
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
      onOpenChange: _request,
      useRootOverlay: widget.useRootOverlay,
      placement: widget.placement,
      width: widget.width,
      title: widget.title,
      trigger: trigger,
      content: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: _contentExtent(context)),
        child: widget.contentScrolls
            ? Builder(builder: widget.contentBuilder)
            : SingleChildScrollView(
                primary: false,
                child: Builder(builder: widget.contentBuilder),
              ),
      ),
      actions: widget.actionsBuilder?.call(context, _close),
    );
  }

  /// Lists stay compact. Settings may use most of the window before scrolling.
  double _contentExtent(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height;
    const small = TRGeneratedMeasurements.measureLg;
    const list = TRGeneratedMeasurements.measureXl;
    if (widget.contentScrolls) return height < list + small ? small : list;
    return math.max(small, height - small);
  }
}

/// Shows details that no trigger anchors, e.g. from a menu or a toolbar: a
/// dialog on wide screens and a bottom sheet on compact ones. An open panel
/// changes form with the window and keeps its route and result.
///
/// Use [TRDialogSize.large] when the content changes while open. The dialog
/// and the sheet then keep one height, so their actions stay put.
Future<T?> showTRPanel<T>({
  required BuildContext context,
  required Widget title,
  required WidgetBuilder contentBuilder,
  WidgetBuilder? actionsBuilder,
  TRDialogSize size = TRDialogSize.standard,
}) {
  bool compact(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<TRAdaptiveActions>()
          ?.useSheet ??
      MediaQuery.sizeOf(context).width <
          TRGeneratedMeasurements.floatingSheetBreakpoint;
  // Keeps scroll offsets and other content state when the form changes.
  final content = GlobalKey();
  Widget surface(BuildContext context) {
    final body = Builder(key: content, builder: contentBuilder);
    final actions = actionsBuilder?.call(context);
    if (!compact(context)) {
      return SafeArea(
        child: TRDialog(
          size: size,
          title: title,
          content: body,
          actions: actions,
        ),
      );
    }
    return Align(
      alignment: Alignment.bottomCenter,
      child: TRDrawer(
        maxExtent: TRGeneratedMeasurements.floatingSheetExtent,
        snapPoints: size == TRDialogSize.standard
            ? null
            : const [TRGeneratedMeasurements.floatingSheetExtent],
        title: title,
        content: body,
        actions: actions,
      ),
    );
  }

  return compact(context)
      ? showTRDrawer<T>(context: context, builder: surface)
      : showTRDialog<T>(context: context, useSafeArea: false, builder: surface);
}
