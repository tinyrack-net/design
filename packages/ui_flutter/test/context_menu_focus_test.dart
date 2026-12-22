import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

void main() {
  Future<void> pumpMenu(WidgetTester tester, Widget menu) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: TinyrackTheme.light(),
        home: Scaffold(
          body: Column(
            children: [
              const Focus(autofocus: true, child: Text('Before')),
              menu,
              const Focus(child: Text('After')),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
  }

  Future<void> shortcut(WidgetTester tester) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.f10);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'navigation row is the only Tab stop and keeps its menu shortcut',
    (tester) async {
      var presses = 0;
      await pumpMenu(
        tester,
        TRContextMenu.itemsBuilder(
          skipTraversal: true,
          itemsBuilder: (_) => [
            TRMenuActionElement(id: 'edit', title: 'Edit', onPressed: () {}),
          ],
          child: TRNavigationRow(
            label: const Text('Row'),
            onPressed: () => presses++,
          ),
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(presses, 1);
      await shortcut(tester);
      expect(find.text('Edit'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Edit'), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(
        Focus.of(tester.element(find.text('After'))).hasPrimaryFocus,
        isTrue,
      );
    },
  );
  testWidgets('a standalone label remains keyboard accessible by default', (
    tester,
  ) async {
    await pumpMenu(
      tester,
      TRContextMenu(
        menuChildren: [TRMenuItem(onPressed: () {}, child: const Text('Edit'))],
        child: const Text('Label'),
      ),
    );
    await shortcut(tester);
    expect(find.text('Edit'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Edit'), findsNothing);
  });

  testWidgets('disabled menu ignores shortcuts without disabling the row', (
    tester,
  ) async {
    var presses = 0;
    await pumpMenu(
      tester,
      TRContextMenu.items(
        enabled: false,
        skipTraversal: true,
        items: [
          TRMenuActionElement(id: 'edit', title: 'Edit', onPressed: () {}),
        ],
        child: TRNavigationRow(
          label: const Text('Row'),
          onPressed: () => presses++,
        ),
      ),
    );
    await shortcut(tester);
    expect(find.text('Edit'), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.contextMenu);
    await tester.pumpAndSettle();
    expect(find.text('Edit'), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(presses, 1);
  });
}
