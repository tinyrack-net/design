import 'dart:ui';
import 'package:flutter/gestures.dart' show PointerScrollEvent;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

import '../../support/geometry.dart';

Widget _app(
  Widget child, {
  Brightness brightness = Brightness.light,
  bool disableAnimations = true,
  TextDirection textDirection = TextDirection.ltr,
  TextScaler textScaler = TextScaler.noScaling,
  double width = 640,
}) => MaterialApp(
  theme: TinyrackTheme.light(),
  darkTheme: TinyrackTheme.dark(),
  themeMode: brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
  home: MediaQuery(
    data: MediaQueryData(
      disableAnimations: disableAnimations,
      textScaler: textScaler,
    ),
    child: Directionality(
      textDirection: textDirection,
      child: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: width, child: child),
        ),
      ),
    ),
  ),
);

List<TRTabsTab> _tabs({
  bool closable = true,
  bool disabled = false,
  VoidCallback? onClose,
}) => <TRTabsTab>[
  TRTabsTab(
    value: 'overview',
    label: 'Overview',
    leading: const Icon(Icons.circle),
    onClose: closable ? (onClose ?? () {}) : null,
    closeLabel: closable ? 'Close Overview' : null,
  ),
  TRTabsTab(
    value: 'metrics',
    label: 'Metrics',
    disabled: disabled,
    onClose: closable ? (onClose ?? () {}) : null,
    closeLabel: closable ? 'Close Metrics' : null,
  ),
];

Finder _indicator(String value) =>
    find.byKey(ValueKey<String>('tr-tabs-indicator-$value'));

Finder _tabHoverSurface(String value) => find.descendant(
  of: find.byKey(ValueKey<String>('tr-tabs-tab-$value')),
  matching: find.byType(AnimatedContainer),
);

