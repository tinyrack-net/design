import 'dart:ui' as ui;

import 'package:flutter/rendering.dart'
    show RenderRepaintBoundary, RenderAnimatedOpacity;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

import 'support/geometry.dart';

void main() {
  for (final brightness in Brightness.values) {
    for (final direction in TextDirection.values) {
      testWidgets('fieldset surface $brightness $direction', (tester) async {
        final theme = brightness == Brightness.light
            ? TinyrackTheme.light()
            : TinyrackTheme.dark();
        final surface = theme.extension<TinyrackThemeData>()!.surface;
        const backdrop = Color(0xffff00ff);
        final boundaryKey = GlobalKey();
        const rows = [Text('Email'), Text('SMS')];
        Future<void> pump({required bool filled, bool disabled = false}) async {
          await tester.pumpWidget(
            Theme(
              data: theme,
              child: MediaQuery(
                data: MediaQueryData(
                  disableAnimations: true,
                  textScaler: TextScaler.linear(
                    direction == TextDirection.rtl ? 1.5 : 1,
                  ),
                ),
                child: Directionality(
                  textDirection: direction,
                  child: Center(
                    child: SizedBox(
                      width: 300,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        spacing: TRSpacing.large,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text('Before'),
                          RepaintBoundary(
                            key: boundaryKey,
                            child: ColoredBox(
                              color: backdrop,
                              child: filled
                                  ? TRFieldset.filled(
                                      disabled: disabled,
                                      children: rows,
                                    )
                                  : const TRFieldset(children: rows),
                            ),
                          ),
                          const Text('After'),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        final panel = find.byType(TRFieldset);
        Future<void> checkPixels(Color center) async {
          final boundary = tester.renderObject<RenderRepaintBoundary>(
            find.byKey(boundaryKey),
          );
          await tester.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: 4);
            final w = image.width, h = image.height;
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.rawRgba,
            );
            image.dispose();
            Color pixel(int x, int y) {
              final offset = (y * w + x) * 4;
              return Color.fromARGB(
                bytes!.getUint8(offset + 3),
                bytes.getUint8(offset),
                bytes.getUint8(offset + 1),
                bytes.getUint8(offset + 2),
              );
            }

            for (final x in [0, w - 1]) {
              for (final y in [0, h - 1]) {
                expect(pixel(x, y), backdrop);
              }
            }
            expect(pixel(w ~/ 2, h ~/ 2), center);
            expect(pixel(5, h ~/ 2), center);
            final border = pixel(0, h ~/ 2);
            expect(border, isNot(backdrop));
            expect(border, isNot(surface));
            expect(pixel(12, 12), border);
          });
        }

        await pump(filled: false);
        final frame = tester.getRect(panel);
        await checkPixels(backdrop);
        await pump(filled: true);
        await checkPixels(surface);
        expect(tester.getRect(panel), frame);
        Rect rect(String text) => tester.getRect(find.text(text));
        expectEqualGaps([
          frame.top - rect('Before').bottom,
          rect('After').top - frame.bottom,
        ]);
        expectEqualGaps([
          rect('Email').left - frame.left,
          frame.right - rect('SMS').right,
          frame.bottom - rect('SMS').bottom,
        ]);
        expectNoSurfaceOverlap([rect('Email'), rect('SMS')]);
        await pump(filled: true, disabled: true);
        final opacity = tester.renderObject<RenderAnimatedOpacity>(
          find.descendant(of: panel, matching: find.byType(FadeTransition)),
        );
        expect(opacity.opacity.value, lessThan(1));
        await pump(filled: true);
        expect(opacity.opacity.value, 1);
      });
    }
  }
}
