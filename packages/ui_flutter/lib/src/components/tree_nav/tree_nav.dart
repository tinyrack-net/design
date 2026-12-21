import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import '../../internal/card_layout.dart';
import '../../internal/settings_field.dart';
import '../switch/switch.dart';
import '../../internal/focus_source.dart';
import '../../internal/press_interaction.dart';

import '../../generated/tokens.g.dart';
import '../../theme.dart';
import '../../tokens.dart';
import '../../types.dart';
import '../../ui_density.dart';

/// Base class for tree navigation nodes.
sealed class TRTreeNavItem<T extends Object> {
  const TRTreeNavItem({
    required this.value,
    required this.label,
    this.key,
    this.description,
    this.disabled,
  });

  /// Identifies the rendered navigation row.
  final Key? key;
  final T value;
  final Widget label;
  final Widget? description;
  final bool? disabled;
}

/// Expandable tree navigation group.
final class TRTreeNavGroup<T extends Object> extends TRTreeNavItem<T> {
  const TRTreeNavGroup({
    required super.value,
    required super.label,
    required this.children,
    super.key,
    super.description,
    super.disabled,
    this.initiallyExpanded = false,
    this.leading,
    this.trailing,
  });

  final List<TRTreeNavItem<T>> children;
  final bool initiallyExpanded;
  final Widget? leading;
  final Widget? trailing;
}

/// Selectable tree navigation destination.
final class TRTreeNavLeaf<T extends Object> extends TRTreeNavItem<T> {
  const TRTreeNavLeaf({
    required super.value,
    required super.label,
    super.key,
    super.description,
    super.disabled,
    this.leading,
    this.trailing,
    this.showDisclosureIndicator = false,
  });

  final Widget? leading;
  final Widget? trailing;

  /// Whether an actionable leaf shows a direction-aware disclosure indicator.
  ///
  /// Defaults to false to preserve the appearance of existing tree leaves.
  final bool showDisclosureIndicator;
}

/// A quiet settings surface. Only rows are accepted: the group owns the
/// background, clipping, icon rail and edge-to-edge dividers. Rows own activation,
/// semantics and focus. Text keeps a compact vertical inset when it wraps;
/// trailing hit targets share that vertical space rather than adding to it.
/// A trailing switch track ends at the same inset as a static icon, in either
/// direction. The unused hit area extends inward, toward the label.
class TRSettingsGroup extends StatelessWidget {
  const TRSettingsGroup({required this.children, super.key});
  final List<TRNavigationRow> children;

  static const _inset = TRSpacing.large;
  static const _icon = TRGeneratedControlMetrics.xlIconSize;
  static const _gap = TRSpacing.large;
  static const _single = TRSpacing.threeExtraLarge + TRSpacing.extraSmall;
  static const _double = TRSpacing.fourExtraLarge;

  @override
  Widget build(BuildContext context) {
    return _SettingsSurface(children: children);
  }
}

/// Mixed settings rows. Each direct child is one logical row, not a card.
/// The group owns spacing, clipping and rules. Fields retain validation,
/// focus and semantics; labeled selects activate across the entire row.
/// Use [TRSettingsGroup] for navigation-only lists.
class TRSettingsForm extends StatelessWidget {
  const TRSettingsForm({required this.children, super.key});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => _SettingsSurface(
    children: [
      for (final child in children)
        if (child is TRNavigationRow)
          child
        else
          Semantics(
            key: child.key is ValueKey ? child.key : null,
            container: true,
            child: SettingsFieldScope(
              select: child is SettingsChoice,
              child: child is SettingsFullRow
                  ? child
                  : Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: TRSettingsGroup._inset,
                        vertical: TRSpacing.medium,
                      ),
                      child: child,
                    ),
            ),
          ),
    ],
  );
}

