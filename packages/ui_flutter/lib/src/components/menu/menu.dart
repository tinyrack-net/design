import 'package:material_ui/material_ui.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../../ui_density.dart';
import '../../generated/tokens.g.dart';
import '../../internal/layer.dart';
import '../../internal/press_interaction.dart';
import '../../layer_size.dart';
import '../../theme.dart';
import '../../tokens.dart';
import '../../types.dart';
import '../../internal/menu_escape.dart';
import '../focus_ring/focus_ring.dart';
import '../adaptive_pane/adaptive_pane.dart';
import '../drawer/drawer.dart';
import '../button/button_widget.dart' show menuSegment;
import '../../internal/field_layout.dart' show singleLineHeight;

const _defaultMenuLayerSize = TRLayerSize(
  width: TRLayerWidth.content(
    min: TRGeneratedMeasurements.measureSm,
    max: TRGeneratedMeasurements.overlayWidthSm + TRGeneratedSpacing.size2xl,
  ),
  height: TRLayerHeight.content(max: TRGeneratedMeasurements.measureXl),
);

/// Opt in to bottom sheets for flat action menus on compact viewports.
/// Controlled menus, cascading menus and persistent choices stay anchored.
class TRAdaptiveActions extends InheritedWidget {
  const TRAdaptiveActions({this.useSheet, required super.child, super.key});

  /// Whether eligible actions open a sheet. By default only compact viewports
  /// use a sheet. Set false to keep the anchor or true to opt in at any width.
  final bool? useSheet;

  @override
  bool updateShouldNotify(TRAdaptiveActions oldWidget) =>
      useSheet != oldWidget.useSheet;

  static bool supports(BuildContext context, List<Widget> actions) {
    final policy = context.getInheritedWidgetOfExactType<TRAdaptiveActions>();
    if (policy == null ||
        actions.isEmpty ||
        !actions.every((item) => item is TRMenuItem && item.closeOnActivate)) {
      return false;
    }
    return policy.useSheet ??
        TRAdaptiveWidthClass.fromWidth(MediaQuery.sizeOf(context).width) ==
            TRAdaptiveWidthClass.compact;
  }

  /// Dispatch only after the sheet is popped so commands can push another route.
  static Future<void> show(
    BuildContext context,
    List<Widget> actions, {
    String? label,
    VoidCallback? onOpen,
    VoidCallback? onClose,
  }) async {
    final scope = context.getInheritedWidgetOfExactType<TRUiDensityScope>();
    final items = actions.cast<TRMenuItem>();
    onOpen?.call();
    final run = await showTRDrawer<VoidCallback>(
      context: context,
      builder: (sheet) => TRUiDensityScope(
        density: scope?.density ?? TRUiDensity.standard,
        controlSize: scope?.controlSize,
        popupSize: scope?.popupSize,
        child: TRDrawer(
          semanticLabel: label,
          maxExtent: .85,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final item in items)
                TRMenuItem(
                  leadingIcon: item.leadingIcon,
                  trailingIcon: item.trailingIcon,
                  semanticLabel: item.semanticLabel,
                  autofocus: item.autofocus,
                  onPressed: item.onPressed == null
                      ? null
                      : () => Navigator.pop(sheet, item.onPressed),
                  child: item.child,
                ),
            ],
          ),
        ),
      ),
    );
    if (!context.mounted) return;
    onClose?.call();
    if (context.mounted) run?.call();
  }
}

// @tinyrack-preview menu
/// A Material menu anchor with Tinyrack layer styling.
class TRMenu extends StatefulWidget {
  const TRMenu({
    required this.trigger,
    required this.menuChildren,
    this.trailingAction,
    this.round = false,
    this.alignmentOffset = const Offset(0, TRGeneratedSpacing.xs),
    this.autofocus = false,
    this.controller,
    this.enabled = true,
    this.focusNode,
    this.layerSize = _defaultMenuLayerSize,
    this.onClose,
    this.onOpen,
    this.uiSize,
    this.useRootOverlay = true,
    super.key,
  }) : primaryAction = null,
       intent = TRIntent.primary,
       label = null;

