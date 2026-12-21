import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

import '../support/geometry.dart';

void main() {
  Future<List<List<String>>> pump(
    WidgetTester t,
    List<List<String>> initial, {
    TextDirection direction = TextDirection.ltr,
    TRUiDensity density = TRUiDensity.standard,
    double scale = 1,
  }) async {
    var value = initial;
    await t.pumpWidget(
      MaterialApp(
        theme: TinyrackTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: Directionality(
          textDirection: direction,
          child: TRUiDensityScope(
            density: density,
            child: Scaffold(
              body: SizedBox(
                width: 360,
                child: StatefulBuilder(
                  builder: (context, setState) => TRTextRows(
                    label: 'Variables',
                    placeholders: const ['Name', 'Value'],
                    value: value,
                    onChanged: (v) => setState(() => value = v),
                    addLabel: 'Add',
                    removeLabel: (i) => 'Remove $i',
                    invalidRows: const {1},
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return value;
  }

  testWidgets('rows align cells and actions on one control axis', (t) async {
    for (final direction in TextDirection.values) {
      for (final density in TRUiDensity.values) {
        for (final scale in [1.0, 1.5]) {
          await pump(
            t,
            [
              ['A', '1'],
              ['B', '2'],
            ],
            direction: direction,
            density: density,
            scale: scale,
          );
          final fields = find.byType(TRTextField);
          final removes = find.byType(TRIconButton);
          expect(fields, findsNWidgets(4));
          final add = t.getRect(find.widgetWithText(TRButton, 'Add'));
          final rows = [
            for (var i = 0; i < 2; i++)
              [
                t.getRect(fields.at(i * 2)),
                t.getRect(fields.at(i * 2 + 1)),
                t.getRect(removes.at(i)),
              ],
          ];
          for (final row in rows) {
            // Cells share a frame; the remove button sits on their axis. A
            // field's frame may exceed the control height (see
            // ui_control_size_test), so compare centers, not heights.
            expect(row[1].height, closeTo(row[0].height, .01));
            expect(row[2].height, lessThanOrEqualTo(row[0].height));
            for (final rect in row) {
              expectVerticallyCentered(row.first, rect);
            }
            expect(row[0].width, closeTo(row[1].width, .01));
            final ordered = [...row]..sort((a, b) => a.left.compareTo(b.left));
            expect(ordered.first.left, closeTo(0, .01));
            expect(ordered.last.right, closeTo(360, .01));
            expectEqualGaps([
              for (var i = 1; i < ordered.length; i++)
                ordered[i].left - ordered[i - 1].right,
              rows.last.first.top - rows.first.first.bottom,
              add.top - rows.last.first.bottom,
            ]);
          }
          expect(
            direction == TextDirection.ltr ? add.left : 360 - add.right,
            closeTo(0, .01),
          );
        }
      }
    }
  });

  testWidgets('edits, additions and removals report complete rows', (t) async {
    await pump(t, [
      ['A', '1'],
    ]);
    await t.tap(find.widgetWithText(TRButton, 'Add'));
    await t.pump();
    expect(find.byType(TRTextField), findsNWidgets(4));
    // The new row takes focus.
    await t.enterText(find.byType(EditableText).at(2), 'B');
    await t.pump();
    final state = t.widget<TRTextRows>(find.byType(TRTextRows));
    expect(state.value, [
      ['A', '1'],
      ['B', ''],
    ]);
    // The second row is marked invalid.
    expect(t.widget<TRTextField>(find.byType(TRTextField).at(2)).invalid, true);
    await t.tap(find.bySemanticsLabel('Remove 0'));
    await t.pumpAndSettle();
    expect(t.widget<TRTextRows>(find.byType(TRTextRows)).value, [
      ['B', ''],
    ]);
    expect(
      t.widget<EditableText>(find.byType(EditableText).first).controller.text,
      'B',
    );
  });
}