class _SettingsSurface extends StatelessWidget {
  const _SettingsSurface({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    final colors = context.tinyrackTheme;
    final icons = children.whereType<TRNavigationRow>().any(
      (row) => row.leading != null,
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(TRSpacing.large),
      child: ColoredBox(
        color: colors.surfaceMuted,
        child: _SettingsRail(
          icons: icons,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (i, row) in children.indexed) ...[
                if (i > 0)
                  ColoredBox(
                    color: colors.borderStrong.withValues(
                      alpha: TRGeneratedOpacity.disabled,
                    ),
                    child: const SizedBox(
                      height: TRGeneratedBorders.defaultWidth,
                    ),
                  ),
                row,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsRail extends InheritedWidget {
  const _SettingsRail({required this.icons, required super.child});
  final bool icons;
  @override
  bool updateShouldNotify(_SettingsRail oldWidget) => icons != oldWidget.icons;
}

/// A standalone navigation destination with TreeNav interaction and geometry.
class TRNavigationRow extends StatelessWidget {
  const TRNavigationRow({
    required this.label,
    this.description,
    this.leading,
    this.trailing,
    this.selected = false,
    this.enabled = true,
    this.onPressed,
    this.uiSize,
    this.alignToControl = false,
    this.disclosure = true,
    this.compact = false,
    this.revealActions = false,
    this.actionPlaceholder,
    this.keepActionsVisible = false,
    super.key,
  }) : _static = false,
       checked = null,
       _onChanged = null;

  /// Controlled, full-row setting. The row owns the only focus and semantics
  /// target; the switch is a visual indicator. Use noninteractive labels and
  /// icons. The surrounding TRListCard owns the insets and dividers.
  const TRNavigationRow.toggle({
    required this.label,
    required bool this.checked,
    required ValueChanged<bool>? onChanged,
    this.description,
    this.leading,
    super.key,
  }) : _onChanged = onChanged,
       _static = false,
       enabled = onChanged != null,
       onPressed = null,
       selected = false,
       disclosure = false,
       compact = false,
       revealActions = false,
       actionPlaceholder = null,
       keepActionsVisible = false,
       alignToControl = false,
       trailing = null,
       uiSize = null;

  final bool? checked;
  final ValueChanged<bool>? _onChanged;

  final Widget label;
  final Widget? description;
  final Widget? leading;
  final Widget? trailing;
  final bool selected;
  final bool enabled;
  final VoidCallback? onPressed;

  /// Whether an actionable row shows the direction-aware chevron.
  ///
  /// The chevron says "this opens a deeper level", which suits a list that
  /// pushes a page. Top-level destinations in a sidebar switch in place and
  /// read cleaner without it.
  final bool disclosure;

  /// Align icons and labels with prefixed fields and toolbar buttons.
  final bool alignToControl;

  /// Use control height and smaller vertical insets for dense navigation.
  /// Text, supporting content and actions can still grow the row.
  final bool compact;

  /// Reserve the action slot but reveal it only on hover or focus within.
  /// For pointer navigation only; semantics and keyboard access remain active.
  final bool revealActions;

  /// Noninteractive status centered in the trailing action's bounds until
  /// hover or keyboard focus. Implies revealActions. Supply status semantics
  /// on the placeholder; both it and the action stay accessible.
  final Widget? actionPlaceholder;

  /// Keep a revealed action visible while its overlay owns focus.
  final bool keepActionsVisible;
  final bool _static;
  const TRNavigationRow.staticContent({
    required this.label,
    this.leading,
    this.trailing,
    this.uiSize,
    this.description,
    super.key,
  }) : compact = false,
       revealActions = false,
       actionPlaceholder = null,
       keepActionsVisible = false,
       checked = null,
       _onChanged = null,
       _static = true,
       alignToControl = true,
       onPressed = null,
       selected = false,
       enabled = true,
       disclosure = false;

  /// Overrides the size supplied by [TRUiDensityScope].
  final TRUiSize? uiSize;

  @override
  Widget build(BuildContext context) {
    final effectiveUiSize = TRUiDensityScope.resolveSize(context, uiSize);
    final rail = context.dependOnInheritedWidgetOfExactType<_SettingsRail>();
    final checked = this.checked;
    final activate = checked == null
        ? onPressed
        : () => _onChanged?.call(!checked);
    final actionable = enabled && activate != null;
    return _TRNavigationRowSurface(
      label: label,
      description: description,
      settings: rail != null,
      leading: rail?.icons == true
          ? SizedBox.square(
              dimension: TRSettingsGroup._icon,
              child: IconTheme.merge(
                data: const IconThemeData(size: TRSettingsGroup._icon),
                child: leading ?? const SizedBox.shrink(),
              ),
            )
          : leading,
      toggled: checked,
      trailing: checked == null
          ? trailing
          : ExcludeSemantics(
              child: ExcludeFocus(
                child: IgnorePointer(
                  child: TRSwitch(checked: checked, readOnly: true),
                ),
              ),
            ),
      selected: selected,
      active: selected,
      staticContent: _static,
      compact: compact,
      revealActions: revealActions,
      actionPlaceholder: actionPlaceholder,
      keepActionsVisible: keepActionsVisible,
      alignToControl: alignToControl,
      cardInset: CardRowLayout.of(context),
      enabled: actionable,
      showDisclosureIndicator: actionable && disclosure,
      kind: _TRNavigationRowKind.leaf,
      onPressed: actionable ? activate : null,
      uiSize: effectiveUiSize,
    );
  }
}

/// Owns tree expansion and selection state.
class TRTreeNavController<T extends Object> extends ChangeNotifier {
  factory TRTreeNavController({T? value, Iterable<T> expanded = const []}) =>
      TRTreeNavController._(value, Set<T>.of(expanded));

  TRTreeNavController._(this._value, this._expanded);

  T? _value;
  Set<T> _expanded;

  T? get value => _value;
  Set<T> get expanded => Set.unmodifiable(_expanded);

  void select(T? value) {
    if (_value == value) return;
    _value = value;
    notifyListeners();
  }

  void setExpanded(T value, bool expanded) {
    final next = Set<T>.of(_expanded);
    final changed = expanded ? next.add(value) : next.remove(value);
    if (!changed) return;
    _expanded = next;
    notifyListeners();
  }

  void toggle(T value) => setExpanded(value, !_expanded.contains(value));

  void replaceExpanded(Iterable<T> values) {
    final next = Set<T>.of(values);
    if (next.length == _expanded.length && next.containsAll(_expanded)) return;
    _expanded = next;
    notifyListeners();
  }
}

// @tinyrack-preview tree-nav
/// A hierarchical navigation tree with keyboard expansion and selection.
class TRTreeNav<T extends Object> extends StatefulWidget {
  const TRTreeNav({
    required this.items,
    this.controller,
    this.defaultValue,
    this.onValueChange,
    this.pageStorageId,
    this.semanticLabel,
    this.uiSize,
    this.explorer = false,
    this.itemSpacing = TRGeneratedSpacing.lg,
    super.key,
  }) : value = null,
       _controlled = false;

  const TRTreeNav.controlled({
    required this.items,
    required this.value,
    this.controller,
    this.onValueChange,
    this.pageStorageId,
    this.semanticLabel,
    this.uiSize,
    this.explorer = false,
    this.itemSpacing = TRGeneratedSpacing.lg,
    super.key,
  }) : defaultValue = null,
       _controlled = true;

  final List<TRTreeNavItem<T>> items;
  final TRTreeNavController<T>? controller;
  final T? defaultValue;
  final T? value;
  final ValueChanged<T?>? onValueChange;
  final Object? pageStorageId;
  final String? semanticLabel;

  /// Overrides the size supplied by [TRUiDensityScope].
  final TRUiSize? uiSize;

  /// Join rows at control height with directional, decorative branch guides.
  /// Overrides [itemSpacing] and removes vertical padding at every depth.
  /// Content can grow the row. Expansion, selection and keyboard semantics
  /// stay with the row; trailing controls keep their own hit and focus targets.
  final bool explorer;

  /// Gap between this tree's top-level items.
  ///
  /// Defaults to [TRGeneratedSpacing.lg], sized for separating unrelated
  /// top-level branches. A consumer rendering a flat list of adjacent
  /// destinations (for example, a settings sidebar) should pass a smaller
  /// public [TRSpacing] token instead.
  final double itemSpacing;
  final bool _controlled;

  @override
  State<TRTreeNav<T>> createState() => _TRTreeNavState<T>();
}

class _TRTreeNavState<T extends Object> extends State<TRTreeNav<T>> {
  TRTreeNavController<T>? _internalController;
  bool _restored = false;

  TRTreeNavController<T> get _controller =>
      widget.controller ??
      (_internalController ??= TRTreeNavController<T>(
        value: widget.defaultValue,
        expanded: _initiallyExpanded(widget.items),
      ));

  T? get _value => widget._controlled ? widget.value : _controller.value;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_handleControllerChange);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_restored || widget.pageStorageId == null) return;
    _restored = true;
    _restoreExpansion();
  }

  @override
  void didUpdateWidget(TRTreeNav<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _internalController)?.removeListener(
        _handleControllerChange,
      );
      if (widget.controller != null) {
        _internalController?.dispose();
        _internalController = null;
      }
      if (widget.pageStorageId != null) _restoreExpansion();
      _controller.addListener(_handleControllerChange);
    }
    if (oldWidget.pageStorageId != widget.pageStorageId) _restored = false;
  }

  @override
  void dispose() {
    _controller.removeListener(_handleControllerChange);
    _internalController?.dispose();
    super.dispose();
  }

  void _handleControllerChange() {
    if (widget.pageStorageId != null) {
      PageStorage.maybeOf(context)?.writeState(
        context,
        _controller.expanded,
        identifier: widget.pageStorageId,
      );
    }
    if (mounted) setState(() {});
  }

  void _restoreExpansion() {
    final stored = PageStorage.maybeOf(
      context,
    )?.readState(context, identifier: widget.pageStorageId);
    if (stored is Set<T>) _controller.replaceExpanded(stored);
  }

  void _select(T value) {
    if (!widget._controlled) _controller.select(value);
    widget.onValueChange?.call(value);
  }

  @override
  Widget build(BuildContext context) {
    final uiSize = TRUiDensityScope.resolveSize(context, widget.uiSize);
    return Semantics(
      container: true,
      label: widget.semanticLabel,
      child: FocusTraversalGroup(
        policy: ReadingOrderTraversalPolicy(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          spacing: widget.explorer ? 0 : widget.itemSpacing,
          children: [
            for (final item in widget.items)
              _TRTreeNavNode<T>(
                key: item.key,
                controller: _controller,
                explorer: widget.explorer,
                item: item,
                onSelect: _select,
                selectedValue: _value,
                uiSize: uiSize,
              ),
          ],
        ),
      ),
    );
  }
}

class _TRTreeNavNode<T extends Object> extends StatelessWidget {
  const _TRTreeNavNode({
    required this.controller,
    required this.explorer,
    this.last,
    required this.item,
    required this.onSelect,
    required this.selectedValue,
    required this.uiSize,
    super.key,
  });

