import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

import 'support/geometry.dart';

void main() {
  testWidgets(
    'preview surfaces preserve gaps and edges across loading and partial rows',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      for (final (width, columns) in [
        (110.0, 1),
        (320.0, 2),
        (450.0, 3),
        (599.0, 4),
        (600.0, 3),
        (1100.0, 4),
      ]) {
        for (final direction in TextDirection.values) {
          for (final density in TRUiDensity.values) {
            final scale = density == TRUiDensity.standard ? 1.0 : 1.5;
            Future<List<Rect>> render(int? count) async {
              final built = <int>[];
              await tester.pumpWidget(
                Directionality(
                  textDirection: direction,
                  child: MediaQuery(
                    data: MediaQueryData(textScaler: TextScaler.linear(scale)),
                    child: TRUiDensityScope(
                      density: density,
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: SizedBox(
                          width: width,
                          child: TRPreviewGrid(
                            itemCount: count,
                            itemBuilder: (_, i) {
                              built.add(i);
                              return ColoredBox(
                                key: ValueKey(i),
                                color: Color(
                                  count == null ? 0xffeeeeee : 0xff444444,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
              expect(built, List.generate(count ?? columns * 2, (i) => i));
              return [
                for (final i in built) tester.getRect(find.byKey(ValueKey(i))),
              ];
            }

            final cells = await render(null);
            final row = cells.take(columns).toList()
              ..sort((a, b) => a.left.compareTo(b.left));
            expect(row.first.left, closeTo(0, .01));
            expect(row.last.right, closeTo(width, .01));
            expect(
              cells.first,
              direction == TextDirection.ltr ? row.first : row.last,
            );
            expectEqualGaps([
              cells[columns].top - cells.first.bottom,
              for (var i = 1; i < columns; i++) row[i].left - row[i - 1].right,
            ]);
            for (final cell in cells) {
              expect(cell.width, closeTo(row.first.width, .01));
              expect(
                cell.height,
                closeTo(cell.width.clamp(128, 192) * scale, .01),
              );
            }
            expect(await render(columns + 1), cells.take(columns + 1).toList());
            expect(await render(0), isEmpty);
          }
        }
      }
    },
  );
}
