import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../generated/tokens.g.dart';
import '../theme.dart';
import '../tokens.dart';
import '../types.dart';
import 'disclosure.dart';
import 'focus_source.dart';
import 'framed_actions.dart';
import 'optical.dart';
import 'press_interaction.dart';
import 'settings_field.dart';

/// Geometry owned by settings lists (TRSettingsGroup and TRSettingsForm).
abstract final class SettingsRowMetrics {
  // Settings rows reach the list clip. A tighter feedback radius cuts off
  // the focus stroke where the two rounded corners intersect.
  static const radius = BorderRadius.all(Radius.circular(TRSpacing.large));

  /// One content edge for every settings card, density and child. Commands
  /// adapt to it through [SettingsCommands]; they never widen the card.
  static const inset = TRSpacing.large;
  static const icon = TRGeneratedControlMetrics.xlIconSize;
  static const gap = TRSpacing.large;
  static const oneLine = TRSpacing.threeExtraLarge;
  static const twoLine = oneLine + TRSpacing.small;
}

/// Tells a settings list whether rows reserve the leading icon rail.
class SettingsRail extends InheritedWidget {
  const SettingsRail({
    required this.icons,
    required this.inset,
    required super.child,
    super.key,
  });
  final double inset;
  final bool icons;

  static SettingsRail? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SettingsRail>();

  @override
  bool updateShouldNotify(SettingsRail oldWidget) =>
      icons != oldWidget.icons || inset != oldWidget.inset;
}

/// The shared row surface of navigation rows, tree nodes and disclosures:
/// one activation, focus, keyboard and feedback implementation.
enum RowKind { leaf, group }

class RowSurface extends StatefulWidget {
  const RowSurface({
    required this.label,
    required this.active,
    required this.enabled,
    required this.kind,
    required this.onPressed,
    required this.uiSize,
    this.description,
    this.leading,
    this.leadingExtent,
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
    this.disclosureOpen,
    this.radius,
    this.onDirectionalKey,
    super.key,
  });

  final Widget label;
  final Widget? description;
  final Widget? leading;
  final double? leadingExtent;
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

  /// Non-null for a row that reveals content below itself. The row keeps
  /// leaf typography and announces the expanded state.
  final bool? disclosureOpen;

  /// Feedback and focus-ring shape. Defaults to medium corners.
  final BorderRadius? radius;
  final RowKind kind;
  final VoidCallback? onPressed;
  final KeyEventResult Function(LogicalKeyboardKey key)? onDirectionalKey;
  final TRUiSize uiSize;

  @override
  State<RowSurface> createState() => _RowSurfaceState();
}

