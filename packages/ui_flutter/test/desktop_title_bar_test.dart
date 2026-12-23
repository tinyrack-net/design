import 'dart:ui' show PointerDeviceKind;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';
import 'support/geometry.dart';

Widget _app({
  double width = 800,
  bool dark = false,
  TextDirection direction = TextDirection.ltr,
  double scale = 1,
  VoidCallback? close,
}) {
  Widget control(TRWindowControlAction a) =>
      TRWindowControl(action: a, label: a.name, onPressed: close ?? () {});
  return MaterialApp(
    theme: dark ? TinyrackTheme.dark() : TinyrackTheme.light(),
    home: Material(
      child: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(scale)),
        child: Directionality(
          textDirection: direction,
          child: TRUiDensityScope(
            density: dark ? TRUiDensity.comfortable : TRUiDensity.standard,
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                child: TRDesktopTitleBar(
                  logo: const FlutterLogo(),
                  menuLabel: 'Menu',
                  menus: [
                    for (final e in const {
                      'File': 'Open',
                      'Edit': 'Copy',
                      'Help': 'About',
                    }.entries)
                      SubmenuButton(
                        menuChildren: [
                          MenuItemButton(
                            onPressed: () {},
                            child: Text(e.value),
                          ),
                        ],
                        child: Text(e.key),
                      ),
                  ],
                  dragArea: const SizedBox.expand(key: ValueKey('drag')),
                  minimize: control(TRWindowControlAction.minimize),
                  maximize: control(
                    dark
                        ? TRWindowControlAction.restore
                        : TRWindowControlAction.maximize,
                  ),
                  close: control(TRWindowControlAction.close),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('caption tiles frame through hover, press, compact and RTL', (
    t,
  ) async {
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer();
    addTearDown(mouse.removePointer);
    var taps = 0;
    for (final compact in [false, true]) {
      await t.pumpWidget(
        _app(
          width: compact ? 300 : 800,
          dark: compact,
          direction: compact ? TextDirection.rtl : TextDirection.ltr,
          scale: compact ? 1.5 : 1,
          close: () => taps++,
        ),
      );
      await t.pumpAndSettle();
      final bar = t.getRect(find.byType(TRDesktopTitleBar));
      final logo = t.getRect(find.byType(FlutterLogo));
      expect(logo.left - bar.left, 12);
      expectVerticallyCentered(bar, logo);
      expect(find.byTooltip('Menu'), compact ? findsOneWidget : findsNothing);
      expect(find.bySemanticsLabel('minimize'), findsOneWidget);
      final controls = find.byType(TRWindowControl);
      final faces = find.descendant(
        of: controls,
        matching: find.byType(TextButton),
      );
      final drag = t.getRect(find.byKey(const ValueKey('drag')));
      var x = drag.right;
      for (int i = 0; i < 3; i++) {
        final face = t.getRect(faces.at(i));
        expect(face, Rect.fromLTWH(x, bar.top, 46, 36));
        expect(face.bottom, bar.bottom);
        x = face.right;
      }
      expect(x, bar.right);
      final close = t.getRect(faces.last);
      final point = close.bottomRight - const Offset(1, 1);
      await mouse.moveTo(point);
      await t.pumpAndSettle();
      Color? fill() => t
          .widget<Material>(
            find
                .descendant(of: faces.last, matching: find.byType(Material))
                .first,
          )
          .color;
      final hover = fill()!;
      expect(hover.r, greaterThan(hover.g));
      await mouse.down(point);
      await t.pumpAndSettle();
      expect(fill(), isNot(hover));
      expect(t.getRect(faces.last), close);
      await mouse.up();
      await t.pumpAndSettle();
    }
    expect(taps, 2);
  });
  testWidgets('hover switches open menus; Alt and arrows operate the bar', (
    t,
  ) async {
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    await t.tap(find.text('File'));
    await t.pumpAndSettle();
    expect(find.text('Open'), findsOneWidget);
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer();
    addTearDown(mouse.removePointer);
    await mouse.moveTo(t.getCenter(find.text('Edit')));
    await t.pumpAndSettle();
    expect(find.text('Copy'), findsOneWidget);
    expect(find.text('Open'), findsNothing);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    await t.sendKeyEvent(LogicalKeyboardKey.altLeft);
    await t.pumpAndSettle();
    expect(find.text('Open'), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await t.pumpAndSettle();
    await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await t.pumpAndSettle();
    expect(find.text('Copy'), findsOneWidget);
  });
  testWidgets('resizing while open replaces the anchor without losing Alt', (
    t,
  ) async {
    await t.pumpWidget(_app());
    await t.sendKeyEvent(LogicalKeyboardKey.altLeft);
    await t.pumpAndSettle();
    expect(find.text('Open'), findsOneWidget);
    await t.pumpWidget(_app(width: 300));
    await t.pumpAndSettle();
    expect(find.text('Open'), findsNothing);
    await t.sendKeyEvent(LogicalKeyboardKey.altLeft);
    await t.pumpAndSettle();
    expect(find.text('Help'), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(find.text('Help'), findsNothing);
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    expect(find.text('File'), findsOneWidget);
  });
  testWidgets('compact menu retains all triggers and ignores Alt chords', (
    t,
  ) async {
    await t.pumpWidget(_app(width: 280));
    await t.pumpAndSettle();
    await t.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
    await t.sendKeyEvent(LogicalKeyboardKey.keyX);
    await t.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
    await t.pumpAndSettle();
    expect(find.text('File'), findsNothing);
    await t.tap(find.byTooltip('Menu'));
    await t.pumpAndSettle();
    expect(find.text('Help'), findsOneWidget);
    await t.tap(find.text('File'));
    await t.pumpAndSettle();
    expect(find.text('Open'), findsOneWidget);
  });
}
