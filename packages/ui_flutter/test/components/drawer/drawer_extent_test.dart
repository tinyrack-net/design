import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

void main() {
  testWidgets('a blocked swipe returns the sheet and its actions to rest', (
    tester,
  ) async {
    var attempts = 0;
    await tester.pumpWidget(
      _host(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showTRDrawer<void>(
              context: context,
              builder: (_) => PopScope<void>(
                canPop: false,
                onPopInvokedWithResult: (popped, _) {
                  if (!popped) attempts++;
                },
                child: const TRDrawer(
                  content: SizedBox(height: 360),
                  actions: Text('Save'),
                ),
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final action = find.text('Save');
    final initial = tester.getRect(action);
    await tester.drag(
      find.byKey(const ValueKey('tr-drawer-drag-handle')),
      const Offset(0, 350),
    );
    await tester.pumpAndSettle();
    expect(attempts, 1);
    expect(tester.getRect(action), initial);
  });

  testWidgets('horizontal sheets show an optional drag handle by default', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const TRDrawer(content: Text('Default handle'))),
    );
    expect(find.byKey(const ValueKey('tr-drawer-drag-handle')), findsOneWidget);

    await tester.pumpWidget(
      _host(
        const TRDrawer(showDragHandle: false, content: Text('Hidden handle')),
      ),
    );
    expect(find.byKey(const ValueKey('tr-drawer-drag-handle')), findsNothing);

    await tester.pumpWidget(
      _host(
        const TRDrawer(
          placement: TRDrawerPlacement.start,
          content: Text('Side drawer'),
        ),
      ),
    );
    expect(find.byKey(const ValueKey('tr-drawer-drag-handle')), findsNothing);
  });

  testWidgets('content-sized drawer respects its maximum extent', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      _host(
        TRDrawer(
          maxExtent: 0.7,
          content: Column(
            children: <Widget>[
              for (var index = 0; index < 40; index += 1)
                SizedBox(height: 40, child: Text('Item $index')),
            ],
          ),
        ),
      ),
    );

    final viewportHeight = MediaQuery.sizeOf(
      tester.element(find.byType(TRDrawer)),
    ).height;
    final drawerRect = tester.getRect(find.byType(TRDrawer));
    expect(tester.getSize(find.byType(TRDrawer)).height, viewportHeight * 0.7);
    expect(find.text('Item 39'), findsOneWidget);
    expect(
      tester.getRect(find.text('Item 39')).top,
      greaterThan(drawerRect.bottom),
    );

    await tester.ensureVisible(find.text('Item 39'));
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.text('Item 39')).bottom,
      lessThanOrEqualTo(drawerRect.bottom),
    );
  });

  testWidgets('hidden handle disables drag handoff from scroll content', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      _host(
        const TRDrawer(
          showDragHandle: false,
          content: SizedBox(height: 1200, child: Text('Fixed sheet')),
        ),
      ),
    );

    final drawer = find.byType(TRDrawer);
    final startingRect = tester.getRect(drawer);
    await tester.dragFrom(const Offset(200, 400), const Offset(0, 200));
    await tester.pumpAndSettle();

    expect(tester.getRect(drawer), startingRect);
  });

  testWidgets('short content stays smaller than its maximum extent', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      _host(
        const TRDrawer(
          maxExtent: 0.7,
          content: SizedBox(height: 80, child: Text('Short content')),
        ),
      ),
    );

    final viewportHeight = MediaQuery.sizeOf(
      tester.element(find.byType(TRDrawer)),
    ).height;
    expect(
      tester.getSize(find.byType(TRDrawer)).height,
      lessThan(viewportHeight * 0.7),
    );
  });

  testWidgets('default content-sized drawer can use the full viewport', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      _host(
        const TRDrawer(
          content: SizedBox(height: 1200, child: Text('Tall content')),
        ),
      ),
    );

    final viewportHeight = MediaQuery.sizeOf(
      tester.element(find.byType(TRDrawer)),
    ).height;
    expect(tester.getSize(find.byType(TRDrawer)).height, viewportHeight);
  });

  testWidgets('snap points cannot exceed the maximum extent', (tester) async {
    await tester.pumpWidget(
      _host(
        TRDrawer(
          maxExtent: 0.7,
          snapPoints: const <double>[0.5, 0.8],
          content: const SizedBox.shrink(),
        ),
      ),
    );
    expect(tester.takeException(), isAssertionError);
  });
}

Widget _host(Widget drawer) => MaterialApp(
  theme: TinyrackTheme.light(),
  home: Scaffold(
    body: Align(alignment: Alignment.bottomCenter, child: drawer),
  ),
);
