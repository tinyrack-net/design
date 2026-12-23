import 'dart:ui' show PointerDeviceKind;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

double contrast(Color a, Color b) {
  final ratio = (a.computeLuminance() + .05) / (b.computeLuminance() + .05);
  return ratio < 1 ? 1 / ratio : ratio;
}

void main() {
  for (final theme in [TinyrackTheme.light(), TinyrackTheme.dark()]) {
    final colors = theme.extension<TinyrackThemeData>()!;
    Widget host(Widget child) => MaterialApp(
      theme: theme,
      home: Scaffold(body: Center(child: child)),
    );
    for (final appearance in [TRAppearance.ghost, TRAppearance.outline]) {
      testWidgets('active $appearance text contrast ${theme.brightness}', (
        t,
      ) async {
        final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer();
        addTearDown(mouse.removePointer);
        for (final intent in TRIntent.values) {
          await t.pumpWidget(
            host(
              TRButton(
                intent: intent,
                appearance: appearance,
                onPressed: () {},
                child: const Text('Command'),
              ),
            ),
          );
          await t.pumpAndSettle();
          final button = find.byType(TRButton);
          final center = t.getCenter(button);
          void check(String state) {
            final text = DefaultTextStyle.of(
              t.element(find.text('Command')),
            ).style.color!;
            final decoration = t
                .widgetList<AnimatedContainer>(
                  find.descendant(
                    of: button,
                    matching: find.byType(AnimatedContainer),
                  ),
                )
                .map((w) => w.decoration)
                .whereType<BoxDecoration>()
                .first;
            final fill = Color.alphaBlend(decoration.color!, colors.surface);
            expect(
              contrast(text, fill),
              greaterThanOrEqualTo(4.5),
              reason: '$intent $state $text on $fill',
            );
          }

          check('rest');
          await mouse.moveTo(center);
          await t.pumpAndSettle();
          check('hover');
          await mouse.down(center);
          await t.pumpAndSettle();
          check('press');
          await mouse.up();
          await mouse.moveTo(Offset.zero);
          await t.pumpAndSettle();
        }
      });
    }
    testWidgets('select placeholder contrast ${theme.brightness}', (t) async {
      await t.pumpWidget(
        host(
          const TRSelect<String>(
            placeholder: 'Choose',
            items: [TRSelectItem(value: 'a', label: 'Alpha')],
          ),
        ),
      );
      final style = t.widget<TextButton>(find.byType(TextButton)).style!;
      final text = t.widget<Text>(find.text('Choose')).style!.color!;
      for (final states in [
        <WidgetState>{},
        {WidgetState.hovered},
        {WidgetState.pressed},
      ]) {
        expect(
          contrast(text, style.backgroundColor!.resolve(states)!),
          greaterThanOrEqualTo(4.5),
          reason: '$states',
        );
      }
    });
  }
}
