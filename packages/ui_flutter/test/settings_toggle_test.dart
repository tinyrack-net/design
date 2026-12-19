import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

import 'support/geometry.dart';

void main() {
  for (final density in TRUiDensity.values) {
    for (final direction in TextDirection.values) {
      testWidgets(
        'setting row owns activation and aligns in $density $direction',
        (tester) async {
          final changes = <bool>[];
          Future<void> render({bool disabled = false, double scale = 1}) =>
              tester.pumpWidget(
                MaterialApp(
                  theme: TinyrackTheme.light(),
                  home: Scaffold(
                    body: Center(
                      child: SizedBox(
                        width: 320,
                        child: Directionality(
                          textDirection: direction,
                          child: MediaQuery(
                            data: MediaQueryData(
                              textScaler: TextScaler.linear(scale),
                            ),
                            child: TRUiDensityScope(
                              density: density,
                              child: TRListCard(
                                children: [
                                  TRNavigationRow.toggle(
                                    label: const Text('Sync'),
                                    checked: true,
                                    onChanged: disabled ? null : changes.add,
                                  ),
                                  TRNavigationRow.toggle(
                                    label: const Text('Backups'),
                                    description: const Text(
                                      'Save a copy on this computer',
                                    ),
                                    checked: false,
                                    onChanged: null,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
          await render();
          final rows = find.byType(TRNavigationRow);
          final switches = find.byType(TRSwitch);
          void aligned() {
            final boxes = [
              for (var i = 0; i < 2; i++) tester.getRect(rows.at(i)),
            ];
            expectNoSurfaceOverlap(boxes);
            for (var i = 0; i < 2; i++) {
              final indicator = tester.getRect(switches.at(i));
              expectVerticallyCentered(boxes[i], indicator);
              expect(
                indicator.center.dx,
                closeTo(tester.getCenter(switches.first).dx, .01),
              );
            }
          }

          aligned();
          expect(
            tester.getSemantics(find.text('Sync')),
            matchesSemantics(
              label: 'Sync',
              hasToggledState: true,
              isToggled: true,
              hasEnabledState: true,
              isEnabled: true,
              isFocusable: true,
              hasTapAction: true,
              hasFocusAction: true,
            ),
          );
          final mouse = await tester.createGesture(
            kind: PointerDeviceKind.mouse,
          );
          await mouse.addPointer(location: tester.getCenter(rows.first));
          addTearDown(mouse.removePointer);
          await tester.pumpAndSettle();
          aligned();
          final press = await tester.startGesture(
            tester.getCenter(find.text('Sync')),
          );
          await tester.pump();
          aligned();
          await press.up();
          await tester.tapAt(tester.getCenter(switches.first));
          await tester.tap(rows.last);
          expect(changes, [false, false]);
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pumpAndSettle();
          aligned();
          await tester.sendKeyEvent(LogicalKeyboardKey.space);
          expect(changes, [false, false, false]);
          await render(disabled: true, scale: 2);
          await tester.pumpAndSettle();
          aligned();
          await tester.tap(rows.first);
          expect(changes, hasLength(3));
        },
      );
    }
  }
}