class _RowSurfaceState extends State<RowSurface> with TRFocusSourceMixin {
  final FocusNode _focusNode = FocusNode();
  bool _focused = false;
  bool _focusWithin = false;
  bool _hovered = false;
  bool _pressed = false;
  bool _spaceDown = false;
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
    if (!focused) _spaceDown = false;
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
    if (!node.hasPrimaryFocus) return KeyEventResult.ignored;
    if (widget.disclosureOpen != null &&
        event.logicalKey == LogicalKeyboardKey.space) {
      if (event is KeyDownEvent) _spaceDown = widget.enabled;
      if (event is KeyUpEvent && _spaceDown) {
        _spaceDown = false;
        _activate();
      }
      return KeyEventResult.handled;
    }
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
    final isGroup = widget.kind == RowKind.group;
    final colors = context.tinyrackTheme;
    final motionDuration = trPressedMotionDuration(context, pressed: _pressed);
    final motionCurve = trPressedMotionCurve(pressed: _pressed);
    final slot = outsideDisclosureContent<RowListScope>(context);
    final clearance = slot?.clearance ?? EdgeInsets.zero;
    final corners =
        widget.radius ??
        slot?.radius ??
        (widget.settings
            ? SettingsRowMetrics.radius
            : const BorderRadius.all(TRRadii.medium));
    final radius =
        widget.disclosureOpen == true &&
            (slot?.radius != null || widget.settings)
        ? corners.copyWith(bottomLeft: Radius.zero, bottomRight: Radius.zero)
        : corners;
    final showFocusRing = focusVisible(hasFocus: _focused);
    final background = widget.enabled && _pressed
        ? colors.surfacePressed
        // Settings cards are already muted, so hover alone cannot mark a row.
        : widget.enabled &&
              !isGroup &&
              widget.selected &&
              (_hovered || widget.settings)
        ? colors.surfaceSelected
        : widget.enabled &&
              (_hovered || _focused || (!isGroup && widget.selected))
        ? colors.surfaceHover
        : Colors.transparent;
    final foreground = widget.enabled && (widget.active || _hovered || _focused)
        ? colors.text
        : colors.textMuted;
    final contentGap = TRControlMetrics.labelGapOf(widget.uiSize);
    final indicator = _indicator(context, color: foreground);
    final trailing = widget.trailing;
    final inset = widget.settings
        ? SettingsRail.of(context)!.inset
        : widget.cardInset ??
              (widget.alignToControl
                  ? TRControlMetrics.iconInsetOf(widget.uiSize)
                  : TRGeneratedSpacing.md);
    final endInk = indicator == null
        ? opticalInset(context, trailing, settings: widget.settings)
        : 0.0;
    final vertical = widget.settings && endInk > 0
        ? ghostClearance
        : widget.settings || widget.explorer
        ? 0.0
        : widget.compact
        ? TRSpacing.extraSmall
        : rowVerticalPadding(widget.uiSize);
    final showAction =
        widget.keepActionsVisible ||
        _hovered ||
        focusVisible(hasFocus: _focusWithin);
    final fade = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : TRMotion.fast;
    // Measure the original control, then give text and skeleton samples
    // the same inherited typography, including wrapped values.
    final accessory = widget.settings && trailing != null
        ? DefaultTextStyle.merge(
            style: settingsChoiceStyle(context, widget.uiSize),
            child: indicator == null
                ? SettingsTrailingScope(
                    child: SettingsCommands(child: trailing),
                  )
                : trailing,
          )
        : trailing;
    final content = RowContent(
      settings: widget.settings,
      description: widget.description,
      descriptionStyle:
          rowDescriptionStyle(
            widget.uiSize,
            settings: widget.settings,
          ).copyWith(
            color: colors.textMuted,
            fontFamilyFallback: TRGeneratedFontFamilies.fallback,
          ),
      label: widget.label,
      labelStyle:
          (isGroup
                  ? rowGroupLabelStyle(widget.uiSize)
                  : rowLeafLabelStyle(widget.uiSize))
              .copyWith(
                color: widget.settings ? colors.text : foreground,
                fontWeight: widget.settings && widget.disclosureOpen == true
                    ? TRGeneratedFontWeights.medium
                    : isGroup
                    ? widget.active
                          ? TRGeneratedFontWeights.bold
                          : TRGeneratedFontWeights.medium
                    : null,
                fontFamilyFallback: TRGeneratedFontFamilies.fallback,
                height: isGroup ? TRGeneratedTypographyLineHeights.sm : null,
              ),
    );

