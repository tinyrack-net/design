import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/src/internal/layer.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

import 'support/geometry.dart';

Widget _app(List<Widget> items, {TRUiDensity density = TRUiDensity.standard}) =>
    MaterialApp(
      theme: density == TRUiDensity.standard
          ? TinyrackTheme.light()
          : TinyrackTheme.dark(),
      builder: (context, child) => density == TRUiDensity.standard
          ? child!
          : Directionality(
              textDirection: TextDirection.rtl,
              child: MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(1.5)),
                child: child!,
              ),
            ),
      home: Scaffold(
        body: TRUiDensityScope(
          density: density,
          child: TRMenu(trigger: const Text('Open'), menuChildren: items),
        ),
      ),
    );

void main() {
  testWidgets('mixed checkbox exposes its state and cycles in place', (
    tester,
  ) async {
    bool? value;
    await tester.pumpWidget(
      _app([
        StatefulBuilder(
          builder: (context, update) => TRMenuCheckboxItem(
            tristate: true,
            value: value,
            onChanged: (next) => update(() => value = next),
            child: const Text('All'),
          ),
        ),
      ]),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    for (final state in <bool?>[null, false, true, null]) {
      expect(value, state);
      expect(
        tester.getSemantics(find.text('All')),
        isSemantics(
          hasCheckedState: true,
          label: 'All',
          hasTapAction: true,
          isCheckStateMixed: state == null,
          isChecked: state == true,
        ),
      );
      expect(
        find.byIcon(LucideIcons.minus),
        state == null ? findsOneWidget : findsNothing,
      );
      expect(
        find.byIcon(LucideIcons.check),
        state == true ? findsOneWidget : findsNothing,
      );
      await tester.tap(find.text('All'));
      await tester.pumpAndSettle();
    }
  });
  for (final density in TRUiDensity.values) {
    testWidgets('keyboard and hover preserve menu frame $density', (
      tester,
    ) async {
      final a = FocusNode();
      final b = FocusNode();
      addTearDown(a.dispose);
      addTearDown(b.dispose);
      await tester.pumpWidget(
        _app([
          TRMenuCheckboxItem(
            focusNode: a,
            value: true,
            onChanged: (_) {},
            child: const Text('One'),
          ),
          const TRMenuItem(onPressed: null, child: Text('Off')),
          TRMenuItem(focusNode: b, onPressed: () {}, child: const Text('Two')),
        ], density: density),
      );
      Future<void> key(LogicalKeyboardKey k) async {
        await tester.sendKeyEvent(k);
        await tester.pumpAndSettle();
      }

      await key(LogicalKeyboardKey.tab);
      await key(LogicalKeyboardKey.enter);
      final fills = find.descendant(
        of: find.byType(MenuItemButton),
        matching: find.byType(AnimatedContainer),
      );
      final colors = tester.element(find.text('One')).tinyrackTheme;
      void check(int? active, {bool pressed = false}) {
        expect(a.hasFocus, active == 0);
        expect(b.hasFocus, active == 2);
        final frame = tester.getRect(find.byType(TRLayerBoundary));
        final rows = [for (var i = 0; i < 3; i++) tester.getRect(fills.at(i))];
        for (var i = 0; i < 3; i++) {
          final fill =
              tester.widget<AnimatedContainer>(fills.at(i)).decoration
                  as BoxDecoration;
          expect(
            fill.color,
            i != active
                ? Colors.transparent
                : pressed
                ? colors.surfacePressed
                : colors.surfaceHover,
            reason: 'row $i, active $active',
          );
        }
        expectEqualGaps([
          rows.first.top - frame.top,
          frame.bottom - rows.last.bottom,
          for (final r in rows) ...[r.left - frame.left, frame.right - r.right],
        ]);
      }

      check(null);
      await key(LogicalKeyboardKey.arrowDown);
      check(0);
      await key(LogicalKeyboardKey.arrowDown);
      check(2);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer();
      await mouse.moveTo(tester.getCenter(find.text('One')));
      await tester.pumpAndSettle();
      check(0);
      await key(LogicalKeyboardKey.arrowDown);
      check(2);
      await mouse.moveTo(tester.getCenter(find.text('Two')));
      await tester.pumpAndSettle();
      await mouse.down(tester.getCenter(find.text('Two')));
      await tester.pumpAndSettle();
      check(2, pressed: true);
      await mouse.up();
      await tester.pumpAndSettle();
    });
  }
}
