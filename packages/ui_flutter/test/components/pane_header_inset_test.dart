import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

Widget _app(Widget child, {required double width, TRUiSize? controlSize}) =>
    MaterialApp(
      theme: TinyrackTheme.dark(),
      home: TRUiDensityScope(
        controlSize: controlSize,
        child: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(width: width, child: child),
          ),
        ),
      ),
    );

Rect _glyph(WidgetTester tester) => tester.getRect(
  find.descendant(of: find.byType(TRIconButton), matching: find.byType(Icon)),
);

void main() {
  for (final (width, inset) in [
    (390.0, TRSpacing.large),
    (720.0, TRSpacing.extraLarge),
  ]) {
    for (final size in [null, TRUiSize.md, TRUiSize.lg, TRUiSize.xl]) {
      testWidgets('a leading icon glyph meets the content inset '
          '(width $width, controlSize $size)', (tester) async {
        await tester.pumpWidget(
          _app(
            TRPaneHeader(
              leading: TRIconButton(
                appearance: TRAppearance.ghost,
                label: 'Menu',
                icon: const Icon(LucideIcons.menu),
                onPressed: () {},
              ),
              title: const Text('New chat'),
            ),
            width: width,
            controlSize: size,
          ),
        );
        expect(_glyph(tester).left, moreOrLessEquals(inset, epsilon: 0.01));
        // The touch target keeps its full size.
        final button = tester.getSize(find.byType(TRIconButton));
        expect(
          button.height,
          TRControlMetrics.heightOf(
            size ??
                TRUiDensityScope.resolveSize(
                  tester.element(find.byType(TRIconButton)),
                  null,
                ),
          ),
        );
      });
    }

    testWidgets('a title without leading starts at the content inset '
        '(width $width)', (tester) async {
      await tester.pumpWidget(
        _app(const TRPaneHeader(title: Text('Settings')), width: width),
      );
      expect(
        tester.getRect(find.text('Settings')).left,
        moreOrLessEquals(inset, epsilon: 0.01),
      );
    });

    testWidgets('trailing actions end at the content inset (width $width)', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          TRPaneHeader(
            title: const Text('Settings'),
            actions: [TRButton(onPressed: () {}, child: const Text('Add'))],
          ),
          width: width,
        ),
      );
      expect(
        tester.getRect(find.byType(TRButton)).right,
        moreOrLessEquals(width - inset, epsilon: 0.01),
      );
    });
  }

  testWidgets('box alignment keeps the leading box at the inset', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const TRPaneHeader(
          leading: SizedBox.square(key: ValueKey('logo'), dimension: 32),
          leadingAlignment: TRPaneHeaderLeadingAlignment.box,
          title: Text('Unum'),
        ),
        width: 390,
      ),
    );
    expect(
      tester.getRect(find.byKey(const ValueKey('logo'))).left,
      TRSpacing.large,
    );
  });
}
