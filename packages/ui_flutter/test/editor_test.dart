import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';
import 'support/geometry.dart';

void main() {
  for (final width in [390.0, 900.0]) {
    testWidgets('editor dismissal and typed save at $width', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 700);
      addTearDown(tester.view.reset);
      int? result;
      int attempted = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: TinyrackTheme.light(),
          home: Scaffold(
            body: Builder(
              builder: (context) => TRButton(
                onPressed: () async {
                  result = await showTREditor<int>(
                    context: context,
                    builder: (context) => TREditor(
                      title: const Text('Edit'),
                      confirmDiscard: () async {
                        attempted++;
                        return false;
                      },
                      content: const SizedBox(
                        key: Key('form'),
                        width: double.infinity,
                        height: 1000,
                      ),
                      primaryAction: TRButton(
                        onPressed: () => Navigator.pop(context, 7),
                        child: const Text('Save'),
                      ),
                    ),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      if (width == 390) {
        expect(find.byType(TRDialog), findsNothing);
        final header = tester.getRect(find.byType(TRPaneHeader));
        final body = tester.getRect(find.byKey(const Key('form')));
        expectEqualGaps([
          body.left - header.left,
          header.right - body.right,
          body.top - header.bottom,
        ]);
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        await tester.pumpAndSettle();
        await tester.dragFrom(const Offset(195, 300), const Offset(0, -200));
        await tester.pumpAndSettle();
        expect(tester.getRect(find.byType(TRPaneHeader)), header);
        expect(
          tester.getTopLeft(find.byKey(const Key('form'))).dy,
          lessThan(body.top),
        );
      } else {
        expect(find.byType(TRDialog), findsOneWidget);
      }
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(attempted, 1);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(result, 7);
    });
  }
}
