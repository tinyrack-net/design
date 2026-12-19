import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

import '../../support/geometry.dart';

void main() {
  for (final size in TRUiSize.values) {
    testWidgets('wrapped $size actions retain their insets and hit target', (
      tester,
    ) async {
      var taps = 0;
      for (final direction in TextDirection.values) {
        for (final scale in [1.0, 2.0]) {
          for (final loading in [false, true]) {
            await tester.pumpWidget(
              MaterialApp(
                theme: TinyrackTheme.light(),
                home: Scaffold(
                  body: MediaQuery(
                    data: MediaQueryData(textScaler: TextScaler.linear(scale)),
                    child: Directionality(
                      textDirection: direction,
                      child: Column(
                        spacing: TRSpacing.small,
                        children: [
                          TRButton(
                            uiSize: size,
                            multiline: true,
                            onPressed: () {},
                            child: const Text('A'),
                          ),
                          SizedBox(
                            width: 240,
                            child: TRButton(
                              uiSize: size,
                              multiline: true,
                              loading: loading,
                              appearance: TRAppearance.outline,
                              leading: const Icon(Icons.add),
                              onPressed: () => taps++,
                              child: const Text(
                                'Use the project configuration',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
            await tester.pump(const Duration(milliseconds: 250));
            final surfaces = find.byType(TRButton);
            final first = tester.getRect(surfaces.first);
            final second = tester.getRect(surfaces.last);
            final short = tester.getRect(find.text('A'));
            final long = tester.getRect(
              find.text('Use the project configuration'),
            );
            expectNoSurfaceOverlap([first, second]);
            expectVerticallyCentered(second, long);
            expectEqualGaps([
              short.top - first.top,
              long.top - second.top,
              second.bottom - long.bottom,
            ]);
            if (scale == 1) {
              expect(first.height, TRControlMetrics.heightOf(size));
            }
            expect(long.height, greaterThan(short.height));
            final before = taps;
            await tester.tapAt(Offset(second.center.dx, long.bottom - 1));
            await tester.pump(const Duration(milliseconds: 250));
            expect(taps, before + (loading ? 0 : 1));
          }
        }
      }
    });
  }
}
