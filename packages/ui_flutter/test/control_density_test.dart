import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

import 'support/geometry.dart';

Widget app(
  Widget child, {
  TRUiDensity density = TRUiDensity.comfortable,
  TRUiSize? size,
  TextDirection direction = TextDirection.ltr,
  double scale = 1,
}) => MaterialApp(
  theme: TinyrackTheme.light(),
  home: Scaffold(
    body: Center(
      child: Directionality(
        textDirection: direction,
        child: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: TRUiDensityScope(
            density: density,
            controlSize: size,
            child: child,
          ),
        ),
      ),
    ),
  ),
);

Finder face(Finder control) => find
    .descendant(
      of: control,
      matching: find.byWidgetPredicate(
        (w) => w is AnimatedContainer && w.decoration != null,
      ),
    )
    .first;

void main() {
  for (final direction in TextDirection.values) {
    testWidgets(
      'compact visuals retain distinct comfortable edge taps $direction',
      (t) async {
        final calls = <String>[];
        await t.pumpWidget(
          app(
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: TRSpacing.small,
              children: [
                TRCheckbox(
                  uiSize: TRUiSize.md,
                  semanticLabel: 'Select',
                  onCheckedChange: (_) => calls.add('check'),
                ),
                TRRadioGroup(
                  onValueChange: calls.add,
                  children: const [TRRadio(value: 'radio')],
                ),
                TRSwitch(onCheckedChange: (_) => calls.add('switch')),
                TRButton(
                  uiSize: TRUiSize.md,
                  onPressed: () => calls.add('text'),
                  child: const Text('Go'),
                ),
                TRIconButton(
                  uiSize: TRUiSize.md,
                  label: 'Add',
                  icon: const Icon(Icons.add),
                  onPressed: () => calls.add('icon'),
                ),
              ],
            ),
            direction: direction,
            size: TRUiSize.md,
          ),
        );
        final controls = [
          find.byType(TRCheckbox),
          find.byType(TRRadio),
          find.byType(TRSwitch),
          find.widgetWithText(TRButton, 'Go'),
          find.byType(TRIconButton),
        ];
        final rects = controls.map(t.getRect).toList()
          ..sort((a, b) => a.left.compareTo(b.left));
        expectEqualGaps([
          for (var i = 1; i < rects.length; i++)
            rects[i].left - rects[i - 1].right,
        ]);
        for (final (i, control) in controls.indexed) {
          final hit = t.getRect(control);
          final ink = t.getRect(face(control));
          expect(hit.shortestSide, greaterThanOrEqualTo(48));
          expect(ink.height, [12, 12, 18, 32, 32][i]);
          expectVerticallyCentered(hit, ink);
          await t.tapAt(hit.topLeft + const Offset(2, 2));
          await t.pumpAndSettle();
          expect(t.getRect(control), hit);
        }
        expect(calls, ['check', 'radio', 'switch', 'text', 'icon']);
        expect(
          t.getSemantics(find.bySemanticsLabel('Add')).rect.size,
          const Size.square(48),
        );
      },
    );
    testWidgets('labelled radios share one full target per option $direction', (
      t,
    ) async {
      String? selected;
      await t.pumpWidget(
        app(
          TRRadioGroup(
            onValueChange: (value) => selected = value,
            children: const [
              TRRadio(value: 'one', autofocus: true, label: TRText('One')),
              TRRadio(value: 'two', label: TRText('Two')),
            ],
          ),
          direction: direction,
          scale: 1.5,
        ),
      );
      final options = find.byType(TRRadio);
      final hits = [t.getRect(options.first), t.getRect(options.last)];
      expectNoSurfaceOverlap(hits);
      for (final hit in hits) {
        expect(hit.height, greaterThanOrEqualTo(48));
      }
      await t.tapAt(hits.first.bottomRight - const Offset(2, 2));
      await t.pumpAndSettle();
      expect(selected, 'one');
      await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await t.pumpAndSettle();
      expect(selected, 'two');
    });
  }
  testWidgets(
    'compact icon respects parent bounds and keeps focus and hover faces centered',
    (t) async {
      final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer();
      addTearDown(mouse.removePointer);
      for (final extent in [32.0, 40.0, 48.0]) {
        await t.pumpWidget(
          app(
            SizedBox.square(
              dimension: extent,
              child: TRIconButton(
                autofocus: true,
                uiSize: TRUiSize.md,
                icon: const Icon(Icons.add),
                label: 'New',
                onPressed: () {},
              ),
            ),
          ),
        );
        final icon = find.byType(TRIconButton);
        await mouse.moveTo(t.getCenter(icon));
        await t.pumpAndSettle();
        expect(t.getSize(icon), Size.square(extent));
        expect(t.getSize(face(icon)), const Size.square(32));
        expect(t.getCenter(face(icon)), t.getCenter(icon));
      }
    },
  );
  for (final density in TRUiDensity.values) {
    testWidgets('default and explicit display and glyph sizes $density', (
      t,
    ) async {
      final comfortable = density == TRUiDensity.comfortable;
      await t.pumpWidget(
        app(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const TRAvatar(),
              const TRAvatar(uiSize: TRVisualSize.sm),
              const TRSpinner(value: .5),
              const TRSpinner(value: .5, uiSize: TRVisualSize.sm),
              const TRBadge(child: Icon(Icons.check)),
              TRIconButton(
                icon: const Icon(Icons.add),
                label: 'New',
                onPressed: () {},
              ),
              TRButton(
                leading: const Icon(Icons.remove),
                onPressed: () {},
                child: const Text('Remove'),
              ),
              const TRCheckbox(),
            ],
          ),
          density: density,
        ),
      );
      expect(
        t.getSize(find.byType(TRAvatar).first),
        Size.square(comfortable ? 48 : 32),
      );
      expect(t.getSize(find.byType(TRAvatar).last), const Size.square(28));
      expect(
        t.getSize(find.byType(TRSpinner).first),
        Size.square(comfortable ? 24 : 16),
      );
      expect(t.getSize(find.byType(TRSpinner).last), const Size.square(12));
      expect(
        t.getSize(face(find.byType(TRCheckbox))),
        Size.square(comfortable ? 20 : 12),
      );
      for (final icon in [
        Icons.add,
        Icons.remove,
        if (comfortable) Icons.check,
      ]) {
        expect(
          t.getSize(find.byIcon(icon)),
          Size.square(comfortable ? 20 : 16),
        );
      }
    });
  }
}
