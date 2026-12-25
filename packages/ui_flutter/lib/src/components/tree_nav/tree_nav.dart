import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../../internal/framed_actions.dart';
import '../../internal/card_layout.dart';
import '../../internal/optical.dart';
import '../../internal/disclosure.dart';
import '../../internal/settings_field.dart';
import '../switch/switch.dart';
import '../../internal/row_surface.dart';

import '../../generated/tokens.g.dart';
import '../../theme.dart';
import '../../tokens.dart';
import '../../types.dart';
import '../../ui_density.dart';
import '../../layout_flow.dart';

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

/// A full-width row aligned by the settings list.
abstract interface class TRSettingsRow implements Widget {
  Widget? get leading;
}

/// A quiet settings surface. Only rows are accepted: the group owns the
/// background, clipping, icon rail and edge-to-edge dividers. Rows own activation,
/// semantics and focus. Text keeps a compact vertical inset when it wraps;
/// trailing hit targets share that vertical space rather than adding to it.
/// A trailing switch track ends at the same inset as a static icon, in either
/// direction. The unused hit area extends inward, toward the label.
class TRSettingsGroup extends StatelessWidget {
  const TRSettingsGroup({required this.children, super.key});
  final List<TRSettingsRow> children;

  @override
  Widget build(BuildContext context) => _SettingsSurface(children: children);
}

/// Mixed settings rows. Direct disclosure rows have independent cards;
/// adjacent ordinary fields share a single divided surface. The parent
/// provides the gap; children retain keyboard focus and expansion semantics.
/// The group owns spacing, clipping and rules. Fields retain validation,
/// focus and semantics. Direct text inputs share hover and focus paint with
/// the row; tapping the label or gutter focuses the editor. Accessory actions
/// remain independent. Labeled selects activate across the entire row.
/// Use [TRSettingsGroup] for navigation-only lists.
class TRSettingsForm extends StatelessWidget {
  const TRSettingsForm({required this.children, super.key});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => _SettingsSurface(
    embeddedInset: RequestFormRail.of(context, this),
    children: children,
  );
}

class _SettingsSurface extends StatelessWidget {
  const _SettingsSurface({
    required this.children,
    this.embeddedInset,
    this.cardIcons,
    super.key,
  });
  final double? embeddedInset;
  final bool? cardIcons;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    assert(
      !DisclosureContentScope.encloses(context),
      'A settings list inside disclosure content stacks one surface on '
      'another. Use TRDividedRows for rows inside the content.',
    );
    if (children.isEmpty) return const SizedBox.shrink();
    final icons =
        cardIcons ??
        children.any((row) => row is TRSettingsRow && row.leading != null);
    // Embedded request forms already have a frame and must not nest cards.
    if (embeddedInset == null &&
        cardIcons == null &&
        children.any((w) => w is SettingsDisclosure)) {
      final cards = <Widget>[];
      for (var start = 0; start < children.length;) {
        final first = children[start];
        var end = start + 1;
        if (first is! SettingsDisclosure) {
          while (end < children.length &&
              children[end] is! SettingsDisclosure) {
            end++;
          }
        }
        cards.add(
          _SettingsSurface(
            key: rowSlotKey(first),
            cardIcons: icons,
            children: children.sublist(start, end),
          ),
        );
        start = end;
      }
      return TRFlowColumn.related(children: cards);
    }
    final colors = context.tinyrackTheme;
    // Only a control on the leading edge can move the label column.
    // Embedded forms take both edges from their surrounding frame.
    final inset =
        embeddedInset ??
        surfaceRail(SettingsRowMetrics.inset, [
          for (final child in children)
            if (child is! TRSettingsRow)
              opticalInset(context, child, start: true),
        ]);
    final endInset =
        embeddedInset ??
        surfaceRail(SettingsRowMetrics.inset, [
          for (final child in children)
            if (child is TRNavigationRow)
              // A menu can become a text command after a partial read. Reserve
              // the same rail for its placeholder and the loaded action group.
              if (opticalInset(context, child.trailing) case final offset
                  when offset > 0) ...[
                offset,
                TRControlMetrics.ghostInsetOf(
                  TRUiDensityScope.resolveSize(context, child.uiSize),
                ),
              ] else
                0.0
            else if (child is! TRSettingsRow)
              opticalInset(context, child),
        ]);
    Widget slot(int index, Widget child) {
      final textRow =
          child is SettingsTextInput || child is SettingsTextPlaceholder;
      final vertical = textRow ? 0.0 : TRSpacing.medium;
      final corners = embeddedInset == null
          ? SettingsRowMetrics.radius
          : BorderRadius.zero;
      final radius = BorderRadius.vertical(
        top: index == 0 ? corners.topLeft : Radius.zero,
        bottom: index == children.length - 1 ? corners.bottomLeft : Radius.zero,
      );
      return RowListScope(
        radius: radius,
        key: rowSlotKey(child),
        kind: RowListKind.settings,
        child: child is TRSettingsRow
            ? child
            : Semantics(
                container: true,
                child: SettingsFieldScope(
                  inset: inset,
                  endInset: endInset,
                  select: child is SettingsChoice,
                  textRow: textRow,
                  child: child is SettingsFullRow
                      ? child
                      : SettingsTextRow.wrap(
                          child,
                          Padding(
                            padding: EdgeInsetsDirectional.fromSTEB(
                              edgePadding(
                                inset,
                                opticalInset(context, child, start: true),
                              ),
                              vertical,
                              edgePadding(
                                endInset,
                                opticalInset(context, child),
                              ),
                              vertical,
                            ),
                            child: FramedActions(child: child),
                          ),
                        ),
                ),
              ),
      );
    }

