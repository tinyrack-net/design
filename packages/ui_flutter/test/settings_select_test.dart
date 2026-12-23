import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';
import 'support/geometry.dart';

void main() {
  for (final direction in TextDirection.values) {
    for (final density in TRUiDensity.values) {
      testWidgets(
        'settings select support follows row insets: $direction $density',
        (t) async {
          for (final error in [false, true]) {
            await t.pumpWidget(
              MaterialApp(
                theme: TinyrackTheme.light(),
                home: Scaffold(
                  body: Directionality(
                    textDirection: direction,
                    child: MediaQuery(
                      data: MediaQueryData(
                        textScaler: TextScaler.linear(error ? 1.4 : 1),
                      ),
                      child: TRUiDensityScope(
                        density: density,
                        child: SizedBox(
                          width: 320,
                          child: TRSettingsForm(
                            children: [
                              TRSelect<int>.controlled(
                                label: 'Retention',
                                value: 1,
                                items: const [
                                  TRSelectItem(value: 1, label: 'Forever'),
                                ],
                                onValueChange: (_) {},
                                helperText: 'Help',
                                errorText: error ? 'Error' : null,
                              ),
                              const Text('Next'),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
            final row = t.getRect(find.byType(TRSelect<int>));
            final support = t.getRect(find.text(error ? 'Error' : 'Help'));
            final button = find.byType(TextButton);
            expect(t.getRect(button), row);
            final style = t.widget<TextButton>(button).style!;
            final shape =
                style.shape!.resolve({WidgetState.hovered})!
                    as RoundedRectangleBorder;
            final radius = shape.borderRadius.resolve(direction);
            expect(radius.topLeft.x, greaterThan(0));
            expect(radius.bottomLeft, Radius.zero);
            final label = t.getRect(find.text('Retention'));
            final next = t.getRect(find.text('Next'));
            double start(Rect rect) => direction == TextDirection.ltr
                ? rect.left - row.left
                : row.right - rect.right;
            expectEqualGaps([start(label), start(support), start(next)]);
            expectEqualGaps([
              row.bottom - support.bottom,
              t.getRect(find.byType(TRSettingsForm)).bottom - next.bottom,
            ]);
          }
        },
      );
    }
  }
}