    final baseHeight = widget.settings
        ? (widget.description == null
              ? SettingsRowMetrics.oneLine
              : SettingsRowMetrics.twoLine)
        : widget.compact || widget.explorer
        ? TRControlMetrics.heightOf(widget.uiSize)
        : isGroup
        ? rowGroupMinHeight(widget.uiSize)
        : rowLeafMinHeight(widget.uiSize);
    final row = MouseRegion(
      onEnter: widget.enabled ? (_) => _handlePointerEnter() : null,
      onExit: widget.enabled ? (_) => _handlePointerExit() : null,
      child: Semantics(
        // A single settings action must not absorb neighboring descriptions
        // or inherit the full page's hit area in web semantics.
        container:
            widget.settings ||
            widget.toggled != null ||
            widget.disclosureOpen != null,
        toggled: widget.toggled,
        button: widget.staticContent || widget.toggled != null ? null : true,
        enabled: widget.staticContent ? null : widget.enabled,
        selected:
            isGroup ||
                widget.disclosureOpen != null ||
                widget.staticContent ||
                widget.toggled != null
            ? null
            : widget.selected,
        expanded: isGroup
            ? widget.expanded
            : widget.staticContent
            ? null
            : widget.disclosureOpen,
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
                  // Keep the ring layer mounted so focus changes do not re-inflate
                  // the row and destroy a trailing control's focus node.
                  foregroundDecoration: BoxDecoration(
                    border: Border.all(
                      color: showFocusRing ? colors.focus : Colors.transparent,
                      width: TRGeneratedBorders.focusWidth,
                    ),
                    borderRadius: radius,
                  ),
                  decoration: BoxDecoration(
                    color: background,
                    borderRadius: radius,
                  ),
                  // A keyed row can gain or lose a neighbour in one frame.
                  // Animate paint only, never interpolate the list clearance.
                  child: Container(
                    constraints: BoxConstraints(
                      minHeight:
                          clearance.vertical +
                          math.max(widget.leadingExtent ?? 0.0, baseHeight),
                    ),
                    padding:
                        clearance +
                        EdgeInsetsDirectional.symmetric(vertical: vertical)
                            .copyWith(
                              start:
                                  widget.leadingExtent ??
                                  edgePadding(
                                    inset,
                                    opticalInset(
                                      context,
                                      widget.leading,
                                      start: true,
                                    ),
                                  ),
                              end: edgePadding(inset, endInk),
                            )
                            .resolve(Directionality.of(context)),
                    child: rowIconTheme(
                      widget.uiSize,
                      Row(
                        children: [
                          if (widget.alignToControl && widget.leading != null)
                            IconTheme.merge(
                              data: IconThemeData(
                                size: TRControlMetrics.iconSizeOf(
                                  widget.uiSize,
                                ),
                              ),
                              child: widget.leading!,
                            )
                          else
                            ?widget.leading,
                          if (widget.leading != null)
                            SizedBox(
                              width: widget.settings
                                  ? SettingsRowMetrics.gap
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
                                    padding: EdgeInsets.symmetric(
                                      vertical: TRSpacing.small - vertical,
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
      ),
    );
    return widget.staticContent
        ? row
        : trActionSurface(enabled: widget.enabled, child: row);
  }

  Widget? _indicator(BuildContext context, {required Color color}) {
    if (widget.kind == RowKind.group) {
      if (widget.trailing != null) return null;
      return DisclosureChevron(
        open: widget.expanded,
        color: color,
        size: disclosureChevronSize(widget.uiSize),
      );
    }
    if (widget.disclosureOpen case final open?) {
      if (!widget.showDisclosureIndicator) return null;
      return DisclosureChevron(
        open: open,
        settings: widget.settings,
        color: color,
        size: disclosureChevronSize(widget.uiSize),
      );
    }
    if (!widget.enabled || !widget.showDisclosureIndicator) return null;
    return Icon(
      Directionality.of(context) == TextDirection.rtl
          ? LucideIcons.chevronLeft
          : LucideIcons.chevronRight,
      color: color,
      size: disclosureChevronSize(widget.uiSize),
    );
  }
}

double rowLeafMinHeight(TRUiSize uiSize) => switch (uiSize) {
  TRUiSize.md => TRControlMetrics.heightOf(uiSize) + TRSpacing.extraSmall * 2,
  TRUiSize.lg || TRUiSize.xl => TRControlMetrics.heightOf(uiSize),
};

double rowGroupMinHeight(TRUiSize uiSize) => TRControlMetrics.heightOf(uiSize);

double rowVerticalPadding(TRUiSize uiSize) => TRSpacing.small;

TextStyle rowLeafLabelStyle(TRUiSize uiSize) => TRGeneratedTextStyles.bodySm
    .copyWith(fontSize: TRControlMetrics.fontSizeOf(uiSize));

TextStyle settingsChoiceStyle(BuildContext context, TRUiSize size) =>
    rowLeafLabelStyle(size).copyWith(
      color: context.tinyrackTheme.text,
      fontFamilyFallback: TRGeneratedFontFamilies.fallback,
    );

TextStyle rowGroupLabelStyle(TRUiSize uiSize) {
  if (uiSize == TRUiSize.md) return TRGeneratedTextStyles.label;
  final fontSize = TRControlMetrics.fontSizeOf(uiSize);
  return TRGeneratedTextStyles.label.copyWith(
    fontSize: fontSize,
    letterSpacing: TRGeneratedTypographyTracking.lg * fontSize,
  );
}

TextStyle rowDescriptionStyle(TRUiSize uiSize, {required bool settings}) {
  final fontSize = switch (uiSize) {
    TRUiSize.md => TRGeneratedTypographySizes.xs,
    TRUiSize.lg => TRControlMetrics.fontSizeOf(TRUiSize.md),
    TRUiSize.xl => TRControlMetrics.fontSizeOf(
      settings ? TRUiSize.md : TRUiSize.lg,
    ),
  };
  return TRGeneratedTextStyles.caption.copyWith(fontSize: fontSize);
}

Widget rowIconTheme(TRUiSize uiSize, Widget child) => uiSize == TRUiSize.md
    ? child
    : IconTheme.merge(
        data: IconThemeData(size: TRControlMetrics.iconSizeOf(uiSize)),
        child: child,
      );

class RowContent extends StatelessWidget {
  const RowContent({
    super.key,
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