  /// Creates a menu whose trigger is a circular icon control.
  ///
  /// A menu that opens from a glyph stands in a row of [TRIconButton]s, and a
  /// text trigger's inline padding would make it the one wide control in that
  /// row. The square geometry is the same one [TRIconButton] uses, so the group
  /// reads as one set of commands rather than a pill among buttons.
  ///
  /// [label] names the control for assistive technology, exactly as it does on
  /// [TRIconButton]; a glyph alone has no accessible name.
  const TRMenu.icon({
    required Widget icon,
    required String this.label,
    required this.menuChildren,
    this.alignmentOffset = const Offset(0, TRGeneratedSpacing.xs),
    this.autofocus = false,
    this.controller,
    this.enabled = true,
    this.focusNode,
    this.layerSize = _defaultMenuLayerSize,
    this.onClose,
    this.onOpen,
    this.uiSize,
    this.useRootOverlay = true,
    super.key,
  }) : primaryAction = null,
       intent = TRIntent.primary,
       trigger = icon,
       trailingAction = null,
       round = false;

  /// One pill with separate focus and hit targets. Only the trailing control
  /// opens the menu; [primaryAction] never implicitly selects a menu item.
  const TRMenu.split({
    required this.trigger,
    required VoidCallback this.primaryAction,
    required String this.label,
    required this.menuChildren,
    this.intent = TRIntent.primary,
    this.enabled = true,
    this.uiSize,
    super.key,
  }) : trailingAction = null,
       round = false,
       autofocus = false,
       controller = null,
       focusNode = null,
       layerSize = _defaultMenuLayerSize,
       onClose = null,
       onOpen = null,
       useRootOverlay = true,
       alignmentOffset = const Offset(0, TRGeneratedSpacing.xs);
  final VoidCallback? primaryAction;
  final TRIntent intent;

  /// An independent control beside the trigger. The complete row anchors
  /// the popup, including the action and the shared gap. Requires bounded
  /// width. Only the expanded trigger toggles the menu; the action owns its
  /// focus, semantics and enabled state. Use the same uiSize for both.
  final Widget? trailingAction;

  /// Use a pill surface and matching focus ring for the text trigger.
  /// Does not affect the layer or its items.
  final bool round;

  final Widget trigger;
  final List<Widget> menuChildren;
  final Offset alignmentOffset;
  final bool autofocus;
  final MenuController? controller;
  final bool enabled;
  final FocusNode? focusNode;
  final TRLayerSize layerSize;
  final VoidCallback? onClose;
  final VoidCallback? onOpen;

  /// Control geometry of the trigger.
  ///
  /// A menu trigger stands in a row beside buttons and fields, so it takes the
  /// same sizes they do rather than fixing one density. Popup rows ignore this
  /// override and use the nearest [TRUiDensityScope]'s popup size, with a
  /// minimum of [TRUiSize.xl] for comfortable commands.
  final TRUiSize? uiSize;

  final bool useRootOverlay;

  /// Accessible name of an icon trigger, and the marker that selects the
  /// square geometry.
  ///
  /// Null for a text trigger, which names itself. Published for the same
  /// reason [TRIconButton.label] is: a caller that renders an icon control
  /// identifies it by the name it gave it.
  final String? label;

  @override
  State<TRMenu> createState() => _TRMenuState();
}

class _TRMenuState extends State<TRMenu> {
  MenuController? _internalController;
  FocusNode? _internalFocusNode;
  final GlobalKey _anchorKey = GlobalKey(debugLabel: 'TRMenu anchor');
  Size _anchorSize = Size.zero;
  bool _sheetOpen = false;
  late final _escape = TRMenuEscape(() => _controller.close());

  void _toggle(MenuController controller) {
    if (controller.isOpen) {
      controller.close();
      return;
    }
    if (widget.controller == null &&
        TRAdaptiveActions.supports(context, widget.menuChildren)) {
      if (_sheetOpen) return;
      TRAdaptiveActions.show(
        context,
        widget.menuChildren,
        label: widget.label,
        onOpen: () {
          _sheetOpen = true;
          _handleOpen();
        },
        onClose: () {
          _sheetOpen = false;
          _handleClose();
        },
      );
    } else {
      controller.open();
    }
  }

  MenuController get _controller =>
      widget.controller ?? (_internalController ??= MenuController());
  FocusNode get _focusNode =>
      widget.focusNode ?? (_internalFocusNode ??= FocusNode());

