import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../generated/tokens.g.dart';
import '../../internal/menu_escape.dart';
import '../../theme.dart';
import '../../tokens.dart';

const _height = TRGeneratedMeasurements.desktopTitleHeight;
const _width = TRGeneratedMeasurements.windowControlWidth;
const _glyph = TRGeneratedMeasurements.windowGlyphSize;

/// Physical window chrome: logo and menus on the left, three contiguous
/// controls flush right, even for RTL content. Supply localized [SubmenuButton]s
/// and a localized [menuLabel] for the collapsed menu. The host owns dragging,
/// double clicks and native hit testing (wrap [maximize] without adding insets).
class TRDesktopTitleBar extends StatefulWidget {
  const TRDesktopTitleBar({
    super.key,
    required this.logo,
    required this.menus,
    required this.menuLabel,
    required this.dragArea,
    required this.minimize,
    required this.maximize,
    required this.close,
  });
  final Widget logo, dragArea, minimize, maximize, close;
  final List<Widget> menus;
  final String menuLabel;
  @override
  State<TRDesktopTitleBar> createState() => _TitleState();
}

class _TitleState extends State<TRDesktopTitleBar> {
  final _bar = MenuController();
  final _compact = MenuController();
  final _first = MenuController();
  late final _escape = TRMenuEscape(_compact.close);
  bool _alt = false;
  MenuController? _target;
  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_key);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_key);
    _escape.closed();
    super.dispose();
  }

  bool _key(KeyEvent event) {
    final keyboard = HardwareKeyboard.instance;
    if (event.logicalKey != LogicalKeyboardKey.altLeft || event.synthesized) {
      _alt = false;
      return false;
    }
    if (event is KeyDownEvent) {
      _alt = keyboard.logicalKeysPressed.length == 1;
      return false;
    }
    if (event is! KeyUpEvent || !_alt) return false;
    _alt = false;
    final target = _target;
    if (target == null ||
        ModalRoute.isCurrentOf(context) == false ||
        !TickerMode.valuesOf(context).enabled) {
      return false;
    }
    if (_bar.isOpen) {
      _bar.close();
    } else if (_compact.isOpen) {
      _compact.close();
    } else {
      target.open();
    }
    return true;
  }

  // Install a controller only on the first enabled trigger for bare Alt.
  // Preserve consumer-owned focus, shortcuts, layout and callbacks.
  Widget _trigger(Widget item) {
    if (_target != null ||
        item is! SubmenuButton ||
        item.menuChildren.isEmpty) {
      return item;
    }
    _target = item.controller ?? _first;
    if (item.controller != null) return item;
    return SubmenuButton(
      key: item.key,
      controller: _first,
      onHover: item.onHover,
      onFocusChange: item.onFocusChange,
      onOpen: item.onOpen,
      onClose: item.onClose,
      style: item.style,
      menuStyle: item.menuStyle,
      alignmentOffset: item.alignmentOffset,
      clipBehavior: item.clipBehavior,
      focusNode: item.focusNode,
      statesController: item.statesController,
      leadingIcon: item.leadingIcon,
      trailingIcon: item.trailingIcon,
      submenuIcon: item.submenuIcon,
      useRootOverlay: item.useRootOverlay,
      hoverOpenDelay: item.hoverOpenDelay,
      animated: item.animated,
      onAnimationStatusChanged: item.onAnimationStatusChanged,
      menuChildren: item.menuChildren,
      child: item.child,
    );
  }

  // Fit localized labels at the actual scale. Rich/custom triggers use the
  // popup rather than guessing their intrinsic width and losing commands.
  bool _fits(BuildContext context, double space) {
    for (final item in widget.menus) {
      if (item is! SubmenuButton ||
          item.leadingIcon != null ||
          item.trailingIcon != null) {
        return false;
      }
      final label = item.child;
      final text = switch (label) {
        Text(:final data) => data,
        MenuAcceleratorLabel(:final label) =>
          MenuAcceleratorLabel.stripAcceleratorMarkers(label),
        _ => null,
      };
      if (text == null) return false;
      const states = <WidgetState>{};
      final style = item.style;
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: (style?.textStyle?.resolve(states) ?? TRTypography.bodySm)
              .merge(label is Text ? label.style : null),
        ),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      final measured =
          painter.width.ceilToDouble() +
          (style?.padding?.resolve(states)?.horizontal ?? TRSpacing.small * 2);
      painter.dispose();
      space -= measured.clamp(
        style?.minimumSize?.resolve(states)?.width ?? 0,
        double.infinity,
      );
      if (space < 0) return false;
    }
    return true;
  }

  Widget _menus(BuildContext context, double space) {
    _target = null;
    if (space < _height || widget.menus.isEmpty) return const SizedBox.shrink();
    if (!_fits(context, space - _height)) {
      _target = _compact;
      return MenuAnchor(
        controller: _compact,
        onOpen: _escape.opened,
        onClose: _escape.closed,
        menuChildren: widget.menus,
        builder: (context, controller, child) => IconButton(
          tooltip: widget.menuLabel,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(
            width: _height,
            height: _height,
          ),
          onPressed: () =>
              controller.isOpen ? controller.close() : controller.open(),
          icon: const Icon(Icons.menu, size: TRSpacing.large),
        ),
      );
    }
    return MenuButtonTheme(
      data: const MenuButtonThemeData(
        style: ButtonStyle(
          textStyle: WidgetStatePropertyAll(TRTypography.bodySm),
          minimumSize: WidgetStatePropertyAll(Size.zero),
          visualDensity: VisualDensity.standard,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: TRSpacing.small),
          ),
          fixedSize: WidgetStatePropertyAll(Size.fromHeight(_height)),
        ),
      ),
      child: MenuBar(
        controller: _bar,
        style: const MenuStyle(
          padding: WidgetStatePropertyAll(EdgeInsets.zero),
          backgroundColor: WidgetStatePropertyAll(Colors.transparent),
          elevation: WidgetStatePropertyAll(0),
          visualDensity: VisualDensity.standard,
        ),
        children: widget.menus.map(_trigger).toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: _height,
    child: Row(
      textDirection: TextDirection.ltr,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) {
              final showLogo = box.maxWidth >= _height * 2;
              return Row(
                textDirection: TextDirection.ltr,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (showLogo)
                    Padding(
                      padding: const EdgeInsets.only(
                        left: TRSpacing.medium,
                        right: TRSpacing.small,
                      ),
                      child: Center(
                        child: SizedBox.square(
                          dimension: TRSpacing.large,
                          child: widget.logo,
                        ),
                      ),
                    ),
                  _menus(
                    context,
                    box.maxWidth -
                        (showLogo
                            ? TRSpacing.medium +
                                  TRSpacing.small +
                                  TRSpacing.large
                            : 0),
                  ),
                  Expanded(child: widget.dragArea),
                ],
              );
            },
          ),
        ),
        for (final control in [widget.minimize, widget.maximize, widget.close])
          SizedBox(width: _width, child: control),
      ],
    ),
  );
}

