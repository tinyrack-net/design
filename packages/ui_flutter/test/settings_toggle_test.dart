import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

import 'support/geometry.dart';

void main() {
  for (final direction in TextDirection.values) {
    for (final density in TRUiDensity.values) {
      testWidgets(
        'settings trailing paint shares the lock edge: $direction $density',
        (t) async {
          var changes = 0;
          await t.pumpWidget(
            MaterialApp(
              theme: TinyrackTheme.light(),
              home: Scaffold(
                body: Directionality(
                  textDirection: direction,
                  child: TRUiDensityScope(
                    density: density,
                    child: TRSettingsGroup(
                      children: [
                        const TRNavigationRow.staticContent(
                          label: Text('Locked'),
                          trailing: TRTooltip(
                            message: 'Read only',
                            child: Icon(Icons.lock),
                          ),
                        ),
                        TRNavigationRow.toggle(
                          label: const Text('Enabled'),
                          checked: true,
                          onChanged: (_) => changes++,
                        ),
                        TRNavigationRow.staticContent(
                          label: const Text('Other'),
                          trailing: TRSwitch(onCheckedChange: (_) => changes++),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
          await t.pumpAndSettle();
          double end(Rect rect) =>
              direction == TextDirection.ltr ? rect.right : rect.left;
          final lock = t.getRect(find.byIcon(Icons.lock));
          final switches = find.byType(TRSwitch);
          for (var i = 0; i < 2; i++) {
            final hit = t.getRect(switches.at(i));
            final track = t.getRect(
              find
                  .descendant(
                    of: switches.at(i),
                    matching: find.byType(AnimatedContainer),
                  )
                  .first,
            );
            expectVerticallyCentered(hit, track);
            expect(end(track), end(lock));
            expect(end(hit), end(track));
            expect(hit.width, greaterThan(track.width));
            await t.tapAt(
              Offset(
                direction == TextDirection.ltr ? hit.left + 1 : hit.right - 1,
                hit.center.dy,
              ),
            );
            await t.pumpAndSettle();
          }
          expect(changes, 2);
        },
      );
    }
  }
  testWidgets(
    'settings fields keep a stable fill and radios own the whole divided row',
    (t) async {
      String? choice;
      await t.pumpWidget(
        MaterialApp(
          theme: TinyrackTheme.dark(),
          home: Scaffold(
            body: ListView(
              children: [
                TRSettingsForm(
                  children: [
                    const TRTextField(label: 'Name', helperText: 'Hint'),
                    const TRTextarea(),
                    TRRadioGroup(
                      onValueChange: (v) => choice = v,
                      children: const [
                        TRRadio(
                          value: 'one',
                          label: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [TRText('One'), TRText('Description')],
                          ),
                        ),
                        TRRadio(value: 'two', label: TRText('Two')),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      final group = t.getRect(find.byType(TRSettingsForm));
      // The row now owns one symmetric inset, not the old standalone 12px
      // outside the input's own padding. Check both edges and the line gaps.
      final name = t.getRect(find.text('Name'));
      final hint = t.getRect(find.text('Hint'));
      final editor = t.getRect(find.byType(EditableText).first);
      final fieldBox = t.getRect(find.byType(TRTextField));
      expect(name.top - group.top, TRSpacing.small);
      expect(fieldBox.bottom - hint.bottom, TRSpacing.small);
      expect(editor.top - name.bottom, TRSpacing.extraSmall);
      expect(hint.top - editor.bottom, TRSpacing.extraSmall);
      final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer();
      addTearDown(mouse.removePointer);
      for (final type in [TRTextField, TRTextarea]) {
        final field = find.byType(type);
        final frame = find
            .descendant(of: field, matching: find.byType(AnimatedContainer))
            .first;
        BoxDecoration box() =>
            t.widget<AnimatedContainer>(frame).decoration! as BoxDecoration;
        void expectFlat() {
          final chrome =
              t.widget<AnimatedContainer>(frame).foregroundDecoration
                  as BoxDecoration? ??
              box();
          expect(box().color, Colors.transparent);
          expect((chrome.border! as Border).top.color, Colors.transparent);
        }

        expectFlat();
        await mouse.moveTo(t.getCenter(field));
        await t.pumpAndSettle();
        expectFlat();
        await t.tap(
          find.descendant(of: field, matching: find.byType(EditableText)),
        );
        await t.pumpAndSettle();
        expectFlat();
      }
      final radios = find.byType(TRRadio);
      final a = t.getRect(radios.first), b = t.getRect(radios.last);
      expect(a.width, group.width);
      expect(b.top - a.bottom, 1);
      final glyph = find
          .descendant(
            of: radios.first,
            matching: find.byType(AnimatedContainer),
          )
          .first;
      expect(
        t.getCenter(glyph).dy,
        closeTo(t.getCenter(find.text('One')).dy, 1),
      );
      final edge = Offset(a.right - 4, a.center.dy);
      await mouse.moveTo(edge);
      await t.pumpAndSettle();
      BoxDecoration fill(Finder radio) =>
          t
                  .widget<Container>(
                    find
                        .descendant(of: radio, matching: find.byType(Container))
                        .first,
                  )
                  .decoration!
              as BoxDecoration;
      expect(
        fill(radios.first).color,
        t.element(radios.first).tinyrackTheme.surfaceHover,
      );
      expect(fill(radios.first).borderRadius, BorderRadius.zero);
      final last = fill(radios.last).borderRadius! as BorderRadius;
      expect(last.topLeft, Radius.zero);
      expect(last.bottomLeft.x, greaterThan(0));
      await t.tapAt(edge);
      await t.pumpAndSettle();
      expect(choice, 'one');
    },
  );
  testWidgets('titled dialog separates the heading from its first control', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        theme: TinyrackTheme.light(),
        home: const Scaffold(
          body: TRDialog(title: Text('Add'), content: Text('Fields')),
        ),
      ),
    );
    expect(
      t.getTopLeft(find.text('Fields')).dy -
          t.getBottomLeft(find.text('Add')).dy,
      greaterThanOrEqualTo(12),
    );
  });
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

  testWidgets('a single settings action owns only its own label and bounds', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        theme: TinyrackTheme.light(),
        home: Scaffold(
          body: ListView(
            children: [
              Column(
                children: [
                  const Text('Connect tools'),
                  TRSettingsGroup(
                    children: [
                      TRNavigationRow(
                        label: const Text('Add server'),
                        description: const Text('None yet'),
                        onPressed: () {},
                      ),
                    ],
                  ),
                  const Text('Local tools'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    final node = t.getSemantics(find.text('Add server'));
    expect(node.label, 'Add server\nNone yet');
    expect(node.rect.size, t.getSize(find.byType(TRNavigationRow)));
  });

  for (final density in TRUiDensity.values) {
    for (final direction in TextDirection.values) {
      testWidgets(
        'mixed settings align fields and open from the label: $density $direction',
        (t) async {
          int? selected;
          for (final scale in [1.0, 2.0]) {
            await t.pumpWidget(
              MaterialApp(
                theme: TinyrackTheme.light(),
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
                          width: 320,
                          child: SingleChildScrollView(
                            child: TRSettingsForm(
                              children: [
                                const TRTextField(
                                  label: 'Name',
                                  initialValue: 'Example',
                                ),
                                TRSelect<int>.controlled(
                                  label: 'Limit',
                                  value: 1,
                                  items: const [
                                    TRSelectItem(value: 1, label: 'One'),
                                    TRSelectItem(value: 2, label: 'Two'),
                                  ],
                                  onValueChange: (v) => selected = v,
                                ),
                                TRNavigationRow.toggle(
                                  label: const Text('Sync'),
                                  checked: true,
                                  onChanged: (_) {},
                                ),
                                const TRTextarea(minLines: 2),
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
            final group = t.getRect(find.byType(TRSettingsForm));
            final select = t.getRect(find.byType(TRSelect<int>));
            final toggle = t.getRect(find.byType(TRNavigationRow));
            final choice = t.getSemantics(find.text('Limit'));
            expect(choice.label, 'Limit\nOne');
            expect(choice.rect.width, closeTo(select.width, .001));
            expect(choice.rect.height, closeTo(select.height, .001));
            expect(select.width, group.width);
            expect(toggle.top - select.bottom, 1);
            expect(select.height, greaterThanOrEqualTo(56 - .001));
            double start(Finder f) => direction == TextDirection.ltr
                ? t.getRect(f).left
                : t.getRect(f).right;
            for (final label in ['Name', 'Limit', 'One']) {
              expect(
                start(find.text(label)),
                closeTo(start(find.text('Sync')), 1),
              );
            }
            expect(t.takeException(), isNull);
            if (scale == 1) {
              await t.tap(find.text('Limit'));
              await t.pumpAndSettle();
              await t.tap(find.text('Two').last);
              await t.pumpAndSettle();
              expect(selected, 2);
            }
          }
        },
      );
    }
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
            final description = tester.getRect(find.text('Save a copy'));
            final blockInset = second.top - boxes.last.top;
            expect(blockInset, greaterThanOrEqualTo(TRSpacing.small - .01));
            if (boxes.last.height > 56) {
              expect(blockInset, closeTo(TRSpacing.small, .01));
            }
            expectVerticallyCentered(
              boxes.last,
              Rect.fromLTRB(
                second.left,
                second.top,
                second.right,
                description.bottom,
              ),
            );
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
          expect(tester.getSize(rows.first).height, 48);
          expect(
            tester.getSize(rows.last).height,
            density == TRUiDensity.comfortable ? 59 : 56,
          );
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
          expect(tester.getSize(rows.last).height, greaterThan(56));
          await tester.tap(rows.first);
          expect(changes, hasLength(3));
        },
      );
    }
  }
}
