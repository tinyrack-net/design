import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

final _items = <TRSelectItem<int>>[
  for (var index = 0; index < 80; index += 1)
    TRSelectItem<int>(value: index, label: 'Option $index'),
];

Widget _app(Widget child) => MaterialApp(
  theme: TinyrackTheme.light(),
  home: MediaQuery(
    data: const MediaQueryData(size: Size(900, 900), disableAnimations: true),
    child: Scaffold(
      body: Align(alignment: Alignment.bottomLeft, child: child),
    ),
  ),
);

Finder get _trigger => find.descendant(
  of: find.byType(TRSelect<int>),
  matching: find.byType(TextButton),
);

Finder get _optionsScrollable => find.byWidgetPredicate(
  (widget) =>
      widget is Scrollable &&
      (widget.axisDirection == AxisDirection.down ||
          widget.axisDirection == AxisDirection.up),
);

/// The option rows in the open layer or sheet, not the trigger's label.
Finder _row(String label) => find.descendant(
  of: find.byType(MenuItemButton),
  matching: find.text(label),
);

void main() {
  for (final (name, presentation) in [
    ('layer', const TRSelectPresentation.layer()),
    ('sheet', const TRSelectPresentation.sheet()),
  ]) {
    for (final searchable in [false, true]) {
      testWidgets('opening a ${searchable ? 'searchable ' : ''}$name reveals '
          'the selected option far down a long list', (tester) async {
        await tester.pumpWidget(
          _app(
            TRSelect<int>.controlled(
              items: _items,
              value: 70,
              searchable: searchable,
              presentation: presentation,
            ),
          ),
        );
        await tester.tap(_trigger);
        await tester.pumpAndSettle();

        final viewport = tester.getRect(_optionsScrollable.last);
        final row = tester.getRect(_row('Option 70'));
        expect(row.top, greaterThanOrEqualTo(viewport.top - 0.5));
        expect(row.bottom, lessThanOrEqualTo(viewport.bottom + 0.5));
      });
    }
  }
}
