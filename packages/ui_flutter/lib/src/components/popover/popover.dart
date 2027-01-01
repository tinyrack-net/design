import '../../tokens.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../internal/floating.dart';
import '../../internal/framed_actions.dart';
import '../../generated/tokens.g.dart';
import '../../internal/layer.dart';
import '../../internal/optical.dart';
import '../../internal/press_interaction.dart';
import '../../layer_size.dart';
import '../../types.dart';

export 'adaptive_panel.dart';

/// Named widths shared by popovers and wide adaptive panels.
enum TRPanelWidth {
  small(TRGeneratedMeasurements.floatingPanelWidthSmall),
  medium(TRGeneratedMeasurements.floatingPanelWidthMedium),
  large(TRGeneratedMeasurements.floatingPanelWidthLarge);

  const TRPanelWidth(this._extent);
  final double _extent;
}

/// Controls an uncontrolled [TRPopover].
class TRPopoverController extends ChangeNotifier {
  TRPopoverController({bool open = false})
    : _controller = TRAnchoredLayerController(open: open) {
    _controller.addListener(notifyListeners);
  }

  final TRAnchoredLayerController _controller;

  bool get isOpen => _controller.isOpen;

  void open() => _controller.open();

  void close() => _controller.close();

  void toggle() => _controller.toggle();

  @override
  void dispose() {
    _controller.removeListener(notifyListeners);
    _controller.dispose();
    super.dispose();
  }
}

// @tinyrack-preview popover
/// An interactive, collision-aware surface anchored to a trigger.
class TRPopover extends StatelessWidget {
  const TRPopover({
    required this.trigger,
    required this.content,
    this.actions,
    this.controller,
    this.defaultOpen = false,
    this.description,
    this.onOpenChange,
    this.placement = TRLayerPlacement.bottomStart,
    this.title,
    this.useRootOverlay = true,
    this.width = TRPanelWidth.small,
    super.key,
  }) : open = null;

  const TRPopover.controlled({
    required this.trigger,
    required this.content,
    required this.open,
    this.actions,
    this.controller,
    this.description,
    this.onOpenChange,
    this.placement = TRLayerPlacement.bottomStart,
    this.title,
    this.useRootOverlay = true,
    this.width = TRPanelWidth.small,
    super.key,
  }) : defaultOpen = false;

  final Widget trigger;
  final Widget content;
  final Widget? actions;
  final TRPopoverController? controller;
  final bool defaultOpen;
  final Widget? description;
  final bool? open;
  final ValueChanged<bool>? onOpenChange;
  final TRLayerPlacement placement;
  final Widget? title;
  final bool useRootOverlay;

  /// Named width of the complete surface. Height follows its content.
  final TRPanelWidth width;

  @override
  Widget build(BuildContext context) => TRAnchoredLayer(
    controller: controller?._controller,
    defaultOpen: defaultOpen,
    open: open,
    onOpenChange: onOpenChange,
    placement: placement,
    size: TRLayerSize(width: TRLayerWidth.fixed(width._extent)),
    useRootOverlay: useRootOverlay,
    triggerBuilder: (context, open, openLayer, closeLayer, toggleLayer) =>
        _TRPopoverTrigger(open: open, onActivate: toggleLayer, child: trigger),
    layerBuilder: (context) {
      final rail = ActionRail(context, actions, TRFloatingStyles.anchoredInset);
      return TRLayerSurface(
        kind: TRLayerBoundaryKind.popover,
        minWidth: 0,
        maxWidth: double.infinity,
        padding: rail.outer.copyWith(
          top: TRFloatingStyles.anchoredInset,
          bottom: TRFloatingStyles.anchoredInset,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          spacing: TRSpacing.of(context).sm,
          children: [
            if (title case final title?)
              TRLayerPartBoundary(
                name: 'title',
                child: DefaultTextStyle.merge(
                  style: TRGeneratedTextStyles.headingSm,
                  child: rail.content(title),
                ),
              ),
            if (description case final description?)
              TRLayerPartBoundary(
                name: 'description',
                child: DefaultTextStyle.merge(
                  style: TRGeneratedTextStyles.bodySm,
                  child: rail.content(description),
                ),
              ),
            TRLayerPartBoundary(name: 'content', child: rail.content(content)),
            if (actions case final actions?) ...[
              SizedBox(height: TRSpacing.of(context).xs),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: FramedActions(child: actions),
              ),
            ],
          ],
        ),
      );
    },
  );
}

class _TRPopoverTrigger extends StatelessWidget {
  const _TRPopoverTrigger({
    required this.child,
    required this.onActivate,
    required this.open,
  });

  final Widget child;
  final VoidCallback onActivate;
  final bool open;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    expanded: open,
    child: FocusableActionDetector(
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
      },
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            onActivate();
            return null;
          },
        ),
      },
      child: TRPressTarget(onTap: onActivate, child: child),
    ),
  );
}
