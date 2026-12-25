import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

import 'support/geometry.dart';

void main() {
  for (final direction in TextDirection.values) {
    for (final density in TRUiDensity.values) {
      for (final scale in [1.0, 2.0]) {
        testWidgets(
          'settings commands share the value rail $direction $density $scale',
          (t) async {
            final focus = FocusNode();
            addTearDown(focus.dispose);
            var disconnects = 0;
            var refreshes = 0;
            await t.pumpWidget(
              MaterialApp(
                theme: density == TRUiDensity.standard
                    ? TinyrackTheme.light()
                    : TinyrackTheme.dark(),
                home: Scaffold(
                  body: Directionality(
                    textDirection: direction,
                    child: MediaQuery(
                      data: MediaQueryData(
                        textScaler: TextScaler.linear(scale),
                      ),
                      child: TRUiDensityScope(
                        density: density,
                        child: SizedBox(
                          width: 360,
                          child: TRSettingsForm(
                            children: [
                              const TRNavigationRow.staticContent(
                                label: Text('Storage'),
                                trailing: Text('12 GB'),
                              ),
                              TRNavigationRow.staticContent(
                                label: const Text('Account'),
                                trailing: TRSettingsAction(
                                  label: 'Unlink',
                                  focusNode: focus,
                                  onPressed: () => disconnects++,
                                ),
                              ),
                              TRNavigationRow.staticContent(
                                label: const Text('Devices'),
                                trailing: TRSettingsAction.icon(
                                  label: 'Refresh',
                                  icon: const Icon(Icons.refresh),
                                  onPressed: () => refreshes++,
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
            await t.pumpAndSettle();
            final text = find.text('Unlink');
            final glyph = find.byIcon(Icons.refresh);
            final actions = find.byType(TRSettingsAction);
            final frame = t.getRect(find.byType(TRSettingsForm));
            double end(Rect rect) => direction == TextDirection.ltr
                ? frame.right - rect.right
                : rect.left - frame.left;
            void check() {
              expectEqualGaps([
                for (final f in [find.text('12 GB'), text, glyph])
                  end(t.getRect(f)),
              ]);
              expectNoSurfaceOverlap([
                for (final f in [
                  find.text('12 GB'),
                  actions.first,
                  actions.last,
                ])
                  t.getRect(f),
              ]);
              for (final (i, child) in [text, glyph].indexed) {
                final target = t.getRect(actions.at(i));
                expectVerticallyCentered(target, t.getRect(child));
                expect(end(target), greaterThan(0));
                expect(end(target), lessThan(end(t.getRect(child))));
              }
            }

            check();
            for (final label in ['Unlink', 'Refresh']) {
              expect(
                t.getSemantics(find.bySemanticsLabel(label)),
                isSemantics(
                  label: label,
                  isButton: true,
                  hasTapAction: true,
                  isEnabled: true,
                  hasEnabledState: true,
                  isFocusable: true,
                ),
              );
            }
            focus.requestFocus();
            await t.pumpAndSettle();
            check();
            await t.sendKeyEvent(LogicalKeyboardKey.enter);
            await t.pumpAndSettle();
            expect(disconnects, 1);
            final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
            await mouse.addPointer();
            addTearDown(mouse.removePointer);
            final edge =
                t.getRect(actions.last).centerRight - const Offset(1, 0);
            await mouse.moveTo(edge);
            await t.pumpAndSettle();
            check();
            await mouse.down(edge);
            await t.pump();
            check();
            await mouse.up();
            await t.tapAt(
              t.getRect(actions.first).centerLeft + const Offset(1, 0),
            );
            await t.tap(find.text('Account'));
            await t.pumpAndSettle();
            expect(disconnects, 2);
            expect(refreshes, 1);
          },
        );
      }
    }
  }
}
