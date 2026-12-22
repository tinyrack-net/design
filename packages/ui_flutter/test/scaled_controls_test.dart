import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';
import 'support/geometry.dart';

void main() {
  for (final direction in TextDirection.values) {
    for (final size in TRUiSize.values) {
      testWidgets('scaled select options fit and select $size $direction', (
        t,
      ) async {
        String? selection;
        await t.pumpWidget(
          MaterialApp(
            theme: TinyrackTheme.light(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(2)),
              child: Directionality(textDirection: direction, child: child!),
            ),
            home: Scaffold(
              body: TRUiDensityScope(
                controlSize: size,
                child: TRSelect<String>(
                  defaultValue: 'a',
                  items: const [
                    TRSelectItem(value: 'a', label: 'Daily'),
                    TRSelectItem(value: 'b', label: 'Weekly'),
                  ],
                  onValueChange: (value) => selection = value,
                ),
              ),
            ),
          ),
        );
        await t.tap(find.text('Daily'));
        await t.pumpAndSettle();
        final row = t.getRect(find.widgetWithText(MenuItemButton, 'Weekly'));
        final text = t.getRect(find.text('Weekly'));
        expect(
          text.height,
          greaterThanOrEqualTo(TRControlMetrics.lineHeightOf(size) * 2),
        );
        expectVerticallyCentered(row, text);
        expect(text.top, greaterThan(row.top));
        await t.tap(find.text('Weekly'));
        await t.pumpAndSettle();
        expect(selection, 'b');
      });
      for (final scale in [1.0, 1.5, 2.0]) {
        testWidgets(
          'one-line controls keep their label, inset and axis: $direction $size $scale',
          (t) async {
            await t.pumpWidget(
              MaterialApp(
                theme: TinyrackTheme.light(),
                home: Scaffold(
                  body: MediaQuery(
                    data: MediaQueryData(textScaler: TextScaler.linear(scale)),
                    child: Directionality(
                      textDirection: direction,
                      child: TRUiDensityScope(
                        controlSize: size,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: TRSpacing.small,
                          children: [
                            const TRTextField(initialValue: 'A'),
                            const TRTextField(placeholder: 'Hint'),
                            const TRSelect<String>(
                              defaultValue: 'a',
                              items: [TRSelectItem(value: 'a', label: 'Pick')],
                            ),
                            TRButton(
                              onPressed: () {},
                              child: const Text('Save'),
                            ),
                            TRTextField(
                              initialValue: 'A',
                              leadingIcon: Icons.search,
                              trailingAction: TRFieldAction(
                                icon: Icons.clear,
                                label: 'Clear',
                                onPressed: () {},
                              ),
                            ),
                            Align(
                              child: TRIconButton(
                                icon: const Icon(Icons.add),
                                label: 'Add',
                                onPressed: () {},
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
            await t.pumpAndSettle();
            final fields = find.byType(TRTextField);
            final frames = [
              t.getRect(fields.first),
              t.getRect(fields.at(1)),
              t.getRect(find.byType(TRSelect<String>)),
              t.getRect(find.byType(TRButton).first),
              t.getRect(fields.last),
            ];
            final labels = [
              t.getRect(find.byType(EditableText).first),
              t.getRect(find.text('Hint')),
              t.getRect(find.text('Pick')),
              t.getRect(find.text('Save')),
              t.getRect(find.byType(EditableText).last),
            ];
            expectNoSurfaceOverlap(frames);
            for (final (i, frame) in frames.indexed) {
              expect(
                frame.height,
                closeTo(frames.first.height, .5),
                reason: 'frame $i',
              );
              expectVerticallyCentered(frame, labels[i], tolerance: 1);
              expect(labels[i].top, greaterThan(frame.top));
              expect(labels[i].bottom, lessThan(frame.bottom));
            }
            if (scale == 1) {
              expect(frames.first.height, TRControlMetrics.heightOf(size));
            }
            expect(labels[2].height, closeTo(labels[3].height, .5));
            expect(
              labels[3].height,
              closeTo(TRControlMetrics.lineHeightOf(size) * scale, .5),
            );
            expect(
              direction == TextDirection.ltr ? labels[0].left : labels[0].right,
              direction == TextDirection.ltr ? labels[2].left : labels[2].right,
            );
            for (final icon in [Icons.clear, Icons.search]) {
              expectVerticallyCentered(
                frames.last,
                t.getRect(find.byIcon(icon)),
              );
            }
            final icon = t.getRect(find.byType(TRIconButton).last);
            expect(icon.size, Size.square(TRControlMetrics.heightOf(size)));
          },
        );
      }
    }
  }
}
