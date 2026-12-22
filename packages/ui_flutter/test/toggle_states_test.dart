import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tinyrack_ui/tinyrack_ui.dart';

import 'support/geometry.dart';

void main() {
  for (final dark in [false, true]) {
    for (final density in TRUiDensity.values) {
      testWidgets('toggle group feedback and ring: dark=$dark $density', (
        t,
      ) async {
        final frame = GlobalKey();
        await t.pumpWidget(
          MaterialApp(
            theme: dark ? TinyrackTheme.dark() : TinyrackTheme.light(),
            home: Center(
              child: RepaintBoundary(
                key: frame,
                child: TRUiDensityScope(
                  density: density,
                  child: Directionality(
                    textDirection: dark ? TextDirection.rtl : TextDirection.ltr,
                    child: MediaQuery(
                      data: MediaQueryData(
                        textScaler: TextScaler.linear(dark ? 1.5 : 1),
                      ),
                      child: const TRToggleGroup(
                        value: ['b'],
                        children: [
                          TRToggle(value: 'a', child: Text('A')),
                          TRToggle(value: 'b', child: Text('B')),
                          TRToggle(value: 'c', child: Text('C')),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        final items = find.byType(TRToggle);
        final origin = t.getTopLeft(find.byKey(frame));
        final rects = [
          for (var i = 0; i < 3; i++) t.getRect(items.at(i)).shift(-origin),
        ]..sort((a, b) => a.left.compareTo(b.left));
        final [left, middle, right] = rects;
        expectEqualGaps([middle.left - left.right, right.left - middle.right]);

        // Sample the painted centerline away from the label and rounded corners.
        Future<List<int>> scan() async {
          final boundary = t.renderObject<RenderRepaintBoundary>(
            find.byKey(frame),
          );
          final image = boundary.toImageSync();
          final data = (await t.runAsync(() => image.toByteData()))!;
          final row = [
            for (var x = 0; x < image.width; x++)
              data.getUint32((middle.center.dy.floor() * image.width + x) * 4),
          ];
          image.dispose();
          return row;
        }

        Future<int> fill(Rect rect) async =>
            (await scan())[(rect.left + rect.width / 6).floor()];
        final selected = await fill(middle);
        final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer();
        Future<int> hover(Rect rect) async {
          await mouse.moveTo(origin + rect.center);
          await t.pumpAndSettle();
          return fill(rect);
        }

        final plainHover = await hover(left);
        final selectedHover = await hover(middle);
        await mouse.removePointer();
        await t.pumpAndSettle();
        Future<int> press(Rect rect) async {
          final touch = await t.startGesture(origin + rect.center);
          await t.pumpAndSettle();
          final color = await fill(rect);
          await touch.cancel();
          await t.pumpAndSettle();
          return color;
        }

        final plainDown = await press(left);
        final selectedDown = await press(middle);
        expect(await fill(middle), selected);
        await t.sendKeyEvent(LogicalKeyboardKey.tab);
        await t.pumpAndSettle();
        expect(selectedHover, isNot(plainHover));
        expect(selectedDown, isNot(plainDown));
        final row = await scan();
        final gaps = [
          row.sublist(left.right.round(), middle.left.round()),
          row.sublist(middle.right.round(), right.left.round()),
        ];

        final focus = t.element(items.first).tinyrackTheme.focus.toARGB32();
        final ring = (focus << 8 & 0xffffffff) | (focus >> 24);
        for (final gap in gaps) {
          expect(gap, contains(ring));
          expect(gap.first & 255, lessThan(128));
          expect(gap.last & 255, lessThan(128));
        }
        expect({selected, selectedHover, selectedDown}, hasLength(3));
      });
    }
  }
}
