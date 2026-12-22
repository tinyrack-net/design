import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

Widget _app(Widget child, {TRUiSize? controlSize}) => MaterialApp(
  theme: TinyrackTheme.light(),
  home: TRUiDensityScope(
    controlSize: controlSize,
    child: Scaffold(
      body: Align(alignment: Alignment.topLeft, child: child),
    ),
  ),
);

/// One row of every control kind a form or toolbar puts side by side.
Widget _row() => Row(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    const SizedBox(
      width: 160,
      child: TRTextField(key: ValueKey('field'), placeholder: 'Name'),
    ),
    TRSelect<int>(
      key: const ValueKey('select'),
      searchable: true,
      items: const [
        TRSelectItem(value: 1, label: 'One'),
        TRSelectItem(value: 2, label: 'Two'),
      ],
    ),
    TRButton(
      key: const ValueKey('button'),
      onPressed: () {},
      child: const Text('Save'),
    ),
    TRIconButton(
      key: const ValueKey('icon'),
      label: 'Refresh',
      icon: const Icon(LucideIcons.refreshCw),
      onPressed: () {},
    ),
    TRMenu.icon(
      key: const ValueKey('menu'),
      icon: const Icon(LucideIcons.ellipsis),
      label: 'More',
      menuChildren: const [TRMenuItem(onPressed: null, child: Text('Delete'))],
    ),
  ],
);

double _height(WidgetTester tester, String key) =>
    tester.getSize(find.byKey(ValueKey(key))).height;

void main() {
  for (final size in TRUiSize.values) {
    testWidgets(
      'form corners stay bounded and search stays pill-shaped at $size',
      (tester) async {
        await tester.pumpWidget(_app(_row(), controlSize: size));
        final frame = tester
            .widgetList<AnimatedContainer>(
              find.descendant(
                of: find.byKey(const ValueKey('field')),
                matching: find.byType(AnimatedContainer),
              ),
            )
            .singleWhere((c) => c.foregroundDecoration is BoxDecoration);
        final fill = frame.decoration! as BoxDecoration;
        final border = frame.foregroundDecoration! as BoxDecoration;
        expect(fill.borderRadius, border.borderRadius);
        final fieldRect = tester.getRect(find.byKey(const ValueKey('field')));
        final surface = fill.borderRadius!
            .resolve(TextDirection.ltr)
            .toRRect(fieldRect)
            .scaleRadii();
        expect(surface.tlRadiusX, TRRadii.extraLarge.x);
        final trigger = find.descendant(
          of: find.byKey(const ValueKey('select')),
          matching: find.byType(TextButton),
        );
        final rect = tester.getRect(trigger);
        final shape = tester
            .widget<TextButton>(trigger)
            .style!
            .shape!
            .resolve({})!;
        final path = shape.getOuterPath(rect);
        final expected = BorderRadius.all(TRRadii.extraLarge).toRRect(rect);
        for (var x = 0.5; x < rect.height / 2; x++) {
          final sample = rect.topLeft + Offset(x, x);
          expect(path.contains(sample), expected.contains(sample));
        }
        expect(rect.height, _height(tester, 'button'));
        await tester.pumpWidget(
          _app(
            const TRTextField(textInputAction: TextInputAction.search),
            controlSize: size,
          ),
        );
        final search = tester
            .widgetList<AnimatedContainer>(find.byType(AnimatedContainer))
            .singleWhere((c) => c.foregroundDecoration is BoxDecoration);
        final searchRect = tester.getRect(find.byType(TRTextField));
        final searchFill = search.decoration! as BoxDecoration;
        expect(
          searchFill.borderRadius,
          (search.foregroundDecoration! as BoxDecoration).borderRadius,
        );
        expect(
          searchFill.borderRadius!
              .resolve(TextDirection.ltr)
              .toRRect(searchRect)
              .scaleRadii()
              .tlRadiusX,
          closeTo(searchRect.height / 2, 0.01),
        );
      },
    );

    testWidgets('popup rows match $size regardless of trigger size', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          TRMenu.icon(
            uiSize: size == TRUiSize.md ? TRUiSize.lg : TRUiSize.md,
            label: 'More',
            icon: const Icon(LucideIcons.ellipsis),
            menuChildren: [
              TRMenuItem(
                leadingIcon: const Icon(LucideIcons.pencil),
                onPressed: () {},
                child: const Text('Rename'),
              ),
              const TRMenuItem(onPressed: null, child: Text('Delete')),
            ],
          ),
          controlSize: size,
        ),
      );
      await tester.tap(find.byType(TRMenu));
      await tester.pumpAndSettle();
      for (final label in ['Rename', 'Delete']) {
        final row = tester.getRect(find.widgetWithText(MenuItemButton, label));
        expect(row.height, TRControlMetrics.heightOf(size));
        expect(
          tester.getCenter(find.text(label)).dy,
          closeTo(row.center.dy, 0.5),
        );
      }
      expect(
        tester.getCenter(find.byIcon(LucideIcons.pencil)).dy,
        closeTo(tester.getCenter(find.text('Rename')).dy, 0.5),
      );
    });

    testWidgets('searchable select rows match the $size field', (tester) async {
      await tester.pumpWidget(_app(_row(), controlSize: size));
      await tester.tap(find.byKey(const ValueKey('select')));
      await tester.pumpAndSettle();
      for (final label in ['One', 'Two']) {
        final row = tester.getRect(find.widgetWithText(MenuItemButton, label));
        expect(row.height, moreOrLessEquals(_height(tester, 'select')));
        expect(
          tester.getCenter(find.text(label)).dy,
          closeTo(row.center.dy, 0.5),
        );
      }
    });

    testWidgets('controlSize $size sizes every control in a row alike', (
      tester,
    ) async {
      await tester.pumpWidget(_app(_row(), controlSize: size));
      final expected = TRControlMetrics.heightOf(size);
      for (final key in ['select', 'button', 'icon', 'menu']) {
        expect(_height(tester, key), expected, reason: key);
      }
      // The field's own height is its line box plus padding; its frame must
      // still match the controls beside it.
      expect(
        tester
            .getSize(
              find.descendant(
                of: find.byKey(const ValueKey('field')),
                matching: find.byType(InputDecorator),
              ),
            )
            .height,
        greaterThanOrEqualTo(expected),
      );
    });
  }

  testWidgets('without controlSize the standard density stays medium', (
    tester,
  ) async {
    await tester.pumpWidget(_app(_row()));
    for (final key in ['select', 'button', 'icon', 'menu']) {
      expect(
        _height(tester, key),
        TRControlMetrics.heightOf(TRUiSize.md),
        reason: key,
      );
    }
  });

  testWidgets('an explicit uiSize still wins over controlSize', (tester) async {
    await tester.pumpWidget(
      _app(
        TRButton(
          key: const ValueKey('button'),
          uiSize: TRUiSize.md,
          onPressed: () {},
          child: const Text('Save'),
        ),
        controlSize: TRUiSize.lg,
      ),
    );
    expect(_height(tester, 'button'), TRControlMetrics.heightOf(TRUiSize.md));
  });
}
