import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';
import 'support/geometry.dart';

void main() {
  for (final dir in TextDirection.values) {
    for (final density in TRUiDensity.values) {
      for (final scale in [1.0, 1.4]) {
        testWidgets('Inline label follows field rail: $dir $density $scale', (
          t,
        ) async {
          await t.pumpWidget(
            MaterialApp(
              theme: TinyrackTheme.light(),
              home: Scaffold(
                body: Directionality(
                  textDirection: dir,
                  child: TRUiDensityScope(
                    density: density,
                    child: MediaQuery(
                      data: MediaQueryData(
                        textScaler: TextScaler.linear(scale),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(TRSpacing.large),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text('Helper'),
                            const TRDisclosureButton(
                              label: Text('Help'),
                              content: Text('Details'),
                            ),
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: TRButton(
                                appearance: TRAppearance.ghost,
                                onPressed: () {},
                                child: const Text('Help'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          final rtl = dir == TextDirection.rtl;
          double start(Rect rect) => rtl ? rect.right : rect.left;
          final label = find.text('Help').first;
          final rail = start(t.getRect(find.text('Helper')));
          final surface = find
              .descendant(
                of: find.byType(TRDisclosureButton),
                matching: find.byType(GestureDetector),
              )
              .first;
          expect(find.byType(TextButton), findsOneWidget);
          final ghost = t.getRect(find.byType(TextButton));
          final command = t.getRect(find.text('Help').last);
          expectEqualGaps([
            command.left - ghost.left,
            ghost.right - command.right,
          ]);
          final target = t.getRect(surface);
          final title = t.getRect(label);
          expect(start(title), rail);
          expect(start(t.getRect(find.text('Help').last)), isNot(rail));
          expectVerticallyCentered(target, title);
          expect(target.height, t.getSize(find.byType(TextButton).last).height);
          expect(start(target), rail);
          await t.sendKeyEvent(LogicalKeyboardKey.tab);
          await t.pumpAndSettle();
          expect(t.getRect(label), title);
          final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
          await mouse.addPointer();
          addTearDown(mouse.removePointer);
          await mouse.moveTo(title.center);
          await t.pumpAndSettle();
          expect(t.getRect(label), title);
          await mouse.down(title.center);
          await t.pumpAndSettle();
          expect(t.getRect(label), title);
          await mouse.up();
          await t.pumpAndSettle();
          expect(t.getRect(label), title);
          expect(start(t.getRect(find.text('Details'))), rail);
          expect(t.getRect(surface), target);
        });
      }
    }
  }
}