void main() {
  group('TRTabs.pills', () {
    const choices = [
      TRTabsTab(value: 'a', label: 'All'),
      TRTabsTab(value: 'b', label: 'Projects'),
      TRTabsTab(value: 'c', label: 'Notes'),
    ];
    testWidgets('mouse wheel reveals more categories without Shift', (t) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await t.pumpWidget(
        _app(
          TRTabs.pills(tabs: choices, scrollController: controller),
          width: 130,
        ),
      );
      await t.pumpAndSettle();
      await t.sendEventToBinding(
        PointerScrollEvent(
          position: t.getCenter(_tabHoverSurface('a')),
          scrollDelta: const Offset(0, 40),
        ),
      );
      await t.pumpAndSettle();
      expect(controller.offset, greaterThan(0));
    });
    for (final dir in TextDirection.values) {
      for (final size in TRUiSize.values) {
        testWidgets(
          'content width, even gaps and stable selection $dir $size',
          (t) async {
            await t.pumpWidget(
              _app(
                TRTabs.pills(uiSize: size, tabs: choices),
                textDirection: dir,
                textScaler: const TextScaler.linear(1.2),
              ),
            );
            await t.pumpAndSettle();
            Rect box(String id) => t.getRect(_tabHoverSurface(id));
            final rects = [for (final tab in choices) box(tab.value)];
            expect(rects.first.width, lessThan(rects[1].width));
            for (final (i, tab) in choices.indexed) {
              final bounds = rects[i];
              final label = t.getRect(find.text(tab.label));
              expect(bounds.height, TRControlMetrics.heightOf(size));
              expectVerticallyCentered(bounds, label);
              expectEqualGaps([
                label.left - bounds.left,
                bounds.right - label.right,
              ]);
            }
            final ordered = rects.toList()
              ..sort((a, b) => a.left.compareTo(b.left));
            expectEqualGaps([
              ordered[1].left - ordered[0].right,
              ordered[2].left - ordered[1].right,
            ]);
            final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
            addTearDown(mouse.removePointer);
            await mouse.addPointer(location: rects[1].center);
            await t.pumpAndSettle();
            expect(box('b'), rects[1]);
            final gesture = await t.startGesture(rects[1].center);
            await t.pump();
            expect(box('b'), rects[1]);
            await gesture.up();
            await t.pumpAndSettle();
            expect([for (final tab in choices) box(tab.value)], rects);
            expect(
              t.getSemantics(_tabHoverSurface('b')).flagsCollection.isSelected,
              Tristate.isTrue,
            );
            expect(find.byKey(const ValueKey('tr-tabs-rule')), findsNothing);
          },
        );
      }
      testWidgets(
        'controlled changes reveal offscreen pills and keyboard focus $dir',
        (t) async {
          final reported = <String>[];
          Widget build(String value) => _app(
            TRTabs.pills(
              value: value,
              onValueChange: reported.add,
              tabs: choices,
            ),
            textDirection: dir,
            width: 130,
            brightness: Brightness.dark,
          );
          await t.pumpWidget(build('a'));
          await t.pumpAndSettle();
          await t.pumpWidget(build('c'));
          await t.pumpAndSettle();
          final strip = t.getRect(find.byType(TRTabs));
          void visible(String id) {
            final bounds = t.getRect(_tabHoverSurface(id));
            expect(bounds.left, greaterThanOrEqualTo(strip.left - .01));
            expect(bounds.right, lessThanOrEqualTo(strip.right + .01));
          }

          visible('c');
          Focus.of(t.element(_tabHoverSurface('a'))).requestFocus();
          await t.pumpAndSettle();
          visible('a');
          await t.sendKeyEvent(LogicalKeyboardKey.enter);
          await t.pumpAndSettle();
          expect(reported, ['a']);
        },
      );
    }
  });
  for (final dir in TextDirection.values) {
    for (final pill in [false, true]) {
      testWidgets('Close glyph meets the label inset $dir pill=$pill', (
        t,
      ) async {
        final tabs = _tabs();
        await t.pumpWidget(
          _app(
            pill ? TRTabs.pills(tabs: tabs) : TRTabs(tabs: tabs),
            textDirection: dir,
            textScaler: const TextScaler.linear(1.2),
          ),
        );
        await t.pumpAndSettle();
        final frame = t.getRect(
          find.byKey(const ValueKey('tr-tabs-tab-overview')),
        );
        final start = t.getRect(find.byIcon(Icons.circle));
        final close = find.byKey(const ValueKey('tr-tabs-close-overview'));
        final glyph = t.getRect(
          find.descendant(of: close, matching: find.byType(Icon)),
        );
        final rule = pill
            ? 0.0
            : t.getSize(find.byKey(const ValueKey('tr-tabs-rule'))).height;
        expectEqualGaps(
          dir == TextDirection.ltr
              ? [start.left - frame.left, frame.right - rule - glyph.right]
              : [frame.right - start.right, glyph.left - frame.left - rule],
        );
        expectVerticallyCentered(t.getRect(close), glyph);
      });
    }
  }
  group('TRTabs layout', () {
    testWidgets('fills its strip and divides the available width', (
      tester,
    ) async {
      await tester.pumpWidget(_app(TRTabs(tabs: _tabs())));

      expect(
        tester.widget<TRTabs>(find.byType(TRTabs)).tabWidth,
        TRTabsWidth.fill,
      );
      final rule = tester.getSize(
        find.byKey(const ValueKey<String>('tr-tabs-rule')),
      );
      expect(
        tester.getSize(find.byType(TRTabs)).height,
        TRControlMetrics.heightOf(TRUiSize.md) + rule.height,
      );

      final tab = find.byKey(const ValueKey<String>('tr-tabs-tab-overview'));
      final origin = tester.getTopLeft(find.byType(TRTabs));
      final offset = tester.getTopLeft(tab).translate(-origin.dx, -origin.dy);
      expect(offset, Offset.zero);
      expect(
        tester.getSize(tab).height,
        TRControlMetrics.heightOf(TRUiSize.md) + TRControlMetrics.borderWidth,
      );
      expect(tester.getSize(tab).width, 320);
      expect(
        tester
            .getSize(
              find.byKey(const ValueKey<String>('tr-tabs-indicator-overview')),
            )
            .height,
        greaterThan(rule.height),
      );
    });

    testWidgets('fixed tabs use measureSm without filling the strip', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(TRTabs(tabWidth: TRTabsWidth.fixed, tabs: _tabs(closable: false))),
      );

      final tabs = tester.widget<TRTabs>(find.byType(TRTabs));
      expect(tabs.tabWidth, TRTabsWidth.fixed);
      expect(
        tester
            .getSize(find.byKey(const ValueKey<String>('tr-tabs-tab-overview')))
            .width,
        TRMeasurements.measureSm,
      );
      expect(
        tester
            .getSize(find.byKey(const ValueKey<String>('tr-tabs-tab-metrics')))
            .width,
        TRMeasurements.measureSm,
      );
      expect(tester.getSize(find.byType(TRTabs)).width, 640);
    });

    testWidgets(
      'fixed tabs scroll when their measure widths exceed the strip',
      (tester) async {
        await tester.pumpWidget(
          _app(
            TRTabs(
              tabWidth: TRTabsWidth.fixed,
              tabs: <TRTabsTab>[
                for (var index = 0; index < 12; index++)
                  TRTabsTab(value: 'tab-$index', label: 'Tab $index'),
              ],
            ),
            width: 320,
          ),
        );

        expect(tester.takeException(), isNull);
        expect(
          tester
              .getSize(find.byKey(const ValueKey<String>('tr-tabs-tab-tab-0')))
              .width,
          TRMeasurements.measureSm,
        );
        await tester.drag(find.byType(TRTabs), const Offset(-400, 0));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    for (final brightness in Brightness.values) {
      testWidgets('hover surface covers the rule seam in $brightness mode', (
        tester,
      ) async {
        await tester.pumpWidget(
          _app(
            TRTabs(tabWidth: TRTabsWidth.fixed, tabs: _tabs(closable: false)),
            brightness: brightness,
          ),
        );

        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        addTearDown(mouse.removePointer);
        await mouse.addPointer(location: Offset.zero);
        await mouse.moveTo(
          tester.getCenter(
            find.byKey(const ValueKey<String>('tr-tabs-tab-overview')),
          ),
        );
        await tester.pump();

        final theme = Theme.of(
          tester.element(find.byType(TRTabs)),
        ).extension<TinyrackThemeData>()!;
        final hoverSurface = _tabHoverSurface('overview');
        expect(
          tester.widget<AnimatedContainer>(hoverSurface).decoration,
          isA<BoxDecoration>().having(
            (decoration) => decoration.color,
            'color',
            theme.surfaceHover,
          ),
        );
        expect(
          tester.getSize(hoverSurface).height,
          TRControlMetrics.heightOf(TRUiSize.md) + TRControlMetrics.borderWidth,
        );
      });
    }

    testWidgets('closes the strip with a hairline rule', (tester) async {
      await tester.pumpWidget(_app(TRTabs(tabs: _tabs())));

      final theme = Theme.of(
        tester.element(find.byType(TRTabs)),
      ).extension<TinyrackThemeData>()!;
      final rule = tester.widget<ColoredBox>(
        find.byKey(const ValueKey<String>('tr-tabs-rule')),
      );
      expect(rule.color, theme.border);
    });

    testWidgets('keeps the rule in the dark palette', (tester) async {
      await tester.pumpWidget(
        _app(TRTabs(tabs: _tabs()), brightness: Brightness.dark),
      );

      final theme = Theme.of(
        tester.element(find.byType(TRTabs)),
      ).extension<TinyrackThemeData>()!;
      final rule = tester.widget<ColoredBox>(
        find.byKey(const ValueKey<String>('tr-tabs-rule')),
      );
      expect(rule.color, theme.border);
    });

    testWidgets('fills from the leading edge under right-to-left text', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(TRTabs(tabs: _tabs()), textDirection: TextDirection.rtl),
      );

      final strip = find.byType(TRTabs);
      final tab = find.byKey(const ValueKey<String>('tr-tabs-tab-overview'));
      expect(tester.getTopRight(strip).dx - tester.getTopRight(tab).dx, 0);
    });

    testWidgets('holds its height when text scales up', (tester) async {
      await tester.pumpWidget(
        _app(TRTabs(tabs: _tabs()), textScaler: const TextScaler.linear(2)),
      );

      expect(tester.takeException(), isNull);
      expect(
        tester
            .getSize(find.byKey(const ValueKey<String>('tr-tabs-tab-overview')))
            .height,
        TRControlMetrics.heightOf(TRUiSize.md) + TRControlMetrics.borderWidth,
      );
    });

    testWidgets('scrolls rather than overflowing a crowded strip', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          TRTabs(
            tabs: <TRTabsTab>[
              for (var index = 0; index < 12; index++)
                TRTabsTab(value: 'tab-$index', label: 'Tab $index'),
            ],
          ),
          width: 320,
        ),
      );

      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(TRTabs), const Offset(-400, 0));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('seats leading and action slots at the strip edges', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          TRTabs(
            tabs: _tabs(),
            leading: const Icon(
              Icons.arrow_back,
              key: ValueKey<String>('back'),
            ),
            actions: const <Widget>[
              Icon(Icons.add, key: ValueKey<String>('add')),
            ],
          ),
        ),
      );

      final origin = tester.getTopLeft(find.byType(TRTabs));
      expect(
        tester.getTopLeft(find.byKey(const ValueKey<String>('back'))).dx -
            origin.dx,
        0,
      );
      expect(
        tester.getTopRight(find.byType(TRTabs)).dx -
            tester.getTopRight(find.byKey(const ValueKey<String>('add'))).dx,
        0,
      );
    });
  });

  group('TRTabs behavior', () {
    testWidgets('composes an optional panel with every strip capability', (
      tester,
    ) async {
      final closed = <String>[];
      await tester.pumpWidget(
        _app(
          TRTabs(
            tabs: _tabs(onClose: () => closed.add('closed')),
            leading: const Icon(
              Icons.arrow_back,
              key: ValueKey<String>('back'),
            ),
            actions: const <Widget>[
              Icon(Icons.add, key: ValueKey<String>('add')),
            ],
            dragConfiguration: TRTabsDragConfiguration(
              groupId: 'panels',
              onDrop: (_) {},
            ),
            panelBuilder: (value) => Text('Panel: $value'),
          ),
        ),
      );

      expect(find.text('Panel: overview'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('back')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('add')), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('tr-tabs-close-overview')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('tr-tabs-tab-metrics')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Panel: metrics'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('tr-tabs-close-metrics')),
      );
      await tester.pumpAndSettle();
      expect(closed, <String>['closed']);
    });

    testWidgets('uses the expanded tab extent for same-strip insertion', (
      tester,
    ) async {
      final drops = <TRTabDropDetails>[];
      await tester.pumpWidget(
        _app(
          TRTabs(
            tabs: _tabs(closable: false),
            dragConfiguration: TRTabsDragConfiguration(
              groupId: 'same',
              onDrop: drops.add,
            ),
          ),
        ),
      );

      final first = find.byKey(const ValueKey<String>('tr-tabs-tab-overview'));
      await tester.dragFrom(tester.getCenter(first), const Offset(340, 0));
      await tester.pumpAndSettle();

      expect(drops, hasLength(1));
      expect(drops.single.sourceGroupId, 'same');
      expect(drops.single.targetGroupId, 'same');
      expect(drops.single.targetIndex, 1);
    });

    testWidgets('moves a tab to a target strip insertion index', (
      tester,
    ) async {
      final drops = <TRTabDropDetails>[];
      await tester.pumpWidget(
        _app(
          Row(
            children: <Widget>[
              Expanded(
                child: TRTabs(
                  tabs: _tabs(closable: false),
                  dragConfiguration: TRTabsDragConfiguration(
                    groupId: 'left',
                    onDrop: drops.add,
                  ),
                ),
              ),
              Expanded(
                child: TRTabs(
                  tabs: const <TRTabsTab>[
                    TRTabsTab(value: 'target', label: 'Target'),
                  ],
                  dragConfiguration: TRTabsDragConfiguration(
                    groupId: 'right',
                    onDrop: drops.add,
                  ),
                ),
              ),
            ],
          ),
        ),
      );

      await tester.dragFrom(
        tester.getCenter(
          find.byKey(const ValueKey<String>('tr-tabs-tab-overview')),
        ),
        tester.getCenter(
              find.byKey(const ValueKey<String>('tr-tabs-tab-target')),
            ) -
            tester.getCenter(
              find.byKey(const ValueKey<String>('tr-tabs-tab-overview')),
            ),
      );
      await tester.pumpAndSettle();

      expect(drops, hasLength(1));
      expect(drops.single.value, 'overview');
      expect(drops.single.sourceGroupId, 'left');
      expect(drops.single.targetGroupId, 'right');
      expect(drops.single.targetIndex, 0);
    });

    testWidgets('reports the tapped tab without owning a panel', (
      tester,
    ) async {
      final selected = <String>[];
      await tester.pumpWidget(
        _app(TRTabs(tabs: _tabs(), onValueChange: selected.add)),
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('tr-tabs-tab-metrics')),
      );
      await tester.pumpAndSettle();

      expect(selected, <String>['metrics']);
    });

    testWidgets('selects a draggable tab despite pointer drift', (
      tester,
    ) async {
      final selected = <String>[];
      await tester.pumpWidget(
        _app(
          TRTabs(
            tabs: _tabs(closable: false),
            onValueChange: selected.add,
            dragConfiguration: TRTabsDragConfiguration(
              groupId: 'panes',
              onDrop: (_) {},
            ),
          ),
        ),
      );

      final gesture = await tester.startGesture(
        tester.getCenter(
          find.byKey(const ValueKey<String>('tr-tabs-tab-metrics')),
        ),
        kind: PointerDeviceKind.mouse,
      );
      await gesture.moveBy(Offset(TRMeasurements.dragStartDistance / 2, 0));
      await gesture.up();
      await tester.pumpAndSettle();

      expect(selected, <String>['metrics']);
    });

    testWidgets('drags a tab once the pointer passes the start distance', (
      tester,
    ) async {
      final drops = <TRTabDropDetails>[];
      final selected = <String>[];
      await tester.pumpWidget(
        _app(
          TRTabs(
            tabs: _tabs(closable: false),
            onValueChange: selected.add,
            dragConfiguration: TRTabsDragConfiguration(
              groupId: 'panes',
              onDrop: drops.add,
            ),
          ),
        ),
      );

      final gesture = await tester.startGesture(
        tester.getCenter(
          find.byKey(const ValueKey<String>('tr-tabs-tab-overview')),
        ),
        kind: PointerDeviceKind.mouse,
      );
      await gesture.moveBy(const Offset(340, 0));
      await gesture.up();
      await tester.pumpAndSettle();

      expect(selected, isEmpty);
      expect(drops, hasLength(1));
      expect(drops.single.targetIndex, 1);
    });

    testWidgets('selects from the padded edges of a tab', (tester) async {
      final selected = <String>[];
      await tester.pumpWidget(
        _app(
          TRTabs(
            tabs: _tabs(closable: false),
            onValueChange: selected.add,
            dragConfiguration: TRTabsDragConfiguration(
              groupId: 'panes',
              onDrop: (_) {},
            ),
          ),
        ),
      );

      final rect = tester.getRect(
        find.byKey(const ValueKey<String>('tr-tabs-tab-metrics')),
      );
      await tester.tapAt(Offset(rect.left + 1, rect.center.dy));
      await tester.pumpAndSettle();
      await tester.tapAt(Offset(rect.center.dx, rect.top + 1));
      await tester.pumpAndSettle();

      expect(selected, <String>['metrics', 'metrics']);
    });

    testWidgets('closes a tab without selecting it', (tester) async {
      final closed = <String>[];
      final selected = <String>[];
      await tester.pumpWidget(
        _app(
          TRTabs(
            tabs: <TRTabsTab>[
              TRTabsTab(
                value: 'overview',
                label: 'Overview',
                onClose: () => closed.add('overview'),
                closeLabel: 'Close Overview',
              ),
            ],
            onValueChange: selected.add,
          ),
        ),
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('tr-tabs-close-overview')),
      );
      await tester.pumpAndSettle();

      expect(closed, <String>['overview']);
      expect(selected, isEmpty);
    });

    testWidgets('omits the close control when a tab cannot close', (
      tester,
    ) async {
      await tester.pumpWidget(_app(TRTabs(tabs: _tabs(closable: false))));

      expect(
        find.byKey(const ValueKey<String>('tr-tabs-close-overview')),
        findsNothing,
      );
    });

    testWidgets('activates on Enter and on Space release', (tester) async {
      final selected = <String>[];
      await tester.pumpWidget(
        _app(TRTabs(tabs: _tabs(), onValueChange: selected.add)),
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(selected, <String>['overview']);

      selected.clear();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(selected, isEmpty);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(selected, <String>['overview']);
    });

    testWidgets('ignores a disabled tab', (tester) async {
      final selected = <String>[];
      await tester.pumpWidget(
        _app(TRTabs(tabs: _tabs(disabled: true), onValueChange: selected.add)),
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('tr-tabs-tab-metrics')),
      );
      await tester.pumpAndSettle();

      expect(selected, isEmpty);
    });

    testWidgets('keeps a controlled value fixed', (tester) async {
      await tester.pumpWidget(_app(TRTabs(tabs: _tabs(), value: 'overview')));

      await tester.tap(
        find.byKey(const ValueKey<String>('tr-tabs-tab-metrics')),
      );
      await tester.pumpAndSettle();

      expect(_indicator('overview'), findsOneWidget);
      expect(_indicator('metrics'), findsNothing);
    });

    testWidgets('tracks an uncontrolled default', (tester) async {
      await tester.pumpWidget(
        _app(TRTabs(tabs: _tabs(), defaultValue: 'metrics')),
      );

      expect(_indicator('metrics'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('tr-tabs-tab-overview')),
      );
      await tester.pumpAndSettle();

      expect(_indicator('overview'), findsOneWidget);
      expect(_indicator('metrics'), findsNothing);
    });

    testWidgets('names the close control for assistive technology', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(_app(TRTabs(tabs: _tabs())));

      expect(find.bySemanticsLabel('Close Overview'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('offers the tab itself as an activatable button', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        _app(
          TRTabs(
            tabs: _tabs(),
            dragConfiguration: TRTabsDragConfiguration(
              groupId: 'panes',
              onDrop: (_) {},
            ),
          ),
        ),
      );

      expect(
        tester.getSemantics(
          find.byKey(const ValueKey<String>('tr-tabs-tab-metrics')),
        ),
        matchesSemantics(
          label: 'Metrics',
          isButton: true,
          isEnabled: true,
          hasEnabledState: true,
          hasSelectedState: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      semantics.dispose();
    });

    testWidgets('labels the strip when a caller names it', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        _app(TRTabs(tabs: _tabs(), semanticLabel: 'Open sessions')),
      );

      expect(find.bySemanticsLabel('Open sessions'), findsOneWidget);
      semantics.dispose();
    });
  });
}