  @override
  void didUpdateWidget(TRMenu oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) _internalController = null;
    if (oldWidget.focusNode != widget.focusNode && widget.focusNode != null) {
      _internalFocusNode?.dispose();
      _internalFocusNode = null;
    }
  }

  @override
  void dispose() {
    _escape.closed();
    _internalFocusNode?.dispose();
    super.dispose();
  }

  void _handleOpen() {
    if (mounted) setState(() {});
    widget.onOpen?.call();
  }

  void _handleClose() {
    if (mounted) setState(() {});
    widget.onClose?.call();
  }

  void _measureAnchor() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final context = _anchorKey.currentContext;
      final renderObject = context?.findRenderObject();
      if (renderObject is! RenderBox || !renderObject.hasSize) return;
      final size = renderObject.size;
      if (size == _anchorSize) return;
      setState(() => _anchorSize = size);
    });
  }

  @override
  Widget build(BuildContext context) {
    _measureAnchor();
    final uiSize = TRUiDensityScope.resolveSize(context, widget.uiSize);
    final density = TRUiDensityScope.of(context);
    final controlSize = TRUiDensityScope.controlSizeOf(context);
    final popupSize = TRUiDensityScope.popupSizeOf(context);
    final controller = _controller;
    final colors = context.tinyrackTheme;
    final split = widget.primaryAction != null;
    final height = split
        ? singleLineHeight(context, uiSize)
        : TRControlMetrics.heightOf(uiSize);
    final iconLabel = widget.label;
    final square = iconLabel != null;
    final round = widget.round || square;
    final radius = round ? TRGeneratedRadii.full : TRRadii.of(context).md;
    Color triggerBackground(Set<WidgetState> states) {
      if (states.contains(WidgetState.pressed)) return colors.surfacePressed;
      if (controller.isOpen || states.contains(WidgetState.hovered)) {
        return colors.surfaceHover;
      }
      return widget.round ? colors.surfaceMuted : Colors.transparent;
    }

    final triggerStyle = ButtonStyle(
      mouseCursor: WidgetStateMouseCursor.clickable,
      animationDuration: Duration.zero,
      backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
      // The animated fill already handles pointer states. Material ink would
      // otherwise show through its rounded corners.
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      // A Material side is behind the fill. Paint keyboard focus above the
      // whole trigger, not just its padded label.
      backgroundBuilder: (context, states, child) => TRFocusRing(
        round: round,
        focused: !controller.isOpen && states.contains(WidgetState.focused),
        child: trAnimatedPressBackground(
          context,
          states,
          child,
          color: triggerBackground(states),
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? colors.textMuted
            : colors.text,
      ),
      minimumSize: WidgetStatePropertyAll(
        square ? Size.square(height) : Size(0, height),
      ),
      padding: WidgetStatePropertyAll(
        square
            ? EdgeInsets.zero
            : EdgeInsets.symmetric(
                horizontal:
                    TRControlMetrics.inlinePaddingOf(uiSize) +
                    TRControlMetrics.borderWidth,
              ),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
      ),
      side: const WidgetStatePropertyAll(BorderSide.none),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      textStyle: WidgetStatePropertyAll(
        TextStyle(
          fontFamily: TRGeneratedFontFamilies.body,
          fontFamilyFallback: TRGeneratedFontFamilies.fallback,
          fontSize: TRControlMetrics.fontSizeOf(uiSize),
          fontWeight: TRGeneratedFontWeights.medium,
          height:
              TRControlMetrics.lineHeightOf(uiSize) /
              TRControlMetrics.fontSizeOf(uiSize),
        ),
      ),
      visualDensity: VisualDensity.standard,
    );

    return SizedBox(
      height: height,
      width: square && !split ? height : null,
      child: NotificationListener<SizeChangedLayoutNotification>(
        onNotification: (_) {
          _measureAnchor();
          return false;
        },
        child: SizeChangedLayoutNotifier(
          key: _anchorKey,
          child: MenuAnchor(
            alignmentOffset: widget.alignmentOffset,
            animated: false,
            childFocusNode: _focusNode,
            controller: controller,
            menuChildren: [
              TRUiDensityScope(
                density: density,
                controlSize: controlSize,
                popupSize: popupSize,
                child: _TRMenuEntryMotion(
                  child: TRLayerSurface(
                    constraints: trLayerConstraints(
                      context,
                      widget.layerSize,
                      anchorSize: _anchorSize,
                    ),
                    child: SingleChildScrollView(
                      primary: false,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: widget.menuChildren,
                      ),
                    ),
                  ),
                ),
              ),
            ],
            onClose: () {
              _escape.closed();
              _handleClose();
            },
            onOpen: () {
              _escape.opened();
              _handleOpen();
            },
            style: TRLayerStyles.menu(
              context,
              size: widget.layerSize,
              anchorSize: _anchorSize,
            ),
            useRootOverlay: widget.useRootOverlay,
            builder: (context, menuController, child) {
              // Keep the name and expanded state on the button's tap target,
              // separate from the surrounding row and its trailing action.
              if (split) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: menuSegment(
                        size: uiSize,
                        intent: widget.intent,
                        onPressed: widget.enabled ? widget.primaryAction : null,
                        child: widget.trigger,
                      ),
                    ),
                    SizedBox(
                      width: TRControlMetrics.heightOf(uiSize),
                      child: MergeSemantics(
                        child: Semantics(
                          expanded: menuController.isOpen || _sheetOpen,
                          child: menuSegment(
                            size: uiSize,
                            intent: widget.intent,
                            label: iconLabel,
                            focusNode: _focusNode,
                            onPressed: widget.enabled
                                ? () => _toggle(menuController)
                                : null,
                            child: Icon(
                              LucideIcons.chevronDown,
                              size: TRControlMetrics.iconSizeOf(uiSize),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }
              final trigger = MergeSemantics(
                child: Semantics(
                  expanded: menuController.isOpen || _sheetOpen,
                  label: iconLabel,
                  child: TRMaterialPressable(
                    enabled: widget.enabled,
                    builder: (context, states) => TextButton(
                      autofocus: widget.autofocus,
                      focusNode: _focusNode,
                      onPressed: widget.enabled
                          ? () => _toggle(menuController)
                          : null,
                      statesController: states,
                      style: triggerStyle,
                      child: square
                          ? IconTheme.merge(
                              data: IconThemeData(
                                size: TRControlMetrics.iconSizeOf(uiSize),
                              ),
                              child: widget.trigger,
                            )
                          : widget.trigger,
                    ),
                  ),
                ),
              );
              final action = widget.trailingAction;
              if (action == null) return trigger;
              return Row(
                spacing: TRSpacing.small,
                children: [
                  Expanded(child: trigger),
                  action,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _TRMenuEntryMotion extends StatefulWidget {
  const _TRMenuEntryMotion({required this.child});

  final Widget child;

  @override
  State<_TRMenuEntryMotion> createState() => _TRMenuEntryMotionState();
}

class _TRMenuEntryMotionState extends State<_TRMenuEntryMotion>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    duration: TRGeneratedMotion.normal,
    vsync: this,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else if (_controller.value == 0 && !_controller.isAnimating) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    child: widget.child,
    builder: (context, child) {
      final value = TRGeneratedMotion.easeOut.transform(_controller.value);
      return Opacity(
        opacity: value,
        child: Transform.scale(
          alignment: Alignment.topCenter,
          scale:
              TRGeneratedMeasurements.overlayClosedScale +
              (1 - TRGeneratedMeasurements.overlayClosedScale) * value,
          child: child,
        ),
      );
    },
  );
}

TRUiSize _menuRowSize(BuildContext context) =>
    TRUiDensityScope.of(context) == TRUiDensity.comfortable
    ? TRUiSize.xl
    : TRLayerStyles.rowSizeOf(context);

ButtonStyle _menuItemStyle(BuildContext context) {
  final style = TRLayerStyles.item(
    context,
    uiSize: _menuRowSize(context),
    showFocusBorder: false,
  );
  if (MenuController.maybeOf(context) == null) return style;
  // Material moves focus on pointer hover. After arrow navigation the
  // stationary pointer still hovers the old row; only focus tracks the target.
  return style.copyWith(
    backgroundBuilder: (context, states, child) => style.backgroundBuilder!(
      context,
      states.difference(const {WidgetState.hovered}),
      child,
    ),
  );
}

/// A command in a [TRMenu].
class TRMenuItem extends StatelessWidget {
  const TRMenuItem({
    required this.child,
    required this.onPressed,
    this.autofocus = false,
    this.closeOnActivate = true,
    this.focusNode,
    this.leadingIcon,
    this.semanticLabel,
    this.shortcut,
    this.trailingIcon,
    super.key,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final bool autofocus;
  final bool closeOnActivate;
  final FocusNode? focusNode;
  final Widget? leadingIcon;
  final String? semanticLabel;
  final MenuSerializableShortcut? shortcut;
  final Widget? trailingIcon;

  @override
  Widget build(BuildContext context) {
    final item = TRMaterialPressable(
      enabled: onPressed != null,
      builder: (context, states) => MenuItemButton(
        autofocus: autofocus,
        closeOnActivate: closeOnActivate,
        focusNode: focusNode,
        leadingIcon: leadingIcon,
        onPressed: onPressed,
        shortcut: shortcut,
        statesController: states,
        style: _menuItemStyle(context),
        trailingIcon: trailingIcon,
        child: child,
      ),
    );
    final spacedItem = Theme(
      data: Theme.of(context).copyWith(
        visualDensity: const VisualDensity(
          horizontal: -TRGeneratedBorders.defaultWidth * 2,
        ),
      ),
      child: item,
    );
    return semanticLabel == null
        ? spacedItem
        : Semantics(label: semanticLabel, child: spacedItem);
  }
}

/// A checkbox setting that stays inside the open menu by default.
class TRMenuCheckboxItem extends StatelessWidget {
  const TRMenuCheckboxItem({
    required this.child,
    required this.value,
    required this.onChanged,
    this.closeOnActivate = false,
    this.focusNode,
    this.trailingIcon,
    this.tristate = false,
    super.key,
  });

  final Widget child;
  final bool? value;
  final ValueChanged<bool?>? onChanged;
  final bool closeOnActivate;
  final FocusNode? focusNode;
  final Widget? trailingIcon;
  final bool tristate;

  @override
  Widget build(BuildContext context) {
    final enabled = onChanged != null;
    return MergeSemantics(
      child: Semantics(
        checked: value ?? false,
        mixed: tristate && value == null,
        enabled: enabled,
        child: TRMenuItem(
          closeOnActivate: closeOnActivate,
          focusNode: focusNode,
          leadingIcon: _TRMenuIndicator(
            kind: switch (value) {
              true => _TRMenuIndicatorKind.check,
              null when tristate => _TRMenuIndicatorKind.mixed,
              _ => _TRMenuIndicatorKind.empty,
            },
          ),
          onPressed: enabled
              ? () {
                  final next = tristate
                      ? switch (value) {
                          false => true,
                          true => null,
                          null => false,
                        }
                      : !(value ?? false);
                  onChanged?.call(next);
                }
              : null,
          trailingIcon: trailingIcon,
          child: child,
        ),
      ),
    );
  }
}

/// A radio setting that stays inside the open menu by default.
class TRMenuRadioItem<T> extends StatelessWidget {
  const TRMenuRadioItem({
    required this.child,
    required this.groupValue,
    required this.onChanged,
    required this.value,
    this.closeOnActivate = false,
    this.focusNode,
    this.toggleable = false,
    this.trailingIcon,
    super.key,
  });

  final Widget child;
  final T? groupValue;
  final ValueChanged<T?>? onChanged;
  final T value;
  final bool closeOnActivate;
  final FocusNode? focusNode;
  final bool toggleable;
  final Widget? trailingIcon;

  @override
  Widget build(BuildContext context) {
    final selected = groupValue == value;
    final enabled = onChanged != null;
    return Semantics(
      checked: selected,
      enabled: enabled,
      inMutuallyExclusiveGroup: true,
      child: TRMenuItem(
        closeOnActivate: closeOnActivate,
        focusNode: focusNode,
        leadingIcon: _TRMenuIndicator(
          kind: selected
              ? _TRMenuIndicatorKind.dot
              : _TRMenuIndicatorKind.empty,
        ),
        onPressed: enabled
            ? () => onChanged?.call(selected && toggleable ? null : value)
            : null,
        trailingIcon: trailingIcon,
        child: child,
      ),
    );
  }
}

/// A cascading submenu inside a [TRMenu].
class TRMenuSubmenu extends StatefulWidget {
  const TRMenuSubmenu({
    required this.child,
    required this.menuChildren,
    this.alignmentOffset,
    this.controller,
    this.focusNode,
    this.layerSize = _defaultMenuLayerSize,
    this.leadingIcon,
    this.trailingIcon,
    super.key,
  });

  final Widget child;
  final List<Widget> menuChildren;
  final Offset? alignmentOffset;
  final MenuController? controller;
  final FocusNode? focusNode;
  final TRLayerSize layerSize;
  final Widget? leadingIcon;
  final Widget? trailingIcon;

  @override
  State<TRMenuSubmenu> createState() => _TRMenuSubmenuState();
}

class _TRMenuSubmenuState extends State<TRMenuSubmenu> {
  final GlobalKey _triggerKey = GlobalKey(debugLabel: 'TRMenuSubmenu trigger');
  Size _anchorSize = Size.zero;

  void _measureAnchor() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final renderObject = _triggerKey.currentContext?.findRenderObject();
      if (renderObject is! RenderBox || !renderObject.hasSize) return;
      final size = renderObject.size;
      if (size == _anchorSize) return;
      setState(() => _anchorSize = size);
    });
  }

  @override
  Widget build(BuildContext context) {
    _measureAnchor();
    final density = TRUiDensityScope.of(context);
    final controlSize = TRUiDensityScope.controlSizeOf(context);
    final popupSize = TRUiDensityScope.popupSizeOf(context);
    return KeyedSubtree(
      key: _triggerKey,
      child: TRMaterialPressable(
        enabled: true,
        builder: (context, states) => SubmenuButton(
          alignmentOffset: widget.alignmentOffset,
          animated: !MediaQuery.disableAnimationsOf(context),
          controller: widget.controller,
          focusNode: widget.focusNode,
          statesController: states,
          leadingIcon: widget.leadingIcon,
          menuChildren: [
            TRUiDensityScope(
              density: density,
              controlSize: controlSize,
              popupSize: popupSize,
              child: TRLayerSurface(
                constraints: trLayerConstraints(
                  context,
                  widget.layerSize,
                  anchorSize: _anchorSize,
                ),
                child: SingleChildScrollView(
                  primary: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: widget.menuChildren,
                  ),
                ),
              ),
            ),
          ],
          menuStyle: TRLayerStyles.menu(
            context,
            alignment: AlignmentDirectional.topEnd,
            size: widget.layerSize,
            anchorSize: _anchorSize,
          ),
          style: _menuItemStyle(context),
          trailingIcon: widget.trailingIcon,
          useRootOverlay: true,
          child: widget.child,
        ),
      ),
    );
  }
}

/// A muted heading for a related group of menu items.
class TRMenuGroupLabel extends StatelessWidget {
  const TRMenuGroupLabel({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final rowSize = _menuRowSize(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        TRControlMetrics.inlinePaddingOf(rowSize),
        TRSpacing.of(context).sm,
        TRControlMetrics.inlinePaddingOf(rowSize),
        TRSpacing.of(context).xs,
      ),
      child: DefaultTextStyle.merge(
        style: TRTypography.resolve(context, TRTextVariant.caption).copyWith(
          color: context.tinyrackTheme.textMuted,
          fontFamilyFallback: TRGeneratedFontFamilies.fallback,
          fontWeight: TRGeneratedFontWeights.strong,
          height: TRGeneratedTypographyLineHeights.md,
        ),
        child: Transform.translate(
          offset: const Offset(0, TRGeneratedBorders.defaultWidth),
          child: child,
        ),
      ),
    );
  }
}

enum _TRMenuIndicatorKind { empty, check, mixed, dot }

class _TRMenuIndicator extends StatelessWidget {
  const _TRMenuIndicator({required this.kind});

  final _TRMenuIndicatorKind kind;

  @override
  Widget build(BuildContext context) => TRLayerPartBoundary(
    name: kind == _TRMenuIndicatorKind.dot
        ? 'radioIndicator'
        : 'checkboxIndicator',
    child: SizedBox.square(
      dimension: TRSpacing.of(context).lg,
      child: switch (kind) {
        _TRMenuIndicatorKind.empty => null,
        _TRMenuIndicatorKind.check || _TRMenuIndicatorKind.mixed => Icon(
          kind == _TRMenuIndicatorKind.check
              ? LucideIcons.check
              : LucideIcons.minus,
          color: context.tinyrackTheme.primaryForeground,
          size: TRSpacing.of(context).lg,
        ),
        _TRMenuIndicatorKind.dot => Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: context.tinyrackTheme.primaryForeground,
              shape: BoxShape.circle,
            ),
            child: SizedBox.square(dimension: TRSpacing.of(context).sm),
          ),
        ),
      },
    ),
  );
}

/// A visual separator between menu groups.
class TRMenuSeparator extends StatelessWidget {
  const TRMenuSeparator({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(vertical: TRSpacing.of(context).xs),
    child: ColoredBox(
      color: context.tinyrackTheme.border,
      child: const SizedBox(height: TRGeneratedBorders.defaultWidth),
    ),
  );
}