  final TRTreeNavController<T> controller;
  final bool explorer;
  // Roots have no incoming branch.
  final bool? last;
  final TRTreeNavItem<T> item;
  final ValueChanged<T> onSelect;
  final T? selectedValue;
  final TRUiSize uiSize;

  @override
  Widget build(BuildContext context) {
    final item = this.item;
    final group = item is TRTreeNavGroup<T> ? item : null;
    final leaf = item is TRTreeNavLeaf<T> ? item : null;
    final expanded = group != null && controller.expanded.contains(item.value);
    final selected = selectedValue == item.value;
    final activeBranch =
        group != null && _containsValue(group.children, selectedValue);
    final disabled = item.disabled ?? false;
    final leading = group?.leading ?? leaf?.leading;
    final trailing = group?.trailing ?? leaf?.trailing;
    final colors = context.tinyrackTheme;
    final motionDuration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : TRMotion.fast;
    final verticalPadding = explorer ? 0.0 : _treeNavVerticalPadding(uiSize);

    void activate() {
      if (disabled) return;
      group == null ? onSelect(item.value) : controller.toggle(item.value);
    }

    KeyEventResult onDirectionalKey(LogicalKeyboardKey key) {
      if (key == LogicalKeyboardKey.arrowRight && group != null) {
        controller.setExpanded(
          item.value,
          Directionality.of(context) == TextDirection.ltr,
        );
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.arrowLeft && group != null) {
        controller.setExpanded(
          item.value,
          Directionality.of(context) == TextDirection.rtl,
        );
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    final emptyFolder = explorer && group != null && group.children.isEmpty;
    final row = _TRNavigationRowSurface(
      explorer: explorer,
      label: item.label,
      description: item.description,
      leading: leading,
      trailing: trailing,
      selected: group == null && selected,
      active: group == null ? selected : activeBranch,
      enabled: !disabled,
      expanded: expanded,
      showDisclosureIndicator: leaf?.showDisclosureIndicator ?? false,
      kind: group == null || emptyFolder
          ? _TRNavigationRowKind.leaf
          : _TRNavigationRowKind.group,
      onPressed: emptyFolder ? () => onSelect(item.value) : activate,
      onDirectionalKey: emptyFolder ? null : onDirectionalKey,
      uiSize: uiSize,
    );
    final branch = explorer && last != null;
    Widget indented(Widget child, {required bool continuation}) => CustomPaint(
      painter: _ExplorerGuide(
        direction: Directionality.of(context),
        color: colors.borderStrong,
        last: last!,
        continuation: continuation,
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.only(start: TRGeneratedSpacing.lg),
        child: child,
      ),
    );
    final header = branch ? indented(row, continuation: false) : row;
    if (group == null || emptyFolder) return header;

    Widget nested = const SizedBox.shrink();
    if (expanded) {
      nested = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: verticalPadding,
        children: [
          for (final (index, child) in group.children.indexed)
            _TRTreeNavNode<T>(
              key: child.key,
              controller: controller,
              explorer: explorer,
              last: index == group.children.length - 1,
              item: child,
              onSelect: onSelect,
              selectedValue: selectedValue,
              uiSize: uiSize,
            ),
        ],
      );
      if (!explorer) {
        nested = Padding(
          padding: EdgeInsets.only(top: verticalPadding),
          child: Container(
            margin: const EdgeInsetsDirectional.only(
              start: TRGeneratedSpacing.md,
            ),
            padding: const EdgeInsetsDirectional.only(
              start: TRGeneratedSpacing.sm,
            ),
            decoration: BoxDecoration(
              border: BorderDirectional(
                start: BorderSide(color: colors.border),
              ),
            ),
            child: nested,
          ),
        );
      }
    }
    if (motionDuration != Duration.zero) {
      nested = AnimatedSize(
        duration: motionDuration,
        curve: TRMotion.standard,
        alignment: Alignment.topCenter,
        child: nested,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        header,
        branch ? indented(nested, continuation: true) : nested,
      ],
    );
  }
}

// Size the elbow against the actual header, not the expanded node. The
// continuation follows the animated subtree height, including during collapse.
class _ExplorerGuide extends CustomPainter {
  const _ExplorerGuide({
    required this.direction,
    required this.color,
    required this.last,
    required this.continuation,
  });
  final TextDirection direction;
  final Color color;
  final bool last;
  final bool continuation;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || (continuation && last)) return;
    final rtl = direction == TextDirection.rtl;
    double fromStart(double offset) => rtl ? size.width - offset : offset;
    final x = fromStart(TRGeneratedSpacing.sm);
    final mid = size.height / 2;
    final paint = Paint()
      ..color = color
      ..strokeWidth = TRGeneratedBorders.strongWidth;
    canvas.drawLine(Offset(x, 0), Offset(x, last ? mid : size.height), paint);
    if (!continuation) {
      canvas.drawLine(
        Offset(x, mid),
        Offset(fromStart(TRGeneratedSpacing.lg), mid),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_ExplorerGuide old) =>
      direction != old.direction ||
      color != old.color ||
      last != old.last ||
      continuation != old.continuation;
}

enum _TRNavigationRowKind { leaf, group }

class _TRNavigationRowSurface extends StatefulWidget {
  const _TRNavigationRowSurface({
    required this.label,
    required this.active,
    required this.enabled,
    required this.kind,
    required this.onPressed,
    required this.uiSize,
    this.description,
    this.leading,
    this.trailing,
    this.selected = false,
    this.expanded = false,
    this.cardInset,
    this.toggled,
    this.settings = false,
    this.explorer = false,
    this.staticContent = false,
    this.compact = false,
    this.revealActions = false,
    this.actionPlaceholder,
    this.keepActionsVisible = false,
    this.alignToControl = false,
    this.showDisclosureIndicator = false,
    this.onDirectionalKey,
  });

