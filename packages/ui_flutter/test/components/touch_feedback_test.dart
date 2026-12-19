import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

void main() {
  final theme = TinyrackTheme.light();
  final colors = theme.extension<TinyrackThemeData>()!;
  Widget host(Widget child) => MaterialApp(
    theme: theme,
    home: Scaffold(body: Center(child: child)),
  );
  for (final appearance in TRFieldAppearance.values) {
    testWidgets(
      'select $appearance paints before release and opens only on tap',
      (tester) async {
        await tester.pumpWidget(
          host(
            TRSelect<String>(
              appearance: appearance,
              presentation: const TRSelectPresentation.sheet(),
              items: const [TRSelectItem(value: 'a', label: 'Alpha')],
            ),
          ),
        );
        final trigger = find.byType(TextButton);
        final rect = tester.getRect(trigger);
        Color? fill() => tester
            .widget<Material>(
              find
                  .descendant(of: trigger, matching: find.byType(Material))
                  .first,
            )
            .color;
        final resting = fill();
        final touch = await tester.startGesture(rect.center);
        await tester.pump();
        expect(fill(), colors.surfacePressed);
        expect(find.text('Alpha'), findsNothing);
        expect(tester.getRect(trigger), rect);
        await touch.cancel();
        await tester.pumpAndSettle();
        expect(fill(), resting);
        expect(find.text('Alpha'), findsNothing);
        final drag = await tester.startGesture(rect.center);
        await tester.pump();
        await drag.moveBy(const Offset(0, 40));
        await tester.pump();
        expect(fill(), resting);
        await drag.cancel();
        await tester.tap(trigger);
        await tester.pumpAndSettle();
        expect(find.text('Alpha'), findsOneWidget);
      },
    );
  }
  testWidgets('artwork keeps its size and cancels a press during scroll', (
    tester,
  ) async {
    var taps = 0;
    const artwork = SizedBox.square(dimension: 80);
    await tester.pumpWidget(
      host(
        ListView(
          children: [
            TRPressTarget(onTap: () => taps++, child: artwork),
            const SizedBox(height: 2000),
          ],
        ),
      ),
    );
    final target = find.byType(TRPressTarget);
    final rect = tester.getRect(target);
    double opacity() => tester
        .widget<AnimatedOpacity>(
          find.descendant(of: target, matching: find.byType(AnimatedOpacity)),
        )
        .opacity;
    final touch = await tester.startGesture(rect.center);
    await tester.pump();
    expect(opacity(), lessThan(1));
    expect(tester.getRect(find.byWidget(artwork)), rect);
    await touch.moveBy(const Offset(0, -30));
    await tester.pump();
    expect(opacity(), 1);
    await touch.up();
    expect(taps, 0);
    await tester.tap(target);
    expect(taps, 1);
  });
  for (final control in const <Widget>[
    TRCheckbox(),
    TRSwitch(),
    TRRadio(value: 'a'),
    TRToggle(child: Text('Pin')),
  ]) {
    testWidgets(
      '${control.runtimeType} shows touch feedback before the tap deadline',
      (tester) async {
        await tester.pumpWidget(host(control));
        final target = find.byWidget(control);
        final rect = tester.getRect(target);
        final pressed = find.descendant(
          of: target,
          matching: find.byWidgetPredicate(
            (w) =>
                w is DecoratedBox &&
                w.decoration is BoxDecoration &&
                (w.decoration as BoxDecoration).color == colors.surfacePressed,
          ),
        );
        expect(pressed, findsNothing);
        final touch = await tester.startGesture(rect.center);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
        expect(pressed, findsWidgets);
        expect(tester.getRect(target), rect);
        await touch.cancel();
        await tester.pumpAndSettle();
        expect(pressed, findsNothing);
      },
    );
  }
}
