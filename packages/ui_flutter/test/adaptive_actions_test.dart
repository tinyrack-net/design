import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

import 'support/geometry.dart';

void main() {
  for (final width in [390.0, 900.0]) {
    testWidgets('action and picker presentation at $width', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 720);
      addTearDown(tester.view.reset);
      final events = <String>[];
      late TRSelectPresentation presentation;
      await tester.pumpWidget(
        MaterialApp(
          theme: TinyrackTheme.light(),
          home: Scaffold(
            body: TRAdaptiveActions(
              child: Builder(
                builder: (context) {
                  presentation = TRSelectPresentation.adaptive(context);
                  return TRMenu.icon(
                    label: 'Options',
                    icon: const Icon(Icons.add),
                    onOpen: () => events.add('open'),
                    onClose: () => events.add('close'),
                    menuChildren: [
                      TRMenuItem(
                        onPressed: () => events.add('edit'),
                        child: const Text('Edit'),
                      ),
                      const TRMenuItem(onPressed: null, child: Text('Delete')),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();
      if (width == 390) {
        expect(presentation, isA<TRSelectSheetPresentation>());
        expect(
          tester.getRect(find.byType(TRDrawer)).bottom,
          tester.getRect(find.byType(Scaffold)).bottom,
        );
        expect(
          tester.getTopLeft(find.text('Edit')).dx,
          tester.getTopLeft(find.text('Delete')).dx,
        );
        expect(
          tester.getRect(find.byType(MenuItemButton).first).bottom,
          lessThanOrEqualTo(
            tester.getRect(find.byType(MenuItemButton).last).top,
          ),
        );
      } else {
        expect(presentation, isA<TRSelectLayerPresentation>());
        expect(find.byType(TRDrawer), findsNothing);
      }
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(find.text('Edit'), findsNothing);
      expect(events, ['open', 'close', 'edit']);
    });
  }
  for (final width in [390.0, 800.0, 1280.0]) {
    testWidgets('comfortable action surfaces at $width', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 720);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: TinyrackTheme.light(),
          builder: (context, child) => Directionality(
            textDirection: width == 800 ? TextDirection.rtl : TextDirection.ltr,
            child: MediaQuery.withClampedTextScaling(
              minScaleFactor: 1.2,
              child: child!,
            ),
          ),
          home: Scaffold(
            body: TRUiDensityScope(
              density: TRUiDensity.comfortable,
              controlSize: TRUiSize.lg,
              popupSize: TRUiSize.md,
              child: TRAdaptiveActions(
                child: TRMenu.icon(
                  label: 'Options',
                  icon: const Icon(Icons.add),
                  menuChildren: [
                    TRMenuItem(onPressed: () {}, child: const Text('Edit')),
                    const TRMenuItem(onPressed: null, child: Text('Delete')),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      final trigger = tester.getRect(find.byType(TRMenu));
      await tester.tap(find.byType(TRMenu));
      await tester.pumpAndSettle();
      expect(
        find.byType(TRDrawer),
        width == 390 ? findsOneWidget : findsNothing,
      );
      final rows = find.byType(MenuItemButton);
      final first = tester.getRect(rows.first);
      final last = tester.getRect(rows.last);
      expect(first.height, greaterThanOrEqualTo(48));
      expect(first.height, greaterThan(trigger.height));
      expect(last.height, first.height);
      expect(last.left, first.left);
      expect(last.right, first.right);
      expect(last.top, greaterThanOrEqualTo(first.bottom));
      expectVerticallyCentered(first, tester.getRect(find.text('Edit')));
      final overlay = tester.element(find.text('Edit'));
      expect(TRUiDensityScope.of(overlay), TRUiDensity.comfortable);
      expect(TRUiDensityScope.controlSizeOf(overlay), TRUiSize.lg);
      expect(TRUiDensityScope.popupSizeOf(overlay), TRUiSize.md);
    });
  }
  for (final useSheet in [false, true]) {
    for (final touch in [false, true]) {
      testWidgets('local useSheet=$useSheet, long press=$touch', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(useSheet ? 1024 : 390, 720);
        addTearDown(tester.view.reset);
        final actions = [
          TRMenuItem(onPressed: () {}, child: const Text('Edit')),
        ];
        await tester.pumpWidget(
          MaterialApp(
            theme: TinyrackTheme.light(),
            home: Scaffold(
              body: TRAdaptiveActions(
                useSheet: !useSheet,
                child: TRUiDensityScope(
                  controlSize: TRUiSize.lg,
                  popupSize: TRUiSize.md,
                  child: TRAdaptiveActions(
                    useSheet: useSheet,
                    child: touch
                        ? TRContextMenu(
                            menuChildren: actions,
                            child: const Text('Options'),
                          )
                        : TRMenu.icon(
                            label: 'Options',
                            icon: const Icon(Icons.add),
                            menuChildren: actions,
                          ),
                  ),
                ),
              ),
            ),
          ),
        );
        final anchor = touch ? find.text('Options') : find.byType(TRMenu);
        final before = tester.getRect(anchor);
        if (touch) {
          await tester.longPress(anchor);
        } else {
          await tester.tap(anchor);
        }
        await tester.pumpAndSettle();
        expect(find.byType(TRDrawer), useSheet ? findsOneWidget : findsNothing);
        final row = tester.getRect(find.byType(MenuItemButton));
        if (!useSheet) {
          expect(tester.getRect(anchor), before);
          expect(row.top, lessThan(before.bottom + before.height));
          expect(row.height, 32);
        }
        final overlay = tester.element(find.text('Edit'));
        expect(TRUiDensityScope.controlSizeOf(overlay), TRUiSize.lg);
        expect(TRUiDensityScope.popupSizeOf(overlay), TRUiSize.md);
        await tester.tap(find.text('Edit'));
        await tester.pumpAndSettle();
        expect(find.text('Edit'), findsNothing);
      });
    }
  }
  testWidgets('forcing sheets keeps persistent commands anchored', (
    tester,
  ) async {
    var pressed = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: TinyrackTheme.light(),
        home: Scaffold(
          body: TRAdaptiveActions(
            useSheet: true,
            child: TRMenu.icon(
              label: 'Options',
              icon: const Icon(Icons.add),
              menuChildren: [
                TRMenuItem(
                  closeOnActivate: false,
                  onPressed: () => pressed = true,
                  child: const Text('Pin'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(TRMenu));
    await tester.pumpAndSettle();
    expect(find.byType(TRDrawer), findsNothing);
    await tester.tap(find.text('Pin'));
    await tester.pumpAndSettle();
    expect(pressed, isTrue);
    expect(find.text('Pin'), findsOneWidget);
  });
}
