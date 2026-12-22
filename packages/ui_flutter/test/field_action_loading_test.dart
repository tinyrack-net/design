import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

import 'support/geometry.dart';

void main() {
  for (final direction in TextDirection.values) {
    for (final size in TRUiSize.values) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('field action loading $direction $size $scale', (t) async {
          var calls = 0;
          Future<void> show({bool loading = false, bool enabled = true}) async {
            await t.pumpWidget(
              MaterialApp(
                theme: TinyrackTheme.light(),
                home: Scaffold(
                  body: MediaQuery(
                    data: MediaQueryData(textScaler: TextScaler.linear(scale)),
                    child: Directionality(
                      textDirection: direction,
                      child: TRUiDensityScope(
                        controlSize: size,
                        child: TRTextField(
                          initialValue: 'Notes',
                          enabled: enabled,
                          leadingIcon: Icons.edit,
                          trailingAction: TRFieldAction(
                            icon: Icons.save,
                            label: loading ? 'Saving notes' : 'Save notes',
                            loading: loading,
                            onPressed: () => calls++,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
            await t.pump();
          }

          final button = find.byType(TRIconButton);
          final field = find.byType(TRTextField);
          final editor = find.byType(EditableText);
          await show();
          final slot = t.getRect(button);
          final frame = t.getRect(field);
          final text = t.getRect(editor);
          final glyph = t.getCenter(find.byIcon(Icons.save));
          expect(glyph, slot.center);
          await t.tap(button);
          expect(calls, 1);
          await show(loading: true);
          expect(t.getRect(button), slot);
          expect(t.getRect(field), frame);
          expect(t.getRect(editor), text);
          expectVerticallyCentered(frame, slot);
          expect(t.getCenter(find.byType(TRSpinner)), glyph);
          expect(
            direction == TextDirection.ltr
                ? slot.left >= text.right
                : slot.right <= text.left,
            isTrue,
          );
          expect(
            t.getSemantics(find.bySemanticsLabel('Saving notes')),
            isSemantics(isButton: true, isEnabled: false, hasTapAction: false),
          );
          await t.tapAt(slot.center);
          await t.tapAt(slot.center);
          expect(calls, 1);
          await show(enabled: false);
          await t.tapAt(slot.center);
          expect(calls, 1);
          await show();
          expect(find.byType(TRSpinner), findsNothing);
          await t.tap(button);
          expect(calls, 2);
        });
      }
    }
  }
}
