import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

void main() {
  for (final theme in [TinyrackTheme.light(), TinyrackTheme.dark()]) {
    // Fields keep a deliberately quiet frame and are not covered here.
    for (final control in const [TRCheckbox(), TRRadio(value: 'a')]) {
      testWidgets(
        '${theme.brightness} ${control.runtimeType} boundary contrasts with both surfaces',
        (tester) async {
          final key = GlobalKey();
          await tester.pumpWidget(
            MaterialApp(
              theme: theme,
              home: Scaffold(
                body: Center(
                  child: RepaintBoundary(
                    key: key,
                    child: ColoredBox(
                      color: theme.scaffoldBackgroundColor,
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: SizedBox(
                          width: 200,
                          child: Center(child: control),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final frame = find.descendant(
            of: find.byWidget(control),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is AnimatedContainer &&
                  [
                    w.decoration,
                    w.foregroundDecoration,
                  ].whereType<BoxDecoration>().any((d) => d.border != null),
            ),
          );
          final edge =
              tester.getRect(frame).centerLeft -
              tester.getTopLeft(find.byKey(key));
          final boundary = tester.renderObject<RenderRepaintBoundary>(
            find.byKey(key),
          );
          // Sample the centerline away from rounded corners and antialiasing.
          const scale = 4.0;
          final image = boundary.toImageSync(pixelRatio: scale);
          final bytes = (await tester.runAsync(
            () => image.toByteData(format: ui.ImageByteFormat.rawRgba),
          ))!;
          addTearDown(image.dispose);
          double luminance(double dx) {
            final i =
                ((edge.dy * scale).round() * image.width +
                    ((edge.dx + dx) * scale).round()) *
                4;
            return Color.fromARGB(
              255,
              bytes.getUint8(i),
              bytes.getUint8(i + 1),
              bytes.getUint8(i + 2),
            ).computeLuminance();
          }

          final border = luminance(.5);
          for (final surface in [luminance(-2), luminance(3)]) {
            final ratio = (border + .05) / (surface + .05);
            expect(ratio < 1 ? 1 / ratio : ratio, greaterThanOrEqualTo(3));
          }
        },
      );
    }
  }
}
