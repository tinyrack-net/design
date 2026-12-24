import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

import '../support/geometry.dart';

void main() {
  testWidgets(
    'offscreen settings remove actions remain separate accessible targets',
    (t) async {
      final semantics = t.ensureSemantics();
      await t.pumpWidget(
        MaterialApp(
          theme: TinyrackTheme.light(),
          home: Scaffold(
            body: TRUiDensityScope(
              density: TRUiDensity.comfortable,
              child: SizedBox(
                width: 320,
                height: 240,
                child: SingleChildScrollView(
                  child: TRTextRows(
                    settings: true,
                    label: 'Arguments',
                    value: [
                      for (var i = 0; i < 10; i++) ['item $i'],
                    ],
                    addLabel: 'Add',
                    removeLabel: (i) => 'Remove $i',
                    onChanged: (_) {},
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await t.ensureVisible(find.byType(TRIconButton).last);
      await t.pumpAndSettle();
      expect(find.bySemanticsLabel('Remove 9').hitTestable(), findsOneWidget);
      final action = t.getRect(find.byType(TRIconButton).last),
          field = t.getRect(find.byType(TRTextField).last);
      expect(action.center.dy, field.center.dy);
      expect(action.height, greaterThanOrEqualTo(48));
      expect(
        action.overlaps(t.getRect(find.byType(EditableText).last)),
        isFalse,
      );
      semantics.dispose();
    },
  );
  for (final direction in TextDirection.values) {
    for (final scale in [1.0, 1.5]) {
      testWidgets(
        'settings list cells retain target, order and focus: $direction $scale',
        (t) async {
          var data = [
            ['one'],
            ['two'],
          ];
          await t.pumpWidget(
            MaterialApp(
              theme: TinyrackTheme.dark(),
              home: Scaffold(
                body: Directionality(
                  textDirection: direction,
                  child: MediaQuery(
                    data: MediaQueryData(textScaler: TextScaler.linear(scale)),
                    child: SizedBox(
                      width: 320,
                      child: StatefulBuilder(
                        builder: (_, set) => TRTextRows(
                          settings: true,
                          value: data,
                          onChanged: (next) => set(() => data = next),
                          addLabel: 'Add',
                          removeLabel: (i) => 'Remove $i',
                          label: 'Arguments',
                          description: 'One per row',
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await t.pumpAndSettle();
          final form = find.byType(TRSettingsForm);
          expect(form, findsOneWidget);
          final add = find.widgetWithText(TRNavigationRow, 'Add');
          final rect = t.getRect(form);
          expect(t.getRect(add).width, rect.width);
          expect(t.getRect(add).height, greaterThanOrEqualTo(48));
          expect(
            t.getRect(find.text('One per row')).top,
            greaterThanOrEqualTo(rect.bottom),
          );
          await t.tapAt(t.getRect(add).centerLeft + const Offset(2, 0));
          await t.pumpAndSettle();
          expect(data, hasLength(3));
          expect(
            t
                .widget<EditableText>(find.byType(EditableText).last)
                .focusNode
                .hasFocus,
            isTrue,
          );
          await t.enterText(find.byType(EditableText).last, 'new');
          await t.pump();
          await t.tap(find.bySemanticsLabel('Remove 0'));
          await t.pumpAndSettle();
          expect(data, [
            ['two'],
            ['new'],
          ]);
          expect(t.takeException(), isNull);
        },
      );
    }
  }
  Future<List<List<String>>> pump(
    WidgetTester t,
    List<List<String>> initial, {
    TextDirection direction = TextDirection.ltr,
    TRUiDensity density = TRUiDensity.standard,
    double scale = 1,
    double width = 480,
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
                width: width,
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
            expect(ordered.last.right, closeTo(480, .01));
            expectEqualGaps([
              for (var i = 1; i < ordered.length; i++)
                ordered[i].left - ordered[i - 1].right,
              rows.last.first.top - rows.first.first.bottom,
              add.top - rows.last.first.bottom,
            ]);
          }
          expect(
            direction == TextDirection.ltr ? add.left : 480 - add.right,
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

  testWidgets('a narrow column stacks the cells of each row', (t) async {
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
            width: 300,
          );
          final fields = find.byType(TRTextField);
          final removes = find.byType(TRIconButton);
          final add = t.getRect(find.widgetWithText(TRButton, 'Add'));
          final cells = [for (var i = 0; i < 4; i++) t.getRect(fields.at(i))];
          final buttons = [
            for (var i = 0; i < 2; i++) t.getRect(removes.at(i)),
          ];
          for (final rect in cells) {
            // One column beside the remove buttons.
            expect(rect.width, closeTo(cells.first.width, .01));
            expect(rect.left, closeTo(cells.first.left, .01));
          }
          expect(cells.first.width, greaterThan(300 / 2));
          for (var row = 0; row < 2; row++) {
            final name = cells[row * 2], value = cells[row * 2 + 1];
            final remove = buttons[row];
            expect(value.top, greaterThan(name.bottom));
            // The remove button lines up with the first cell of its row.
            expectVerticallyCentered(name, remove);
            final ordered = [name, remove]
              ..sort((a, b) => a.left.compareTo(b.left));
            expect(ordered.first.left, closeTo(0, .01));
            expect(ordered.last.right, closeTo(300, .01));
          }
          final within = cells[1].top - cells[0].bottom;
          final between = cells[2].top - cells[1].bottom;
          // Rows stay apart from each other more than their own cells.
          expect(between, greaterThan(within));
          expectEqualGaps([within, add.top - cells[3].bottom]);
        }
      }
    }
  });
}