enum TRWindowControlAction { minimize, maximize, restore, close }

/// A fixed desktop caption hit target. [active] indicates window activation,
/// not whether the command is enabled. [label] names both tooltip and action.
class TRWindowControl extends StatelessWidget {
  const TRWindowControl({
    super.key,
    required this.label,
    required this.action,
    required this.onPressed,
    this.active = true,
  });
  final String label;
  final TRWindowControlAction action;
  final VoidCallback onPressed;
  final bool active;
  @override
  Widget build(BuildContext context) {
    final colors = context.tinyrackTheme;
    final close = action == TRWindowControlAction.close;
    final scheme = Theme.of(context).colorScheme;
    bool highlighted(Set<WidgetState> s) =>
        s.contains(WidgetState.hovered) ||
        s.contains(WidgetState.focused) ||
        s.contains(WidgetState.pressed);
    return SizedBox(
      width: _width,
      height: _height,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: TextButton(
          onPressed: onPressed,
          style: ButtonStyle(
            minimumSize: const WidgetStatePropertyAll(Size.zero),
            padding: const WidgetStatePropertyAll(EdgeInsets.zero),
            shape: const WidgetStatePropertyAll(RoundedRectangleBorder()),
            overlayColor: const WidgetStatePropertyAll(Colors.transparent),
            animationDuration: Duration.zero,
            splashFactory: NoSplash.splashFactory,
            foregroundColor: WidgetStateProperty.resolveWith(
              (s) => highlighted(s)
                  ? (close ? scheme.onError : colors.text)
                  : (active ? colors.text : colors.textMuted),
            ),
            backgroundColor: WidgetStateProperty.resolveWith((s) {
              if (!highlighted(s)) return Colors.transparent;
              final pressed = s.contains(WidgetState.pressed);
              if (close) {
                return pressed
                    ? Color.lerp(
                        colors.danger,
                        scheme.onError,
                        1 - TRGeneratedOpacity.hover,
                      )
                    : colors.danger;
              }
              return pressed
                  ? colors.borderStrong
                  : Color.lerp(
                      colors.surface,
                      colors.borderStrong,
                      TRGeneratedOpacity.disabled,
                    );
            }),
          ),
          child: Semantics(
            label: label,
            child: Builder(
              builder: (context) => CustomPaint(
                size: const Size.square(_glyph),
                painter: _Glyph(
                  action,
                  DefaultTextStyle.of(context).style.color!,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Glyph extends CustomPainter {
  const _Glyph(this.action, this.color);
  final TRWindowControlAction action;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = TRGeneratedBorders.defaultWidth;
    final box = (Offset.zero & size).deflate(pen.strokeWidth / 2);
    switch (action) {
      case TRWindowControlAction.minimize:
        canvas.drawLine(
          Offset(0, box.center.dy + pen.strokeWidth / 2),
          Offset(size.width, box.center.dy + pen.strokeWidth / 2),
          pen,
        );
      case TRWindowControlAction.maximize:
        canvas.drawRect(box, pen);
      case TRWindowControlAction.restore:
        const shift = TRGeneratedBorders.strongWidth;
        final front = Rect.fromLTRB(
          box.left,
          box.top + shift,
          box.right - shift,
          box.bottom,
        );
        canvas.drawRect(front, pen);
        canvas.drawPath(
          Path()
            ..moveTo(box.left + shift, front.top)
            ..lineTo(box.left + shift, box.top)
            ..lineTo(box.right, box.top)
            ..lineTo(box.right, box.bottom - shift)
            ..lineTo(front.right, box.bottom - shift),
          pen,
        );
      case TRWindowControlAction.close:
        canvas.drawLine(box.topLeft, box.bottomRight, pen);
        canvas.drawLine(box.topRight, box.bottomLeft, pen);
    }
  }

  @override
  bool shouldRepaint(_Glyph old) => old.action != action || old.color != color;
}
