import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';
import '../support/geometry.dart';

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
      testWidgets('a leading icon respects both content and block insets '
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
        final rect = tester.getRect(find.byType(TRIconButton));
        final glyph = _glyph(tester);
        expect(glyph.left, greaterThanOrEqualTo(inset));
        expect(rect.left, greaterThanOrEqualTo(rect.top));
        // Keep the icon as close to the content line as both constraints allow.
        expect(glyph.left == inset || rect.left == rect.top, isTrue);
        expect(
          tester.getRect(find.text('New chat')).left - rect.right,
          TRSpacing.small,
        );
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

  for (final direction in TextDirection.values) {
    for (final (width, cap) in [(390.0, null), (720.0, null), (800.0, 680.0)]) {
      testWidgets(
        'mixed rail uses the visible last action edge ($width, $direction)',
        (t) async {
          for (final custom in [true, false]) {
            await t.pumpWidget(
              _app(
                Directionality(
                  textDirection: direction,
                  child: TRPaneHeader.standard(
                    contentMaxWidth: cap,
                    title: const TRPaneTitle.text('Edit'),
                    trailing: custom
                        ? TRPaneTrailing.custom([
                            TRButton(
                              onPressed: () {},
                              child: const Text('Save'),
                            ),
                            TRIconButton(
                              appearance: TRAppearance.ghost,
                              label: 'Add',
                              icon: const Icon(LucideIcons.plus),
                              onPressed: () {},
                            ),
                          ])
                        : null,
                    paneActions: custom
                        ? const []
                        : [
                            TRPaneAction(label: 'Save', onPressed: () {}),
                            TRPaneAction(
                              label: 'Add',
                              icon: LucideIcons.plus,
                              onPressed: () {},
                            ),
                          ],
                  ),
                ),
                width: width,
                controlSize: TRUiSize.md,
              ),
            );
            final pane = t.getRect(find.byType(TRPaneHeader));
            final title = t.getRect(find.text('Edit'));
            if (cap != null) {
              expect(
                direction == TextDirection.ltr
                    ? title.left - pane.left
                    : pane.right - title.right,
                (pane.width - cap) / 2,
              );
            }
            final edge = t.getRect(
              !custom && width >= TRPaneHeader.compactWidth
                  ? find.byType(TRButton).last
                  : find.byIcon(LucideIcons.plus),
            );
            expectEqualGaps(
              direction == TextDirection.ltr
                  ? [title.left - pane.left, pane.right - edge.right]
                  : [pane.right - title.right, edge.left - pane.left],
            );
          }
        },
      );
    }
  }
  for (final direction in TextDirection.values) {
    testWidgets('phone Back control has symmetric edge space ($direction)', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          Directionality(
            textDirection: direction,
            child: TRUiDensityScope(
              density: TRUiDensity.comfortable,
              controlSize: TRUiSize.xl,
              child: TRPaneHeader(
                leading: TRIconButton(
                  appearance: TRAppearance.ghost,
                  label: 'Back',
                  icon: const Icon(LucideIcons.arrowLeft),
                  onPressed: () {},
                ),
                title: const Text('Settings'),
              ),
            ),
          ),
          width: 390,
        ),
      );
      final button = tester.getRect(find.byType(TRIconButton));
      final start = direction == TextDirection.ltr
          ? button.left
          : 390 - button.right;
      expect(start, button.top);
      expect(start, greaterThanOrEqualTo(TRSpacing.small));
      expect(button.width, TRControlMetrics.heightOf(TRUiSize.xl));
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
