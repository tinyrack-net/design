import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

import 'support/geometry.dart';

void main() {
  testWidgets(
    'a lone settings switch does not absorb neighboring field labels or bounds',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: TinyrackTheme.light(),
          home: Scaffold(
            body: ListView(
              children: [
                Column(
                  children: [
                    TRSettingsGroup(
                      children: [
                        TRNavigationRow.toggle(
                          label: const Text('Sync'),
                          description: const Text('Save a copy'),
                          checked: true,
                          onChanged: (_) {},
                        ),
                      ],
                    ),
                    const Text('Maximum tasks'),
                    TRButton(onPressed: () {}, child: const Text('Choose')),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      final node = tester.getSemantics(find.text('Sync'));
      expect(node.label, 'Sync\nSave a copy');
      expect(node.rect.size, tester.getSize(find.byType(TRNavigationRow)));
    },
  );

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
                              child: TRSettingsGroup(
                                children: [
                                  TRNavigationRow.toggle(
                                    label: const Text('Sync'),
                                    checked: true,
                                    onChanged: disabled ? null : changes.add,
                                  ),
                                  TRNavigationRow.toggle(
                                    leading: const Icon(Icons.backup),
                                    label: const Text('Backups'),
                                    description: const Text('Save a copy'),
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
            final group = tester.getRect(find.byType(TRSettingsGroup));
            final rule = tester.getRect(
              find
                  .descendant(
                    of: find.byType(TRSettingsGroup),
                    matching: find.byType(ColoredBox),
                  )
                  .at(1),
            );
            expect(rule.top, boxes.first.bottom);
            expect(rule.bottom, boxes.last.top);
            expect(rule.left, group.left);
            expect(rule.right, group.right);
            final first = tester.getRect(find.text('Sync'));
            final second = tester.getRect(find.text('Backups'));
            expect(
              direction == TextDirection.ltr ? first.left : first.right,
              direction == TextDirection.ltr ? second.left : second.right,
            );
            expect(group.top, boxes.first.top);
            expect(group.bottom, boxes.last.bottom);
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
          expect(tester.getSize(rows.first).height, 52);
          expect(tester.getSize(rows.last).height, 64);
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
          expect(tester.getSize(rows.last).height, greaterThan(64));
          await tester.tap(rows.first);
          expect(changes, hasLength(3));
        },
      );
    }
  }
}
