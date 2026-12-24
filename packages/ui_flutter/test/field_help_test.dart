import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

import 'support/geometry.dart';

void main() {
  for (final density in TRUiDensity.values) {
    for (final direction in TextDirection.values) {
      for (final scale in [1.0, 1.4]) {
        testWidgets(
          'reserved error leaves the next field and submit stable $density $direction $scale',
          (t) async {
            Future<void> show(String? error) async {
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
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                TRTextField(
                                  label: 'Password',
                                  obscureText: true,
                                  reserveErrorSpace: true,
                                  errorText: error,
                                ),
                                const TRTextField(label: 'Device'),
                                TRButton(
                                  onPressed: () {},
                                  child: const Text('Submit'),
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
            }

            List<Rect> boxes() => [
              for (final f in [
                find.byType(EditableText).first,
                find.text('Device'),
                find.byType(TRButton),
              ])
                t.getRect(f),
            ];
            await show(null);
            final rest = boxes();
            await show('Invalid');
            expect(boxes(), rest);
            expect(find.text('Invalid'), findsOneWidget);
            await show('Invalid input. ' * 8);
            expect(boxes().last.top, greaterThan(rest.last.top));
            expectNoSurfaceOverlap(boxes());
            await show(null);
            expect(boxes(), rest);
          },
        );
        testWidgets('Field help: $density $direction $scale', (t) async {
          final focus = FocusNode();
          addTearDown(focus.dispose);
          final toggles = <bool>[];
          Future<void> show({
            bool help = true,
            bool hint = true,
            String? error,
          }) async {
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
                        child: TRTextField(
                          focusNode: focus,
                          label: 'Workspace',
                          prefix: const Text('@'),
                          initialValue: 'sample',
                          helperText: hint ? 'Enter a name' : null,
                          errorText: error,
                          help: help
                              ? TRDisclosureButton(
                                  label: const Text('Naming rules'),
                                  content: const Text('Use lowercase letters.'),
                                  onOpenChange: toggles.add,
                                )
                              : null,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
            await t.pumpAndSettle();
          }

          Rect text(String value) => t.getRect(find.text(value));
          double start(Rect r) =>
              direction == TextDirection.rtl ? r.right : r.left;
          List<Rect> editor() => [
            t.getRect(find.byType(TextFormField)),
            text('@'),
            t.getRect(find.byType(EditableText)),
          ];
          await show(hint: false);
          final fieldSize = t.getSize(find.byType(TRTextField));
          final inputBounds = editor();
          final helpStart = text('Naming rules').top;
          await show(hint: false, error: 'Required');
          expect(t.getSize(find.byType(TRTextField)), fieldSize);
          expect(editor(), inputBounds);
          expect(text('Required').top, lessThan(helpStart));
          await show(help: false);
          final baseline = editor();
          final helper = text('Enter a name');
          await show();
          expect(text('Enter a name'), helper);
          double check(String message) {
            expect(editor(), baseline);
            expect(focus.hasFocus, isFalse);
            expect(t.testTextInput.isVisible, isFalse);
            final support = text(message);
            final trigger = t.getRect(find.byType(TRDisclosureButton));
            expectNoSurfaceOverlap([baseline.first, support, trigger]);
            expect(start(support), start(baseline.first));
            expect(start(text('Naming rules')), start(support));
            final gap = trigger.top - support.bottom;
            expect(gap, lessThan(support.top - baseline.first.bottom));
            return gap;
          }

          final gap = check('Enter a name');
          await t.tap(find.text('Naming rules'));
          await t.pumpAndSettle();
          expect(toggles, [true]);
          expect(start(text('Use lowercase letters.')), start(helper));
          expectEqualGaps([gap, check('Enter a name')]);
          await show(error: 'Already taken');
          expect(find.text('Enter a name'), findsNothing);
          expect(find.text('Use lowercase letters.'), findsOneWidget);
          expectEqualGaps([gap, check('Already taken')]);
          await t.tap(find.text('Naming rules'));
          await t.pumpAndSettle();
          expect(toggles, [true, false]);
          expectEqualGaps([gap, check('Already taken')]);
        });
      }
    }
  }
}