  final Widget label;
  final Widget? description;
  final Widget? leading;
  final Widget? trailing;
  final bool selected;
  final bool active;
  final double? cardInset;
  final bool settings;
  final bool explorer;
  final bool? toggled;
  final Widget? actionPlaceholder;
  final bool keepActionsVisible;
  final bool staticContent, alignToControl, compact, revealActions;
  final bool enabled;
  final bool expanded;
  final bool showDisclosureIndicator;
  final _TRNavigationRowKind kind;
  final VoidCallback? onPressed;
  final KeyEventResult Function(LogicalKeyboardKey key)? onDirectionalKey;
  final TRUiSize uiSize;

  @override
  State<_TRNavigationRowSurface> createState() =>
      _TRNavigationRowSurfaceState();
}

class _TRNavigationRowSurfaceState extends State<_TRNavigationRowSurface>
    with TRFocusSourceMixin {
  final FocusNode _focusNode = FocusNode();
  bool _focused = false;
  bool _focusWithin = false;
  bool _hovered = false;
  bool _pressed = false;
  final _touchPress = TRTouchPressCoordinator();

  @override
  void initState() {
    super.initState();
    initFocusSource();
    // A trailing control owns its own focus surface. Listening to the row's
    // primary focus keeps the row ring from appearing for focused descendants.
    _focusNode.addListener(_handleFocusChange);
  }

  @override
  void dispose() {
    disposeFocusSource();
    _focusNode
      ..removeListener(_handleFocusChange)
      ..dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    final focused = _focusNode.hasPrimaryFocus;
    if (!mounted ||
        (focused == _focused && _focusWithin == _focusNode.hasFocus)) {
      return;
    }
    setState(() {
      _focused = focused;
      _focusWithin = _focusNode.hasFocus;
    });
  }

  void _handlePointerEnter() {
    if (_hovered) return;
    setState(() => _hovered = true);
  }

  void _handlePointerExit() {
    if (!_hovered && !_pressed) return;
    _touchPress.cancel();
    setState(() {
      _hovered = false;
      _pressed = false;
    });
  }

  void _handlePressChanged(bool pressed) {
    if (_pressed == pressed) return;
    if (!pressed) _touchPress.cancel();
    setState(() => _pressed = pressed);
  }

  void _handlePointerDown(PointerDownEvent event) {
    if (_touchPress.begin(event)) _handlePressChanged(true);
  }

  void _handlePointerEnd(PointerEvent event) {
    if (_touchPress.end(event)) _handlePressChanged(false);
  }

  void _activate() {
    if (!widget.enabled) return;
    widget.onPressed?.call();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent || !widget.enabled) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.space) {
      _activate();
      return KeyEventResult.handled;
    }
    final directionalResult = widget.onDirectionalKey?.call(event.logicalKey);
    if (directionalResult == KeyEventResult.handled) return directionalResult!;
    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      FocusScope.of(context).focusInDirection(TraversalDirection.down);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      FocusScope.of(context).focusInDirection(TraversalDirection.up);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final isGroup = widget.kind == _TRNavigationRowKind.group;
    final colors = context.tinyrackTheme;
    final motionDuration = trPressedMotionDuration(context, pressed: _pressed);
    final motionCurve = trPressedMotionCurve(pressed: _pressed);
    final showFocusRing = focusVisible(hasFocus: _focused);
    final background = widget.enabled && _pressed
        ? colors.surfacePressed
        : widget.enabled && !isGroup && widget.selected && _hovered
        ? colors.surfaceSelected
        : widget.enabled &&
              (_hovered || _focused || (!isGroup && widget.selected))
        ? colors.surfaceHover
        : Colors.transparent;
    final foreground = widget.enabled && (widget.active || _hovered || _focused)
        ? colors.text
        : colors.textMuted;
    final contentGap = TRControlMetrics.labelGapOf(widget.uiSize);
    final indicator = _indicator(
      context,
      color: foreground,
      motionDuration: motionDuration,
    );
    final trailing = widget.trailing;
    final showAction =
        widget.keepActionsVisible ||
        _hovered ||
        focusVisible(hasFocus: _focusWithin);
    final fade = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : TRMotion.fast;
    final accessory = widget.settings && indicator == null && trailing != null
        ? SettingsTrailingScope(child: trailing)
        : trailing;
    final content = _TRTreeNavItemContent(
      settings: widget.settings,
      description: widget.description,
      descriptionStyle:
          _treeNavDescriptionStyle(
            widget.uiSize,
            settings: widget.settings,
          ).copyWith(
            color: colors.textMuted,
            fontFamilyFallback: TRGeneratedFontFamilies.fallback,
          ),
      label: widget.label,
      labelStyle:
          (isGroup
                  ? _treeNavGroupLabelStyle(widget.uiSize)
                  : _treeNavLeafLabelStyle(widget.uiSize))
              .copyWith(
                color: widget.settings ? colors.text : foreground,
                fontWeight: isGroup
                    ? widget.active
                          ? TRGeneratedFontWeights.bold
                          : TRGeneratedFontWeights.medium
                    : null,
                fontFamilyFallback: TRGeneratedFontFamilies.fallback,
                height: isGroup ? TRGeneratedTypographyLineHeights.sm : null,
              ),
    );

