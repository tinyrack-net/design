import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';
import 'support/geometry.dart';

void main() {
  testWidgets('Section command, settings and loaded row share the glyph rail', (
    t,
  ) async {
    Widget action(IconData icon) => TRIconButton(
      appearance: TRAppearance.ghost,
      uiSize: TRUiSize.sm,
      icon: Icon(icon),
      label: 'Create',
      onPressed: () {},
    );
    await t.pumpWidget(
      MaterialApp(
        theme: TinyrackTheme.light(),
        home: Scaffold(
          body: Column(
            children: [
              TRNavigationSection.heading(
                label: const Text('Projects'),
                action: action(Icons.add),
              ),
              TRNavigationRow(
                label: const Text('Item'),
                trailing: action(Icons.more_horiz),
                disclosure: false,
                onPressed: () {},
              ),
              TRSettingsForm(
                children: [
                  Row(
                    children: [
                      action(Icons.delete),
                      const Spacer(),
                      action(Icons.share),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    final header = t.getRect(find.byType(TRNavigationSection));
    final form = t.getRect(find.byType(TRSettingsForm));
    expectEqualGaps([
      t.getTopLeft(find.text('Projects')).dx - header.left,
      header.right - t.getTopRight(find.byIcon(Icons.add)).dx,
      header.right - t.getTopRight(find.byIcon(Icons.more_horiz)).dx,
    ]);
    expectEqualGaps([
      t.getTopLeft(find.byIcon(Icons.delete)).dx - form.left,
      form.right - t.getTopRight(find.byIcon(Icons.share)).dx,
    ]);
  });
  for (final direction in TextDirection.values) {
    for (final size in TRUiSize.values) {
      testWidgets('Sidebar menu respects the leading rail $direction $size', (
        t,
      ) async {
        var taps = 0;
        await t.pumpWidget(
          MaterialApp(
            theme: TinyrackTheme.light(),
            home: Scaffold(
              body: Directionality(
                textDirection: direction,
                child: TRUiDensityScope(
                  controlSize: size,
                  child: TRNavigationRow(
                    compact: true,
                    selected: true,
                    leading: const Icon(Icons.folder),
                    label: const Text('Project'),
                    onPressed: () {},
                    disclosure: false,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TRIconButton(
                          icon: const Icon(Icons.add),
                          appearance: TRAppearance.ghost,
                          label: 'Add',
                          onPressed: () => taps++,
                        ),
                        const TRMenu.icon(
                          icon: Icon(Icons.more_horiz),
                          label: 'More',
                          menuChildren: [Text('Item')],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        final frame = t.getRect(find.byType(TRNavigationRow));
        Rect icon(IconData i) => t.getRect(find.byIcon(i));
        final menu = icon(Icons.more_horiz);
        final folder = icon(Icons.folder);
        final ltr = direction == TextDirection.ltr;
        final left = (ltr ? folder : menu).left - frame.left;
        final right = frame.right - (ltr ? menu : folder).right;
        if (size == TRUiSize.xl) {
          // The touch target is wider than the available rail. It must stay inside.
          final hit = t.getRect(find.byType(TRMenu));
          expect(ltr ? hit.right : hit.left, ltr ? frame.right : frame.left);
          expect(
            ltr ? right : left,
            closeTo((hit.width - menu.width) / 2, .01),
          );
        } else {
          expectEqualGaps([left, right]);
        }
        final add = t.getRect(find.byType(TRIconButton));
        expect(add.width, TRControlMetrics.heightOf(size));
        final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
        addTearDown(mouse.removePointer);
        await mouse.addPointer(location: menu.center);
        await t.pumpAndSettle();
        expect(icon(Icons.more_horiz), menu);
        await t.tapAt(add.topLeft + Offset(2, add.height / 2));
        await t.pumpAndSettle();
        expect(taps, 1);
      });
    }
  }
}
