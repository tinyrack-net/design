import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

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
}