    Widget rule() => ColoredBox(
      color: colors.borderStrong.withValues(alpha: TRGeneratedOpacity.disabled),
      child: const SizedBox(height: TRGeneratedBorders.defaultWidth),
    );
    final content = SettingsRail(
      icons: icons,
      inset: inset,
      endInset: endInset,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (embeddedInset != null) rule(),
          for (final (i, row) in children.indexed) ...[
            if (i > 0) rule(),
            slot(i, row),
          ],
          if (embeddedInset != null) rule(),
        ],
      ),
    );
    if (embeddedInset != null) return content;
    return ClipRRect(
      borderRadius: SettingsRowMetrics.radius,
      child: ColoredBox(color: colors.surfaceMuted, child: content),
    );
  }
}

/// A standalone navigation destination with TreeNav interaction and geometry.
class TRNavigationRow extends StatelessWidget implements TRSettingsRow {
  const TRNavigationRow({
    required this.label,
    this.description,
    this.leading,
    this.reorderHandle,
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
  }) : assert(leading == null || reorderHandle == null),
       _static = false,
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
  }) : reorderHandle = null,
       _onChanged = onChanged,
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
  @override
  final Widget? leading;

  /// A drag-only leading slot for a ReorderableListView. The target occupies
  /// the leading rail, not an additional control plus the row inset. Provide
  /// keyboard-accessible move commands in [trailing] as well.
  final ({int index, String label, TRUiSize uiSize})? reorderHandle;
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
  }) : reorderHandle = null,
       compact = false,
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
    final rail = outsideDisclosureContent<SettingsRail>(context);
    final checked = this.checked;
    final activate = checked == null
        ? onPressed
        : () => _onChanged?.call(!checked);
    final actionable = enabled && activate != null;
    final grip = reorderHandle;
    final extent = grip == null ? null : TRControlMetrics.heightOf(grip.uiSize);
    final row = RowSurface(
      leadingExtent: extent,
      label: label,
      description: description,
      settings: rail != null,
      leading: grip != null
          ? null
          : rail?.icons == true
          ? SizedBox.square(
              dimension: SettingsRowMetrics.icon,
              child: IconTheme.merge(
                data: const IconThemeData(size: SettingsRowMetrics.icon),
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
      cardInset: outsideDisclosureContent<CardRowLayout>(context)?.inset,
      enabled: actionable,
      showDisclosureIndicator: actionable && disclosure,
      kind: RowKind.leaf,
      onPressed: actionable ? activate : null,
      uiSize: effectiveUiSize,
    );
    if (grip == null) return row;
    // Siblings, not nested recognizers: even a stationary press on the grip
    // must never activate the row. The full row height is available for drag.
    return Stack(
      children: [
        row,
        Positioned.fill(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: SizedBox(
              width: extent,
              child: ReorderableDragStartListener(
                index: grip.index,
                enabled: enabled,
                child: MouseRegion(
                  cursor: enabled
                      ? SystemMouseCursors.grab
                      : SystemMouseCursors.basic,
                  child: Center(
                    child: Icon(
                      LucideIcons.gripVertical,
                      size: TRControlMetrics.iconSizeOf(effectiveUiSize),
                      color: context.tinyrackTheme.textMuted,
                      semanticLabel: grip.label,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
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
    final verticalPadding = explorer ? 0.0 : rowVerticalPadding(uiSize);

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
    final row = RowSurface(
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
      kind: group == null || emptyFolder ? RowKind.leaf : RowKind.group,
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
