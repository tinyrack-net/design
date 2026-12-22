import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

Widget _app(TRMenu menu) => MaterialApp(
  theme: TinyrackTheme.light(),
  home: Scaffold(body: TRAdaptiveActions(child: menu)),
);

Future<void> _activate(WidgetTester tester, Finder target, String label) async {
  final node = tester.getSemantics(target);
  expect(node, isSemantics(label: label, isButton: true, hasTapAction: true));
  tester.binding.performSemanticsAction(
    SemanticsActionEvent(
      type: SemanticsAction.tap,
      viewId: tester.view.viewId,
      nodeId: node.id,
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  for (final width in [390.0, 900.0]) {
    testWidgets('named icon opens the adaptive menu by semantics at $width', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 720);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _app(
          TRMenu.icon(
            icon: const Icon(Icons.more_vert),
            label: 'More',
            menuChildren: [
              TRMenuItem(onPressed: () {}, child: const Text('Edit')),
            ],
          ),
        ),
      );
      final icon = find.byIcon(Icons.more_vert);
      void check(bool expanded) {
        expect(
          tester.getSemantics(icon),
          isSemantics(
            label: 'More',
            isButton: true,
            isEnabled: true,
            hasTapAction: true,
            hasExpandedState: true,
            isExpanded: expanded,
          ),
        );
      }

      check(false);
      await _activate(tester, icon, 'More');
      expect(find.text('Edit'), findsOneWidget);
      expect(
        find.byType(TRDrawer),
        width == 390 ? findsOneWidget : findsNothing,
      );
      if (width == 900) check(true);
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      check(false);
    });
  }

  testWidgets('disabled icon keeps its name without a tap', (tester) async {
    await tester.pumpWidget(
      _app(
        const TRMenu.icon(
          icon: Icon(Icons.more_vert),
          label: 'More',
          enabled: false,
          menuChildren: [TRMenuItem(onPressed: null, child: Text('Edit'))],
        ),
      ),
    );
    expect(
      tester.getSemantics(find.byIcon(Icons.more_vert)),
      isSemantics(
        label: 'More',
        isButton: true,
        hasEnabledState: true,
        isEnabled: false,
        hasTapAction: false,
        hasExpandedState: true,
        isExpanded: false,
      ),
    );
  });

  testWidgets(
    'text trigger keeps its child name and separate trailing action',
    (tester) async {
      var count = 0;
      await tester.pumpWidget(
        _app(
          TRMenu(
            trigger: const Text('Options'),
            trailingAction: TextButton(
              onPressed: () => count++,
              child: const Text('Add'),
            ),
            menuChildren: [
              TRMenuItem(onPressed: () {}, child: const Text('Edit')),
            ],
          ),
        ),
      );
      await _activate(tester, find.text('Add'), 'Add');
      expect(count, 1);
      expect(find.text('Edit'), findsNothing);
      expect(
        tester.getSemantics(find.text('Options')),
        isSemantics(hasExpandedState: true, isExpanded: false),
      );
      await _activate(tester, find.text('Options'), 'Options');
      expect(find.text('Edit'), findsOneWidget);
      expect(count, 1);
    },
  );
}
