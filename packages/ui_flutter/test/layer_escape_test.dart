import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

/// Escape belongs to the open layer. It must never also reach the surface
/// that hosts it, wherever keyboard focus has moved in the meantime.
void main() {
  final item = find.text('Item');
  final hosts = <String, Widget>{
    'menu': TRMenu(
      trigger: const Text('Open'),
      menuChildren: [TRMenuItem(onPressed: () {}, child: const Text('Item'))],
    ),
    'context menu': TRContextMenu(
      menuChildren: [TRMenuItem(onPressed: () {}, child: const Text('Item'))],
      child: const SizedBox(width: 200, height: 40, child: Text('Open')),
    ),
    'described context menu': TRContextMenu.items(
      items: [TRMenuActionElement(id: 'item', title: 'Item', onPressed: () {})],
      child: const SizedBox(width: 200, height: 40, child: Text('Open')),
    ),
    'select': TRSelect<int>(
      label: 'Open',
      items: const [TRSelectItem(value: 1, label: 'Item')],
    ),
    'popover': const TRPopover(trigger: Text('Open'), content: Text('Item')),
    'menubar': TRMenubar(
      menus: [
        TRMenubarMenu(
          trigger: const Text('Open'),
          menuChildren: [
            TRMenuItem(onPressed: () {}, child: const Text('Item')),
          ],
        ),
      ],
    ),
  };
  for (final MapEntry(key: name, value: host) in hosts.entries) {
    for (final keys in <List<LogicalKeyboardKey>>[
      [],
      [LogicalKeyboardKey.arrowRight],
      [LogicalKeyboardKey.arrowLeft],
      [LogicalKeyboardKey.arrowDown],
      [LogicalKeyboardKey.tab],
    ]) {
      final moved = keys.isEmpty ? 'directly' : 'after ${keys.single.keyLabel}';
      testWidgets('$name takes Escape $moved', (tester) async {
        var outer = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: TinyrackTheme.light(),
            home: Scaffold(
              body: CallbackShortcuts(
                bindings: {
                  const SingleActivator(LogicalKeyboardKey.escape): () =>
                      outer++,
                },
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TRButton(onPressed: () {}, child: const Text('Before')),
                      SizedBox(width: 240, child: Center(child: host)),
                      TRButton(
                        autofocus: true,
                        onPressed: () {},
                        child: const Text('After'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          name.contains('context') ? find.text('Open') : find.text('Open').last,
          kind: PointerDeviceKind.mouse,
          buttons: name.contains('context') ? kSecondaryButton : kPrimaryButton,
          warnIfMissed: false,
        );
        await tester.pumpAndSettle();
        if (item.evaluate().isEmpty && name == 'select') {
          await tester.tap(find.byType(TRSelect<int>));
          await tester.pumpAndSettle();
        }
        expect(item, findsWidgets);
        for (final key in keys) {
          await tester.sendKeyEvent(key);
          await tester.pumpAndSettle();
        }
        final open = item.evaluate().isNotEmpty;
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        if (!open) return;
        expect(item, findsNothing);
        expect(outer, 0);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        expect(outer, 1, reason: 'a closed layer no longer takes Escape');
      });
    }
  }

  for (final name in ['menu', 'context menu', 'described context menu']) {
    for (final unmount in [false, true]) {
      testWidgets('$name with focus elsewhere, unmounted: $unmount', (
        tester,
      ) async {
        var outer = 0;
        final other = FocusNode();
        addTearDown(other.dispose);
        Widget app(Widget child) => MaterialApp(
          theme: TinyrackTheme.light(),
          home: Scaffold(
            body: CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.escape): () => outer++,
              },
              child: Column(
                children: [
                  TextField(focusNode: other),
                  child,
                ],
              ),
            ),
          ),
        );
        await tester.pumpWidget(app(hosts[name]!));
        await tester.tap(
          find.text('Open'),
          kind: PointerDeviceKind.mouse,
          buttons: name == 'menu' ? kPrimaryButton : kSecondaryButton,
          warnIfMissed: false,
        );
        await tester.pumpAndSettle();
        expect(item, findsOneWidget);
        other.requestFocus();
        await tester.pumpAndSettle();
        expect(item, findsOneWidget);
        if (unmount) {
          await tester.pumpWidget(app(const SizedBox()));
          await tester.pumpAndSettle();
        }
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(item, findsNothing);
        expect(outer, unmount ? 1 : 0);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('a menu in a popover closes before the popover', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: TinyrackTheme.light(),
        home: Scaffold(
          body: TRPopover(
            trigger: const Text('Popover'),
            content: TRMenu(
              trigger: const Text('Open'),
              menuChildren: [
                TRMenuItem(onPressed: () {}, child: const Text('Item')),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Popover'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(item, findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(item, findsNothing);
    expect(find.text('Open'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Open'), findsNothing);
  });
}
