import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: implementation_imports
import 'package:tinyrack_ui/src/generated/tokens.g.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';
// ignore: implementation_imports
import 'package:tinyrack_ui/src/internal/layer.dart';

import 'support/geometry.dart';

Finder get _selectTriggers => find.descendant(
  of: find.byWidgetPredicate((widget) => widget is TRSelect),
  matching: find.byType(TextButton),
);

/// The annotation a [TRMenu] wraps its trigger in. It carries the button role
/// and the expanded state, which the inner [TextButton] node does not.
Finder get _menuTriggerAnnotation => find
    .ancestor(of: find.byType(TextButton), matching: find.byType(Semantics))
    .first;

Finder _layerBoundary(TRLayerBoundaryKind kind) => find.byWidgetPredicate(
  (widget) => widget is TRLayerBoundary && widget.kind == kind,
);

Widget _app(Widget child, {double? width, TextDirection? textDirection}) {
  final body = width == null
      ? child
      : Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: width, child: child),
        );
  return MaterialApp(
    theme: TinyrackTheme.light(),
    builder: textDirection == null
        ? null
        : (context, child) =>
              Directionality(textDirection: textDirection, child: child!),
    home: Scaffold(body: body),
  );
}

void main() {
  for (final direction in TextDirection.values) {
    testWidgets(
      'compact command and select layers keep their form anchor $direction',
      (t) async {
        await t.pumpWidget(
          _app(
            Directionality(
              textDirection: direction,
              child: TRUiDensityScope(
                controlSize: TRUiSize.lg,
                popupSize: TRUiSize.md,
                child: Column(
                  children: [
                    TRMenu.icon(
                      icon: const Icon(Icons.more_horiz),
                      label: 'Actions',
                      menuChildren: [
                        TRMenuItem(onPressed: () {}, child: const Text('Keep')),
                        TRMenuItem(onPressed: () {}, child: const Text('Drop')),
                      ],
                    ),
                    TRSelect<int>.controlled(
                      value: 1,
                      searchable: true,
                      width: 240,
                      items: const [
                        TRSelectItem(value: 1, label: 'First'),
                        TRSelectItem(value: 2, label: 'Second'),
                      ],
                      onValueChange: (_) {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        final anchor = t.getRect(_selectTriggers);
        expect(anchor.height, 40);
        await t.tap(find.byType(TRMenu));
        await t.pumpAndSettle();
        final menu = t.getRect(_layerBoundary(TRLayerBoundaryKind.menu));
        expect(menu.width, 128);
        final a = t.getRect(find.widgetWithText(MenuItemButton, 'Keep'));
        final b = t.getRect(find.widgetWithText(MenuItemButton, 'Drop'));
        expect(a.height, 32);
        expect(a.bottom, b.top);
        expect(a.top - menu.top, menu.bottom - b.bottom);
        await t.tap(find.text('Keep'));
        await t.pumpAndSettle();
        await t.tap(_selectTriggers);
        await t.pumpAndSettle();
        final field = t.getRect(find.byType(TRTextField));
        final first = t.getRect(find.widgetWithText(MenuItemButton, 'First'));
        final second = t.getRect(find.widgetWithText(MenuItemButton, 'Second'));
        expect(first.height, 32);
        expect(first.left, field.left);
        expect(first.right, field.right);
        expect(second.top - first.bottom, 4);
        expect(t.getRect(find.byType(TRSelect<int>)), anchor);
        final search = t.widget<TRTextField>(find.byType(TRTextField));
        expect(search.appearance, TRFieldAppearance.ghost);
        expect(search.leadingIcon, isNotNull);
        final before = t.getRect(_layerBoundary(TRLayerBoundaryKind.select));
        await t.enterText(find.byType(EditableText), 'Sec');
        await t.pumpAndSettle();
        expect(t.getRect(_layerBoundary(TRLayerBoundaryKind.select)), before);
        expect(t.getRect(find.widgetWithText(MenuItemButton, 'Second')), first);
      },
    );
  }
  testWidgets('shared layer options highlight with fill and no focus border', (
    tester,
  ) async {
    late ButtonStyle style;
    late BuildContext styleContext;
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) {
            styleContext = context;
            style = TRLayerStyles.option(context, highlighted: true);
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    final colors = TinyrackTheme.light().extension<TinyrackThemeData>()!;
    final background = style.backgroundBuilder!(styleContext, {}, null);
    expect(
      (background as AnimatedContainer).decoration,
      BoxDecoration(
        color: colors.surfaceHover,
        borderRadius: BorderRadius.circular(TRGeneratedRadii.sm),
      ),
    );
    final side = style.side!.resolve({})!;
    expect(side.color, Colors.transparent);
    expect(side.width, TRGeneratedBorders.defaultWidth);
  });

  group('TRMenu', () {
    testWidgets(
      'round split trigger anchors to both controls across sizes and directions',
      (tester) async {
        final focus = FocusNode();
        addTearDown(focus.dispose);
        var actions = 0;
        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer();
        addTearDown(mouse.removePointer);
        for (final density in TRUiDensity.values) {
          for (final direction in TextDirection.values) {
            for (final width in [360.0, 294.0]) {
              await tester.pumpWidget(
                _app(
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: SizedBox(
                      width: width,
                      child: Builder(
                        builder: (context) => MediaQuery(
                          data: MediaQuery.of(context).copyWith(
                            textScaler: TextScaler.linear(
                              width == 360 ? 1 : 1.3,
                            ),
                          ),
                          child: TRUiDensityScope(
                            density: density,
                            child: TRMenu(
                              focusNode: focus,
                              round: true,
                              trigger: const Text('Queue'),
                              trailingAction: TRIconButton(
                                label: 'Pause',
                                icon: const Icon(Icons.pause),
                                onPressed: () => actions++,
                              ),
                              layerSize: const TRLayerSize(
                                width: TRLayerWidth.matchAnchor(),
                              ),
                              menuChildren: [
                                TRMenuItem(
                                  onPressed: () {},
                                  child: const Text('Next'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  textDirection: direction,
                ),
              );
              await tester.pumpAndSettle();
              final anchor = tester.getRect(find.byType(TRMenu));
              final button = find.ancestor(
                of: find.text('Queue'),
                matching: find.byType(TextButton),
              );
              final trigger = tester.getRect(button);
              final action = tester.getRect(find.byType(TRIconButton));
              expectVerticallyCentered(trigger, action);
              expect(trigger.expandToInclude(action), anchor);
              expect(
                anchor.width - trigger.width - action.width,
                TRSpacing.small,
              );
              final old = actions;
              await tester.tap(find.byIcon(Icons.pause));
              await tester.pumpAndSettle();
              expect(actions, old + 1);
              final layer = _layerBoundary(TRLayerBoundaryKind.menu);
              expect(layer, findsNothing);
              await mouse.moveTo(trigger.center);
              await mouse.down(trigger.center);
              await tester.pump();
              expect(tester.getRect(button), trigger);
              await mouse.up();
              await tester.pumpAndSettle();
              final surface = tester.getRect(layer);
              expect(surface.left, closeTo(anchor.left, .01));
              expect(surface.right, closeTo(anchor.right, .01));
              expectNoSurfaceOverlap([surface, anchor]);
              expect(
                tester
                    .widget<TRFocusRing>(
                      find
                          .descendant(
                            of: button,
                            matching: find.byType(TRFocusRing),
                          )
                          .first,
                    )
                    .round,
                isTrue,
              );
              await tester.sendKeyEvent(LogicalKeyboardKey.escape);
              await tester.pumpAndSettle();
              expect(layer, findsNothing);
              focus.requestFocus();
              await tester.pump();
              await tester.sendKeyEvent(LogicalKeyboardKey.enter);
              await tester.pumpAndSettle();
              expect(tester.getRect(layer).width, anchor.width);
              await tester.tap(find.text('Next'));
              await tester.pumpAndSettle();
              expect(layer, findsNothing);
            }
          }
        }
      },
    );

    testWidgets('menu items start touch feedback immediately', (tester) async {
      await tester.pumpWidget(
        _app(
          TRMenu(
            trigger: const Text('Actions'),
            menuChildren: [
              TRMenuItem(onPressed: () {}, child: const Text('Duplicate')),
            ],
          ),
        ),
      );
      await tester.tap(find.text('Actions'));
      await tester.pumpAndSettle();

      final touch = await tester.startGesture(
        tester.getCenter(find.text('Duplicate')),
        kind: PointerDeviceKind.touch,
      );
      await tester.pump();

      final surface = tester
          .widgetList<AnimatedContainer>(
            find.descendant(
              of: find.widgetWithText(MenuItemButton, 'Duplicate'),
              matching: find.byType(AnimatedContainer),
            ),
          )
          .singleWhere((container) => container.decoration != null);
      final colors = TinyrackTheme.light().extension<TinyrackThemeData>()!;
      expect(
        (surface.decoration! as BoxDecoration).color,
        colors.surfacePressed,
      );
      expect(surface.duration, TRGeneratedMotion.immediate);
      expect(surface.curve, TRGeneratedMotion.easeOut);

      await touch.cancel();
      await tester.pump();
      final releasing = tester
          .widgetList<AnimatedContainer>(
            find.descendant(
              of: find.widgetWithText(MenuItemButton, 'Duplicate'),
              matching: find.byType(AnimatedContainer),
            ),
          )
          .singleWhere((container) => container.decoration != null);
      expect(releasing.duration, TRGeneratedMotion.fast);
      expect(releasing.curve, TRGeneratedMotion.standard);
    });

    testWidgets('keeps menu layers bordered without a focused item border', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          TRMenu(
            trigger: const Text('Actions'),
            menuChildren: [
              TRMenuItem(onPressed: () {}, child: const Text('Duplicate')),
            ],
          ),
        ),
      );

      await tester.tap(find.text('Actions'));
      await tester.pumpAndSettle();

      final item = tester.widget<MenuItemButton>(
        find.widgetWithText(MenuItemButton, 'Duplicate'),
      );
      final focusedSide = item.style?.side?.resolve({WidgetState.focused});
      expect(focusedSide?.color, Colors.transparent);
      expect(focusedSide?.width, TRGeneratedBorders.defaultWidth);

      final surface = tester.widget<Container>(
        find
            .descendant(
              of: _layerBoundary(TRLayerBoundaryKind.menu),
              matching: find.byType(Container),
            )
            .first,
      );
      final decoration = surface.decoration! as BoxDecoration;
      expect(decoration.border, isA<Border>());
      final border = decoration.border! as Border;
      expect(border.top.style, BorderStyle.solid);
      expect(
        border.top.color,
        TinyrackTheme.light().extension<TinyrackThemeData>()!.border,
      );
      expect(border.top.width, TRGeneratedBorders.defaultWidth);
    });

    testWidgets('draws every layer surface with the same quiet hairline', (
      tester,
    ) async {
      for (final brightness in Brightness.values) {
        final theme = brightness == Brightness.light
            ? TinyrackTheme.light()
            : TinyrackTheme.dark();
        final colors = theme.extension<TinyrackThemeData>()!;
        await tester.pumpWidget(
          MaterialApp(
            key: ValueKey(brightness),
            theme: theme,
            home: Scaffold(
              body: TRMenu(
                trigger: const Text('Actions'),
                menuChildren: [
                  TRMenuItem(onPressed: () {}, child: const Text('Duplicate')),
                ],
              ),
            ),
          ),
        );

        await tester.tap(find.text('Actions'));
        await tester.pumpAndSettle();

        final surface = tester.widget<Container>(
          find
              .descendant(
                of: _layerBoundary(TRLayerBoundaryKind.menu),
                matching: find.byType(Container),
              )
              .first,
        );
        final border = (surface.decoration! as BoxDecoration).border! as Border;
        expect(border.top.color, colors.border, reason: '$brightness');
        expect(
          border.top.width,
          TRGeneratedBorders.defaultWidth,
          reason: '$brightness',
        );
      }
    });

    testWidgets('renders menu rows at the layer row height', (tester) async {
      await tester.pumpWidget(
        _app(
          TRMenu(
            trigger: const Text('Actions'),
            menuChildren: [
              TRMenuItem(onPressed: () {}, child: const Text('Duplicate')),
            ],
          ),
        ),
      );

      await tester.tap(find.text('Actions'));
      await tester.pumpAndSettle();

      expect(
        tester.getSize(find.widgetWithText(MenuItemButton, 'Duplicate')).height,
        TRControlMetrics.heightOf(TRUiSize.md),
      );
    });

    testWidgets('separates grouped rows with a token gap', (tester) async {
      await tester.pumpWidget(
        _app(
          TRMenu(
            trigger: const Text('Actions'),
            menuChildren: [
              TRMenuItem(onPressed: () {}, child: const Text('Duplicate')),
              const TRMenuSeparator(),
              TRMenuItem(onPressed: () {}, child: const Text('Delete')),
            ],
          ),
        ),
      );

      await tester.tap(find.text('Actions'));
      await tester.pumpAndSettle();

      expect(
        tester.getSize(find.byType(TRMenuSeparator)).height,
        TRGeneratedSpacing.xs * 2 + TRGeneratedBorders.defaultWidth,
      );
    });

    testWidgets('sizes its trigger like every other control', (tester) async {
      for (final size in TRUiSize.values) {
        await tester.pumpWidget(
          _app(
            TRMenu(
              uiSize: size,
              trigger: const Text('Actions'),
              menuChildren: [
                TRMenuItem(onPressed: () {}, child: const Text('Duplicate')),
              ],
            ),
          ),
        );

        expect(
          tester.getSize(find.byType(TextButton)).height,
          TRControlMetrics.heightOf(size),
          reason: '$size',
        );
        expect(
          tester
              .widget<TextButton>(find.byType(TextButton))
              .style!
              .textStyle!
              .resolve(<WidgetState>{})!
              .fontSize,
          TRControlMetrics.fontSizeOf(size),
          reason: '$size',
        );
      }
    });

    testWidgets('keyboard focus marks the trigger only until the menu opens', (
      tester,
    ) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await tester.pumpWidget(
        _app(
          TRMenu.icon(
            focusNode: focus,
            icon: const Icon(Icons.more_horiz),
            label: 'Options',
            menuChildren: [
              TRMenuItem(onPressed: () {}, child: const Text('Delete')),
            ],
          ),
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      focus.requestFocus();
      await tester.pumpAndSettle();
      final ring = find.descendant(
        of: find.byType(TextButton).first,
        matching: find.byType(TRFocusRing),
      );
      expect(tester.widget<TRFocusRing>(ring).focused, isTrue);
      expect(tester.widget<TRFocusRing>(ring).round, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('Delete'), findsOneWidget);
      expect(tester.widget<TRFocusRing>(ring).focused, isFalse);
    });

    testWidgets('open icon trigger paints no extra ink at the corners', (
      tester,
    ) async {
      final key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          theme: TinyrackTheme.dark(),
          home: Scaffold(
            body: Builder(
              builder: (context) => RepaintBoundary(
                key: key,
                // Match the open fill so any extra corner highlight is visible.
                child: ColoredBox(
                  color: context.tinyrackTheme.surfaceHover,
                  child: TRMenu.icon(
                    icon: const SizedBox.shrink(),
                    label: 'Options',
                    menuChildren: [
                      TRMenuItem(onPressed: () {}, child: const Text('Delete')),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer();
      addTearDown(mouse.removePointer);
      final center = tester.getCenter(find.byType(TextButton));
      await mouse.moveTo(center);
      await mouse.down(center);
      await mouse.up();
      await tester.pumpAndSettle();
      expect(find.text('Delete'), findsOneWidget);
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage();
        final bytes = await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        );
        image.dispose();
        final pixels = bytes!.buffer.asUint32List();
        expect(pixels.toSet(), hasLength(1));
      });
    });

    testWidgets('open icon menu and selected toolbar paint matching circles', (
      tester,
    ) async {
      final key = GlobalKey();
      await tester.pumpWidget(
        _app(
          RepaintBoundary(
            key: key,
            child: ColoredBox(
              color: Colors.white,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TRMenu.icon(
                    uiSize: TRUiSize.md,
                    icon: const SizedBox.shrink(),
                    label: 'Options',
                    menuChildren: [
                      TRMenuItem(onPressed: () {}, child: const Text('Open')),
                    ],
                  ),
                  TRToolbarButton(
                    selected: true,
                    onPressed: () {},
                    child: const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byType(TRMenu));
      await tester.pumpAndSettle();
      expect(find.text('Open'), findsOneWidget);
      final controls = find.descendant(
        of: find.byKey(key),
        matching: find.byType(TextButton),
      );
      final left = tester.getRect(controls.first);
      final right = tester.getRect(controls.last);
      expect(left.size, right.size);
      expect(left.centerRight, right.centerLeft);
      expect(left.width, left.height);
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage();
        final bytes = await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        );
        final pixels = bytes!.buffer.asUint32List();
        final d = image.height;
        expect(image.width, 2 * d);
        image.dispose();
        for (final offset in [0, d]) {
          int pixel(int x, int y) => pixels[y * 2 * d + offset + x];
          final inset = d ~/ 10;
          expect(pixel(inset, inset), 0xffffffff);
          expect(pixel(d - 1 - inset, d - 1 - inset), 0xffffffff);
          expect(pixel(d ~/ 2, inset), isNot(0xffffffff));
          expect(pixel(inset, d ~/ 2), isNot(0xffffffff));
        }
      });
    });

    testWidgets('squares an icon trigger at every size', (tester) async {
      for (final size in TRUiSize.values) {
        await tester.pumpWidget(
          _app(
            TRMenu.icon(
              uiSize: size,
              icon: const Icon(Icons.add),
              label: 'New tab',
              menuChildren: [
                TRMenuItem(onPressed: () {}, child: const Text('Duplicate')),
              ],
            ),
          ),
        );

        expect(
          tester.getSize(find.byType(TextButton).first),
          Size.square(TRControlMetrics.heightOf(size)),
          reason: '$size',
        );
        expect(
          IconTheme.of(tester.element(find.byType(Icon))).size,
          TRControlMetrics.iconSizeOf(size),
          reason: '$size',
        );
      }
    });

    testWidgets(
      'keeps the trigger size while popup rows follow the anchor density',
      (tester) async {
        final density = ValueNotifier(TRUiDensity.standard);
        addTearDown(density.dispose);
        await tester.pumpWidget(
          _app(
            ValueListenableBuilder<TRUiDensity>(
              valueListenable: density,
              builder: (context, value, child) => TRUiDensityScope(
                density: value,
                child: TRMenu.icon(
                  uiSize: TRUiSize.lg,
                  icon: const Icon(Icons.add),
                  label: 'New tab',
                  menuChildren: [
                    TRMenuItem(
                      leadingIcon: const Icon(Icons.chat_bubble_outline),
                      onPressed: () {},
                      child: const Text('New session'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.byType(TextButton));
        await tester.pumpAndSettle();
        final row = find.widgetWithText(MenuItemButton, 'New session');
        expect(
          tester.getSize(find.byType(TextButton).first),
          Size.square(TRControlMetrics.heightOf(TRUiSize.lg)),
        );
        expect(
          tester.getSize(row).height,
          TRControlMetrics.heightOf(TRUiSize.md),
        );
        final standardStyle = tester.widget<MenuItemButton>(row).style!;
        expect(
          standardStyle.textStyle?.resolve({})?.fontSize,
          TRControlMetrics.fontSizeOf(TRUiSize.md),
        );
        expect(
          standardStyle.iconSize?.resolve({}),
          TRControlMetrics.iconSizeOf(TRUiSize.md),
        );
        expect(
          standardStyle.padding?.resolve({}),
          EdgeInsets.symmetric(
            horizontal: TRControlMetrics.inlinePaddingOf(TRUiSize.md),
          ),
        );

        density.value = TRUiDensity.comfortable;
        await tester.pumpAndSettle();

        expect(row, findsOneWidget, reason: 'an open layer must stay open');
        expect(
          tester.getSize(find.byType(TextButton).first),
          Size.square(TRControlMetrics.heightOf(TRUiSize.lg)),
        );
        expect(
          tester.getSize(row).height,
          TRControlMetrics.heightOf(TRUiSize.xl),
        );
        final comfortableStyle = tester.widget<MenuItemButton>(row).style!;
        expect(
          comfortableStyle.textStyle?.resolve({})?.fontSize,
          TRControlMetrics.fontSizeOf(TRUiSize.xl),
        );
        expect(
          comfortableStyle.iconSize?.resolve({}),
          TRControlMetrics.iconSizeOf(TRUiSize.xl),
        );
        expect(
          comfortableStyle.padding?.resolve({}),
          EdgeInsets.symmetric(
            horizontal: TRControlMetrics.inlinePaddingOf(TRUiSize.xl),
          ),
        );
      },
    );

    testWidgets('a nested standard scope keeps popup rows compact', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          TRUiDensityScope(
            density: TRUiDensity.comfortable,
            child: TRUiDensityScope(
              density: TRUiDensity.standard,
              child: TRMenu(
                trigger: const Text('Compact menu'),
                menuChildren: [
                  TRMenuItem(
                    onPressed: () {},
                    child: const Text('Compact row'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Compact menu'));
      await tester.pumpAndSettle();
      expect(
        tester
            .getSize(find.widgetWithText(MenuItemButton, 'Compact row'))
            .height,
        TRControlMetrics.heightOf(TRUiSize.md),
      );
    });

    testWidgets('comfortable density reaches nested submenu rows', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1200, 700));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        _app(
          TRUiDensityScope(
            density: TRUiDensity.comfortable,
            child: TRMenu(
              trigger: const Text('Localized commands'),
              menuChildren: [
                TRMenuSubmenu(
                  menuChildren: [
                    TRMenuItem(onPressed: () {}, child: const Text('새 세션 만들기')),
                    TRMenuItem(
                      onPressed: () {},
                      child: const Text('Create a new terminal'),
                    ),
                    TRMenuItem(onPressed: () {}, child: const Text('新しいセッション')),
                  ],
                  child: const Text('More'),
                ),
              ],
            ),
          ),
        ),
      );

      await tester.tap(find.text('Localized commands'));
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.widgetWithText(SubmenuButton, 'More')).height,
        TRControlMetrics.heightOf(TRUiSize.xl),
      );
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      for (final label in const [
        '새 세션 만들기',
        'Create a new terminal',
        '新しいセッション',
      ]) {
        final row = find.widgetWithText(MenuItemButton, label);
        expect(row, findsOneWidget);
        expect(
          tester.getSize(row).height,
          TRControlMetrics.heightOf(TRUiSize.xl),
        );
      }
    });

    testWidgets('popup rows grow for scaled text without losing their floor', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: TRUiDensityScope(
              density: TRUiDensity.comfortable,
              child: TRMenu(
                trigger: const Text('Scaled menu'),
                menuChildren: [
                  TRMenuItem(
                    onPressed: () {},
                    child: const Text('Create a new terminal'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Scaled menu'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        tester
            .getSize(
              find.widgetWithText(MenuItemButton, 'Create a new terminal'),
            )
            .height,
        greaterThanOrEqualTo(TRControlMetrics.heightOf(TRUiSize.xl)),
      );
    });

    testWidgets('publishes the icon trigger label on the widget', (
      tester,
    ) async {
      // A consumer identifies an icon control by the name it was given, the
      // way it already can through TRIconButton.label. Reaching into the
      // rendered semantics tree instead is a workaround for a private field.
      await tester.pumpWidget(
        _app(
          Column(
            children: [
              TRMenu.icon(
                icon: const Icon(Icons.add),
                label: 'New tab',
                menuChildren: [
                  TRMenuItem(onPressed: () {}, child: const Text('Session')),
                ],
              ),
              TRMenu(
                trigger: const Text('Actions'),
                menuChildren: [
                  TRMenuItem(onPressed: () {}, child: const Text('Duplicate')),
                ],
              ),
            ],
          ),
        ),
      );

      expect(
        find.byWidgetPredicate(
          (widget) => widget is TRMenu && widget.label == 'New tab',
        ),
        findsOneWidget,
      );
      // A text trigger names itself, so it carries no separate label.
      expect(
        tester.widget<TRMenu>(find.widgetWithText(TRMenu, 'Actions')).label,
        isNull,
      );
    });

    testWidgets('names an icon trigger and reports its expanded state', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _app(
          TRMenu.icon(
            icon: const Icon(Icons.add),
            label: 'New tab',
            menuChildren: [
              TRMenuItem(onPressed: () {}, child: const Text('Duplicate')),
            ],
          ),
        ),
      );

      expect(
        tester.getSemantics(_menuTriggerAnnotation),
        isSemantics(
          hasExpandedState: true,
          isButton: true,
          isEnabled: true,
          isExpanded: false,
          label: 'New tab',
        ),
      );

      await tester.tap(find.byType(TextButton));
      await tester.pumpAndSettle();

      expect(
        tester.getSemantics(_menuTriggerAnnotation),
        isSemantics(
          hasExpandedState: true,
          isButton: true,
          isEnabled: true,
          isExpanded: true,
          label: 'New tab',
        ),
      );
      handle.dispose();
    });

    testWidgets('opens its panel below the trigger', (tester) async {
      await tester.pumpWidget(
        _app(
          TRMenu(
            trigger: const Text('Actions'),
            menuChildren: [
              TRMenuItem(onPressed: () {}, child: const Text('Duplicate')),
            ],
          ),
        ),
      );
      final trigger = tester.getRect(find.byType(TextButton));

      await tester.tap(find.text('Actions'));
      await tester.pumpAndSettle();

      final panel = tester.getRect(_layerBoundary(TRLayerBoundaryKind.menu));
      expect(panel.top, trigger.bottom + TRGeneratedSpacing.xs);
      expect(panel.left, trigger.left);
    });

    testWidgets('opens, activates a command, and restores trigger focus', (
      tester,
    ) async {
      final triggerFocus = FocusNode();
      addTearDown(triggerFocus.dispose);
      var activations = 0;
      await tester.pumpWidget(
        _app(
          TRMenu(
            focusNode: triggerFocus,
            trigger: const Text('Actions'),
            menuChildren: [
              TRMenuItem(
                onPressed: () => activations += 1,
                child: const Text('Duplicate'),
              ),
            ],
          ),
        ),
      );

      await tester.tap(find.text('Actions'));
      await tester.pumpAndSettle();
      expect(find.text('Duplicate'), findsOneWidget);

      await tester.tap(find.text('Duplicate'));
      await tester.pumpAndSettle();
      expect(activations, 1);
      expect(find.text('Duplicate'), findsNothing);
      expect(triggerFocus.hasFocus, isTrue);
    });

    testWidgets('checkbox and radio settings remain open by default', (
      tester,
    ) async {
      var checked = false;
      var selected = 'comfortable';
      await tester.pumpWidget(
        _app(
          StatefulBuilder(
            builder: (context, setState) => TRMenu(
              trigger: const Text('View'),
              menuChildren: [
                TRMenuCheckboxItem(
                  value: checked,
                  onChanged: (value) => setState(() => checked = value!),
                  child: const Text('Show grid'),
                ),
                TRMenuRadioItem<String>(
                  value: 'compact',
                  groupValue: selected,
                  onChanged: (value) => setState(() => selected = value!),
                  child: const Text('Compact'),
                ),
              ],
            ),
          ),
        ),
      );

      await tester.tap(find.text('View'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Show grid'));
      await tester.pumpAndSettle();
      expect(checked, isTrue);
      expect(find.text('Compact'), findsOneWidget);

      await tester.tap(find.text('Compact'));
      await tester.pumpAndSettle();
      expect(selected, 'compact');
      expect(find.text('Show grid'), findsOneWidget);
    });

    testWidgets('supports keyboard opening, escape, and disabled items', (
      tester,
    ) async {
      final triggerFocus = FocusNode();
      addTearDown(triggerFocus.dispose);
      var disabledActivations = 0;
      await tester.pumpWidget(
        _app(
          TRMenu(
            focusNode: triggerFocus,
            trigger: const Text('Keyboard menu'),
            menuChildren: [
              TRMenuItem(onPressed: null, child: const Text('Unavailable')),
              TRMenuItem(
                onPressed: () => disabledActivations += 1,
                child: const Text('Available'),
              ),
            ],
          ),
        ),
      );

      triggerFocus.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('Unavailable'), findsOneWidget);
      await tester.tap(find.text('Unavailable'));
      expect(disabledActivations, 0);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Unavailable'), findsNothing);
      expect(triggerFocus.hasFocus, isTrue);
    });

    testWidgets('opens submenus in RTL', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 700));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        _app(
          Center(
            child: TRMenu(
              trigger: const Text('More'),
              menuChildren: [
                TRMenuSubmenu(
                  menuChildren: [
                    TRMenuItem(
                      onPressed: () {},
                      child: const Text('Nested command'),
                    ),
                  ],
                  child: const Text('Nested'),
                ),
              ],
            ),
          ),
          textDirection: TextDirection.rtl,
        ),
      );

      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nested'));
      await tester.pumpAndSettle();
      expect(find.text('Nested command'), findsOneWidget);
      final parentLayer = tester.getRect(
        find
            .ancestor(
              of: find.text('Nested'),
              matching: _layerBoundary(TRLayerBoundaryKind.menu),
            )
            .first,
      );
      final childLayer = tester.getRect(
        find
            .ancestor(
              of: find.text('Nested command'),
              matching: _layerBoundary(TRLayerBoundaryKind.menu),
            )
            .first,
      );
      expect(
        childLayer.right,
        closeTo(
          parentLayer.left +
              TRGeneratedSpacing.xs +
              TRGeneratedBorders.defaultWidth,
          0.01,
        ),
      );
    });

    testWidgets('reports open and outside-click close', (tester) async {
      var opens = 0;
      var closes = 0;
      await tester.pumpWidget(
        _app(
          Stack(
            fit: StackFit.expand,
            children: [
              Align(
                alignment: Alignment.topLeft,
                child: TRMenu(
                  onOpen: () => opens += 1,
                  onClose: () => closes += 1,
                  trigger: const Text('Tracked menu'),
                  menuChildren: [
                    TRMenuItem(onPressed: () {}, child: const Text('Command')),
                  ],
                ),
              ),
              const Positioned(bottom: 0, right: 0, child: Text('Outside')),
            ],
          ),
        ),
      );

      await tester.tap(find.text('Tracked menu'));
      await tester.pumpAndSettle();
      expect(opens, 1);
      await tester.tap(find.text('Outside'));
      await tester.pumpAndSettle();
      expect(closes, 1);
      expect(find.text('Command'), findsNothing);
    });

    testWidgets('matches form-sized layer geometry', (tester) async {
      await tester.pumpWidget(
        _app(
          TRMenu(
            trigger: const Text('View'),
            menuChildren: [
              const TRMenuGroupLabel(child: Text('Layout')),
              TRMenuCheckboxItem(
                value: true,
                onChanged: (_) {},
                child: const Text('Show grid'),
              ),
              TRMenuRadioItem<String>(
                value: 'compact',
                groupValue: 'compact',
                onChanged: (_) {},
                child: const Text('Compact'),
              ),
            ],
          ),
        ),
      );

      await tester.tap(find.text('View'));
      await tester.pumpAndSettle();
      expect(
        tester.getSize(_layerBoundary(TRLayerBoundaryKind.menu)),
        // Intrinsic group width; title, frame and two form rows.
        Size(184, 40 + 2 * TRControlMetrics.heightOf(TRUiSize.md)),
      );
    });
  });

  group('TRSelect', () {
    const items = [
      TRSelectItem(value: 'alpha', label: 'Alpha'),
      TRSelectItem(value: 'beta', label: 'Beta'),
      TRSelectItem(value: 'disabled', label: 'Disabled', enabled: false),
    ];

    testWidgets('keeps a controlled null until its parent updates', (
      tester,
    ) async {
      String? change;
      await tester.pumpWidget(
        _app(
          TRSelect<String>.controlled(
            items: items,
            value: null,
            placeholder: 'Choose one',
            onValueChange: (value) => change = value,
          ),
        ),
      );

      await tester.tap(_selectTriggers);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Beta').last);
      await tester.pumpAndSettle();
      expect(change, 'beta');
      expect(find.text('Choose one'), findsOneWidget);
    });

    testWidgets('renders and selects an explicit null-valued option', (
      tester,
    ) async {
      String? value;
      await tester.pumpWidget(
        _app(
          StatefulBuilder(
            builder: (context, setState) => TRSelect<String?>.controlled(
              items: const [
                TRSelectItem<String?>(value: null, label: 'System default'),
                TRSelectItem<String?>(value: 'en', label: 'English'),
              ],
              value: value,
              placeholder: 'Choose one',
              onValueChange: (next) => setState(() => value = next),
            ),
          ),
        ),
      );

      expect(find.text('System default'), findsOneWidget);
      expect(find.text('Choose one'), findsNothing);

      await tester.tap(_selectTriggers);
      await tester.pumpAndSettle();
      await tester.tap(find.text('English').last);
      await tester.pumpAndSettle();
      expect(value, 'en');

      await tester.tap(_selectTriggers);
      await tester.pumpAndSettle();
      await tester.tap(find.text('System default').last);
      await tester.pumpAndSettle();
      expect(value, isNull);
      expect(find.text('System default'), findsOneWidget);
    });

    testWidgets('accepts external controlled updates', (tester) async {
      String? value;
      await tester.pumpWidget(
        _app(
          StatefulBuilder(
            builder: (context, setState) => TRSelect<String>.controlled(
              items: items,
              value: value,
              onValueChange: (next) => setState(() => value = next),
            ),
          ),
        ),
      );

      await tester.tap(_selectTriggers);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Alpha').last);
      await tester.pumpAndSettle();
      expect(value, 'alpha');
      expect(find.text('Alpha'), findsOneWidget);
    });

    testWidgets('participates in validation, save, and reset', (tester) async {
      final formKey = GlobalKey<FormState>();
      String? saved;
      await tester.pumpWidget(
        _app(
          Form(
            key: formKey,
            child: TRSelectFormField<String>(
              items: items,
              initialValue: 'alpha',
              onSaved: (value) => saved = value,
              validator: (value) => value == 'beta' ? null : 'Choose Beta',
            ),
          ),
        ),
      );

      expect(formKey.currentState!.validate(), isFalse);
      await tester.pump();
      expect(find.text('Choose Beta'), findsOneWidget);
      await tester.tap(_selectTriggers);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Beta').last);
      await tester.pumpAndSettle();
      expect(formKey.currentState!.validate(), isTrue);
      formKey.currentState!.save();
      expect(saved, 'beta');

      formKey.currentState!.reset();
      await tester.pump();
      expect(find.text('Alpha'), findsOneWidget);
    });

    testWidgets('does not open when disabled or read-only', (tester) async {
      final disabledController = TRSelectController();
      final readOnlyController = TRSelectController();
      addTearDown(disabledController.dispose);
      addTearDown(readOnlyController.dispose);
      await tester.pumpWidget(
        _app(
          Column(
            children: [
              TRSelect<String>(
                items: items,
                enabled: false,
                controller: disabledController,
              ),
              TRSelect<String>(
                items: items,
                readOnly: true,
                controller: readOnlyController,
              ),
            ],
          ),
        ),
      );

      await tester.tap(_selectTriggers.first);
      await tester.pump();
      expect(disabledController.isOpen, isFalse);
      await tester.tap(_selectTriggers.last);
      await tester.pump();
      expect(readOnlyController.isOpen, isFalse);
    });

    testWidgets('supports keyboard selection and narrow viewports', (
      tester,
    ) async {
      final focusNode = FocusNode();
      addTearDown(focusNode.dispose);
      String? value;
      await tester.binding.setSurfaceSize(const Size(240, 360));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        _app(
          TRSelect<String>(
            items: items,
            focusNode: focusNode,
            width: 220,
            onValueChange: (next) => value = next,
          ),
          width: 240,
        ),
      );

      focusNode.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(value, 'alpha');
    });

    testWidgets('uses a 500ms prefix buffer for typeahead selection', (
      tester,
    ) async {
      final focusNode = FocusNode();
      addTearDown(focusNode.dispose);
      String? value;
      await tester.pumpWidget(
        _app(
          TRSelect<String>(
            items: items,
            focusNode: focusNode,
            onValueChange: (next) => value = next,
          ),
        ),
      );

      focusNode.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyB, character: 'b');
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(value, 'beta');
      expect(focusNode.hasFocus, isTrue);
    });

    testWidgets('matches trigger sizes and canonical popup geometry', (
      tester,
    ) async {
      final controller = TRSelectController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _app(
          Column(
            children: [
              for (final size in TRUiSize.values)
                TRSelect<String>.controlled(
                  items: const [
                    TRSelectItem(
                      value: 'stable',
                      label: 'Stable',
                      trailing: Icon(Icons.check, size: 16),
                    ),
                    TRSelectItem(value: 'beta', label: 'Beta'),
                  ],
                  value: 'stable',
                  controller: size == TRUiSize.md ? controller : null,
                  uiSize: size,
                  width: 320,
                ),
            ],
          ),
        ),
      );

      for (final size in TRUiSize.values) {
        expect(
          tester.getSize(_selectTriggers.at(size.index)),
          Size(320, TRControlMetrics.heightOf(size)),
        );
      }
      final triggerRect = tester.getRect(_selectTriggers.at(TRUiSize.md.index));
      controller.open();
      await tester.pumpAndSettle();
      expect(
        tester.getSize(_layerBoundary(TRLayerBoundaryKind.select)),
        // Row gap, padding and border plus two form options.
        Size(320, 22 + 2 * TRControlMetrics.heightOf(TRUiSize.md)),
      );
      final layerRect = tester.getRect(
        _layerBoundary(TRLayerBoundaryKind.select),
      );
      expect(layerRect.top - triggerRect.bottom, 4);
    });

    testWidgets('menu-surface options inherit comfortable density', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          const TRUiDensityScope(
            density: TRUiDensity.comfortable,
            child: TRSelect<String>(
              presentation: TRSelectPresentation.layer(),
              items: [
                TRSelectItem(
                  value: 'alpha',
                  label: 'Alpha',
                  leading: Icon(Icons.circle_outlined),
                ),
                TRSelectItem(value: 'beta', label: 'Beta'),
              ],
            ),
          ),
        ),
      );

      await tester.tap(_selectTriggers);
      await tester.pumpAndSettle();
      final option = find.widgetWithText(MenuItemButton, 'Alpha');
      expect(
        tester.getSize(option).height,
        TRControlMetrics.heightOf(TRUiSize.xl),
      );
      expect(
        tester
            .widget<MenuItemButton>(option)
            .style
            ?.textStyle
            ?.resolve({})
            ?.fontSize,
        TRControlMetrics.fontSizeOf(TRUiSize.xl),
      );
      final optionStyle = tester.widget<MenuItemButton>(option).style!;
      expect(
        optionStyle.iconSize?.resolve({}),
        TRControlMetrics.iconSizeOf(TRUiSize.xl),
      );
      expect(
        optionStyle.padding?.resolve({}),
        EdgeInsets.symmetric(
          horizontal: TRControlMetrics.inlinePaddingOf(TRUiSize.xl),
          vertical: TRControlMetrics.gapOf(TRUiSize.xl),
        ),
      );
    });

    testWidgets('flips above when the preferred bottom side has no room', (
      tester,
    ) async {
      final controller = TRSelectController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _app(
          Align(
            alignment: Alignment.bottomLeft,
            child: TRSelect<String>.controlled(
              items: const [
                TRSelectItem(value: 'alpha', label: 'Alpha'),
                TRSelectItem(value: 'beta', label: 'Beta'),
              ],
              value: 'alpha',
              controller: controller,
              width: 320,
            ),
          ),
        ),
      );

      final triggerRect = tester.getRect(_selectTriggers);
      controller.open();
      await tester.pumpAndSettle();
      final layerRect = tester.getRect(
        _layerBoundary(TRLayerBoundaryKind.select),
      );

      expect(triggerRect.top - layerRect.bottom, 4);
    });

    testWidgets(
      'reports opening and selection close with its internal controller',
      (tester) async {
        var opens = 0;
        var closes = 0;
        await tester.pumpWidget(
          _app(
            TRSelect<String>(
              items: items,
              onOpen: () => opens += 1,
              onClose: () => closes += 1,
            ),
          ),
        );

        await tester.tap(_selectTriggers);
        await tester.pumpAndSettle();
        expect(opens, 1);
        await tester.tap(find.text('Alpha').last);
        await tester.pumpAndSettle();
        expect(closes, 1);
      },
    );

    testWidgets('restores a form field value', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          restorationScopeId: 'app',
          theme: TinyrackTheme.light(),
          home: Scaffold(
            body: Form(
              child: TRSelectFormField<String>(
                restorationId: 'channel',
                initialValue: 'alpha',
                items: items,
              ),
            ),
          ),
        ),
      );

      await tester.tap(_selectTriggers);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Beta').last);
      await tester.pumpAndSettle();
      expect(find.text('Beta'), findsOneWidget);

      await tester.restartAndRestore();
      expect(find.text('Beta'), findsOneWidget);
    });
  });

  group('TRDialog', () {
    testWidgets('keeps scrollable form content above the software keyboard', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(400, 600));
      await tester.pumpWidget(
        MaterialApp(
          theme: TinyrackTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              size: const Size(400, 600),
              viewInsets: const EdgeInsets.only(bottom: 240),
            ),
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showTRDialog<void>(
                  context: context,
                  builder: (_) => TRDialog(
                    title: const Text('Keyboard form'),
                    content: Column(
                      children: const [
                        SizedBox(height: 400),
                        TRTextField(label: 'Last field'),
                      ],
                    ),
                    actions: const Text('Save action'),
                  ),
                ),
                child: const Text('Open keyboard form'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open keyboard form'));
      await tester.pumpAndSettle();

      final surface = find.descendant(
        of: find.byType(TRDialog),
        matching: find.byWidgetPredicate(
          (widget) => widget is Material && widget.type == MaterialType.card,
        ),
      );
      expect(tester.getRect(surface).bottom, lessThanOrEqualTo(360));
      expect(
        tester.getRect(find.text('Save action')).bottom,
        lessThanOrEqualTo(360),
      );
      await tester.showKeyboard(find.byType(TextField));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byType(TextField)).bottom,
        lessThanOrEqualTo(360),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('returns a typed result and restores focus', (tester) async {
      final triggerFocus = FocusNode();
      addTearDown(triggerFocus.dispose);
      Future<String?>? result;
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => TextButton(
              focusNode: triggerFocus,
              onPressed: () {
                result = showTRDialog<String>(
                  context: context,
                  builder: (dialogContext) => TRDialog(
                    title: const Text('Confirm deployment'),
                    content: const Text('This action is reversible.'),
                    actions: TextButton(
                      onPressed: () => Navigator.pop(dialogContext, 'confirm'),
                      child: const Text('Confirm'),
                    ),
                  ),
                );
              },
              child: const Text('Open dialog'),
            ),
          ),
        ),
      );

      triggerFocus.requestFocus();
      await tester.tap(find.text('Open dialog'));
      await tester.pumpAndSettle();
      expect(find.text('Confirm deployment'), findsOneWidget);
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(await result, 'confirm');
      expect(triggerFocus.hasFocus, isTrue);
    });

    testWidgets('honors a non-dismissible barrier and system back', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showTRDialog<void>(
                context: context,
                barrierDismissible: false,
                builder: (_) => const TRDialog(content: Text('Protected')),
              ),
              child: const Text('Open protected'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open protected'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();
      expect(find.text('Protected'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Protected'), findsNothing);
    });

    testWidgets('resolves logical start and end placement in RTL', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(800, 600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        _app(
          const TRDialog(
            placement: TRDialogPlacement.start,
            content: Text('Start'),
          ),
          textDirection: TextDirection.rtl,
        ),
      );

      final startSurface = find.descendant(
        of: find.byType(TRDialog),
        matching: find.byWidgetPredicate(
          (widget) => widget is Material && widget.type == MaterialType.card,
        ),
      );
      expect(tester.getCenter(startSurface).dx, greaterThan(400));
      await tester.pumpWidget(
        _app(
          const TRDialog(
            placement: TRDialogPlacement.end,
            content: Text('End'),
          ),
          textDirection: TextDirection.rtl,
        ),
      );
      final endSurface = find.descendant(
        of: find.byType(TRDialog),
        matching: find.byWidgetPredicate(
          (widget) => widget is Material && widget.type == MaterialType.card,
        ),
      );
      expect(tester.getCenter(endSurface).dx, lessThan(400));
    });

    testWidgets('supports nested menu and select layers', (tester) async {
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showTRDialog<void>(
                context: context,
                builder: (_) => TRDialog(
                  title: const Text('Layer settings'),
                  content: Column(
                    children: [
                      TRMenu(
                        trigger: const Text('Open nested menu'),
                        menuChildren: [
                          TRMenuItem(
                            onPressed: () {},
                            child: const Text('Nested item'),
                          ),
                        ],
                      ),
                      const TRSelect<String>(
                        items: [TRSelectItem(value: 'one', label: 'One')],
                      ),
                    ],
                  ),
                ),
              ),
              child: const Text('Open layers'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open layers'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open nested menu'));
      await tester.pumpAndSettle();
      expect(find.text('Nested item'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Layer settings'), findsOneWidget);
    });

    testWidgets('uses a closed focus loop', (tester) async {
      final first = FocusNode();
      final second = FocusNode();
      addTearDown(first.dispose);
      addTearDown(second.dispose);
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showTRDialog<void>(
                context: context,
                builder: (_) => TRDialog(
                  title: const Text('Focus loop'),
                  actions: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton(
                        focusNode: first,
                        onPressed: () {},
                        child: const Text('First'),
                      ),
                      TextButton(
                        focusNode: second,
                        onPressed: () {},
                        child: const Text('Second'),
                      ),
                    ],
                  ),
                ),
              ),
              child: const Text('Open focus loop'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open focus loop'));
      await tester.pumpAndSettle();
      first.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(second.hasFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(first.hasFocus, isTrue);
    });

    testWidgets('honors safe areas and reduced motion', (tester) async {
      addTearDown(tester.view.reset);
      tester.view.padding = FakeViewPadding(
        top: tester.view.devicePixelRatio * 40,
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: TinyrackTheme.light(),
          home: MediaQuery(
            data: const MediaQueryData(
              disableAnimations: true,
              size: Size(800, 600),
            ),
            child: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showTRDialog<void>(
                    context: context,
                    builder: (_) => const TRDialog(
                      placement: TRDialogPlacement.top,
                      content: Text('Safe dialog'),
                    ),
                  ),
                  child: const Text('Open safe dialog'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open safe dialog'));
      await tester.pump();
      expect(find.text('Safe dialog'), findsOneWidget);
      final route = ModalRoute.of(tester.element(find.text('Safe dialog')))!;
      expect(route.transitionDuration, Duration.zero);
      expect(
        tester
            .getTopLeft(
              find.descendant(
                of: find.byType(TRDialog),
                matching: find.byWidgetPredicate(
                  (widget) =>
                      widget is Material && widget.type == MaterialType.card,
                ),
              ),
            )
            .dy,
        greaterThanOrEqualTo(40),
      );
    });
  });

  testWidgets(
    'a select inside a popover delivers its choice and keeps it open',
    (tester) async {
      final controller = TRPopoverController();
      addTearDown(controller.dispose);
      String? chosen;
      await tester.pumpWidget(
        MaterialApp(
          theme: TinyrackTheme.light(),
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: TRPopover(
                controller: controller,
                trigger: const Text('Setup'),
                content: TRSelect<String>(
                  items: const [
                    TRSelectItem(value: 'a', label: 'Alpha'),
                    TRSelectItem(value: 'b', label: 'Beta'),
                  ],
                  defaultValue: 'a',
                  onValueChange: (value) => chosen = value,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Setup'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Alpha'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Beta'));
      await tester.pumpAndSettle();
      expect(chosen, 'b');
      expect(controller.isOpen, isTrue);

      // A tap outside every layer still dismisses the popover.
      await tester.tapAt(const Offset(780, 580));
      await tester.pumpAndSettle();
      expect(controller.isOpen, isFalse);
    },
  );
}