    final row = MouseRegion(
      onEnter: widget.enabled ? (_) => _handlePointerEnter() : null,
      onExit: widget.enabled ? (_) => _handlePointerExit() : null,
      child: Semantics(
        // A single settings action must not absorb neighboring descriptions
        // or inherit the full page's hit area in web semantics.
        container: widget.settings || widget.toggled != null,
        toggled: widget.toggled,
        button: widget.staticContent || widget.toggled != null ? null : true,
        enabled: widget.staticContent ? null : widget.enabled,
        selected: isGroup || widget.staticContent || widget.toggled != null
            ? null
            : widget.selected,
        expanded: isGroup ? widget.expanded : null,
        child: Focus(
          focusNode: _focusNode,
          canRequestFocus: widget.enabled,
          skipTraversal: !widget.enabled,
          onKeyEvent: _onKey,
          child: Listener(
            onPointerCancel: widget.enabled ? _handlePointerEnd : null,
            onPointerDown: widget.enabled ? _handlePointerDown : null,
            onPointerMove: (event) {
              if (_touchPress.dragged(
                event,
                MediaQuery.maybeGestureSettingsOf(context),
              )) {
                _handlePointerEnd(event);
              }
            },
            onPointerUp: widget.enabled ? _handlePointerEnd : null,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.enabled ? _activate : null,
              onTapCancel: widget.enabled
                  ? () => _handlePressChanged(false)
                  : null,
              onTapDown: widget.enabled
                  ? (_) => _handlePressChanged(true)
                  : null,
              onTapUp: widget.enabled
                  ? (_) => _handlePressChanged(false)
                  : null,
              child: AnimatedOpacity(
                curve: motionCurve,
                duration: motionDuration,
                opacity: widget.enabled || widget.staticContent
                    ? 1
                    : TRGeneratedOpacity.disabled,
                child: AnimatedContainer(
                  curve: motionCurve,
                  duration: motionDuration,
                  constraints: BoxConstraints(
                    minHeight: widget.settings
                        ? (widget.description == null
                              ? TRSettingsGroup._single
                              : TRSettingsGroup._double)
                        : widget.compact || widget.explorer
                        ? TRControlMetrics.heightOf(widget.uiSize)
                        : isGroup
                        ? _treeNavGroupMinHeight(widget.uiSize)
                        : _treeNavLeafMinHeight(widget.uiSize),
                  ),
                  padding: EdgeInsets.symmetric(
                    horizontal: widget.settings
                        ? TRSettingsGroup._inset
                        : widget.alignToControl
                        ? TRControlMetrics.iconInsetOf(widget.uiSize)
                        : widget.cardInset ?? TRGeneratedSpacing.md,
                    vertical: widget.settings || widget.explorer
                        ? 0
                        : widget.compact
                        ? TRSpacing.extraSmall
                        : _treeNavVerticalPadding(widget.uiSize),
                  ),
                  // Keep the ring layer mounted so focus changes do not re-inflate
                  // the row and destroy a trailing control's focus node.
                  foregroundDecoration: BoxDecoration(
                    border: Border.all(
                      color: showFocusRing ? colors.focus : Colors.transparent,
                      width: TRGeneratedBorders.focusWidth,
                    ),
                    borderRadius: BorderRadius.circular(TRGeneratedRadii.md),
                  ),
                  decoration: BoxDecoration(
                    color: background,
                    borderRadius: BorderRadius.circular(TRGeneratedRadii.md),
                  ),
                  child: _treeNavIconTheme(
                    widget.uiSize,
                    Row(
                      children: [
                        if (widget.alignToControl && widget.leading != null)
                          IconTheme.merge(
                            data: IconThemeData(
                              size: TRControlMetrics.iconSizeOf(widget.uiSize),
                            ),
                            child: widget.leading!,
                          )
                        else
                          ?widget.leading,
                        if (widget.leading != null)
                          SizedBox(
                            width: widget.settings
                                ? TRSettingsGroup._gap
                                : contentGap,
                          ),
                        Expanded(
                          child: isGroup
                              ? Transform.translate(
                                  offset: const Offset(
                                    0,
                                    -TRGeneratedBorders.defaultWidth / 2,
                                  ),
                                  child: content,
                                )
                              : widget.settings
                              ? Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: TRSpacing.small,
                                  ),
                                  child: content,
                                )
                              : content,
                        ),
                        if (accessory != null) ...[
                          SizedBox(width: contentGap),
                          if (widget.actionPlaceholder != null)
                            Stack(
                              children: [
                                Positioned.fill(
                                  child: IgnorePointer(
                                    child: Center(
                                      child: AnimatedOpacity(
                                        duration: fade,
                                        opacity: showAction ? 0 : 1,
                                        alwaysIncludeSemantics: true,
                                        child: widget.actionPlaceholder,
                                      ),
                                    ),
                                  ),
                                ),
                                AnimatedOpacity(
                                  duration: fade,
                                  opacity: showAction ? 1 : 0,
                                  alwaysIncludeSemantics: true,
                                  child: accessory,
                                ),
                              ],
                            )
                          else if (widget.revealActions)
                            Opacity(
                              opacity:
                                  widget.keepActionsVisible ||
                                      _hovered ||
                                      _focusWithin
                                  ? 1
                                  : 0,
                              alwaysIncludeSemantics: true,
                              child: accessory,
                            )
                          else
                            accessory,
                        ],
                        if (indicator != null) ...[
                          if (widget.trailing != null)
                            SizedBox(width: contentGap),
                          indicator,
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return widget.staticContent
        ? row
        : trActionSurface(enabled: widget.enabled, child: row);
  }

  Widget? _indicator(
    BuildContext context, {
    required Color color,
    required Duration motionDuration,
  }) {
    if (widget.kind == _TRNavigationRowKind.group) {
      if (widget.trailing != null) return null;
      return AnimatedRotation(
        duration: motionDuration,
        curve: TRMotion.standard,
        turns: widget.expanded ? 0.25 : 0,
        child: Icon(
          LucideIcons.chevronRight,
          color: color,
          size: _treeNavChevronSize(widget.uiSize),
        ),
      );
    }
    if (!widget.enabled || !widget.showDisclosureIndicator) return null;
    return Icon(
      Directionality.of(context) == TextDirection.rtl
          ? LucideIcons.chevronLeft
          : LucideIcons.chevronRight,
      color: color,
      size: _treeNavChevronSize(widget.uiSize),
    );
  }
}

double _treeNavLeafMinHeight(TRUiSize uiSize) => switch (uiSize) {
  TRUiSize.sm ||
  TRUiSize.md => TRControlMetrics.heightOf(uiSize) + TRSpacing.extraSmall * 2,
  TRUiSize.lg || TRUiSize.xl => TRControlMetrics.heightOf(uiSize),
};

double _treeNavGroupMinHeight(TRUiSize uiSize) =>
    TRControlMetrics.heightOf(uiSize);

double _treeNavVerticalPadding(TRUiSize uiSize) => TRSpacing.small;

double _treeNavChevronSize(TRUiSize uiSize) => uiSize == TRUiSize.md
    ? TRSpacing.medium
    : TRControlMetrics.iconSizeOf(uiSize);

TextStyle _treeNavLeafLabelStyle(TRUiSize uiSize) => TRGeneratedTextStyles
    .bodySm
    .copyWith(fontSize: TRControlMetrics.fontSizeOf(uiSize));

TextStyle _treeNavGroupLabelStyle(TRUiSize uiSize) {
  if (uiSize == TRUiSize.md) return TRGeneratedTextStyles.label;
  final fontSize = TRControlMetrics.fontSizeOf(uiSize);
  return TRGeneratedTextStyles.label.copyWith(
    fontSize: fontSize,
    letterSpacing: TRGeneratedTypographyTracking.lg * fontSize,
  );
}

TextStyle _treeNavDescriptionStyle(TRUiSize uiSize, {required bool settings}) {
  final supportingSize = switch (uiSize) {
    TRUiSize.sm || TRUiSize.md => TRUiSize.sm,
    TRUiSize.lg => TRUiSize.md,
    TRUiSize.xl => settings ? TRUiSize.md : TRUiSize.lg,
  };
  return TRGeneratedTextStyles.caption.copyWith(
    fontSize: TRControlMetrics.fontSizeOf(supportingSize),
  );
}

Widget _treeNavIconTheme(TRUiSize uiSize, Widget child) => uiSize == TRUiSize.md
    ? child
    : IconTheme.merge(
        data: IconThemeData(size: TRControlMetrics.iconSizeOf(uiSize)),
        child: child,
      );

bool _containsValue<T extends Object>(
  List<TRTreeNavItem<T>> items,
  T? selectedValue,
) {
  if (selectedValue == null) return false;
  for (final item in items) {
    if (item.value == selectedValue) return true;
    if (item case final TRTreeNavGroup<T> group) {
      if (_containsValue(group.children, selectedValue)) return true;
    }
  }
  return false;
}

class _TRTreeNavItemContent extends StatelessWidget {
  const _TRTreeNavItemContent({
    required this.settings,
    required this.description,
    required this.descriptionStyle,
    required this.label,
    required this.labelStyle,
  });

  final Widget? description;
  final bool settings;
  final TextStyle descriptionStyle;
  final Widget label;
  final TextStyle labelStyle;

  @override
  Widget build(BuildContext context) {
    final description = this.description;
    if (description == null) {
      return DefaultTextStyle.merge(style: labelStyle, child: label);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        DefaultTextStyle.merge(style: labelStyle, child: label),
        if (settings) const SizedBox(height: TRGeneratedSpacing.size2xs),
        DefaultTextStyle.merge(
          maxLines: settings ? null : 1,
          overflow: settings ? TextOverflow.clip : TextOverflow.ellipsis,
          style: descriptionStyle,
          child: description,
        ),
      ],
    );
  }
}

Set<T> _initiallyExpanded<T extends Object>(List<TRTreeNavItem<T>> items) {
  final values = <T>{};
  for (final item in items) {
    if (item case final TRTreeNavGroup<T> group) {
      if (group.initiallyExpanded) values.add(group.value);
      values.addAll(_initiallyExpanded(group.children));
    }
  }
  return values;
}
