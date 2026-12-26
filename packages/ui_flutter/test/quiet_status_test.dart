import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/src/generated/tokens.g.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

double _contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return x > y ? (x + .05) / (y + .05) : (y + .05) / (x + .05);
}

void main() {
  for (final dark in [false, true]) {
    testWidgets('status surfaces stay quiet and readable, dark: $dark', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: dark ? TinyrackTheme.dark() : TinyrackTheme.light(),
          home: Scaffold(
            body: Column(
              children: [
                for (final v in TRStatusVariant.values) ...[
                  TRBadge(key: ValueKey(v), variant: v, child: Text(v.name)),
                  TRAlert(
                    key: ValueKey('alert-${v.name}'),
                    variant: v,
                    title: const Text('Title'),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
      final colors = tester.element(find.byType(Column).first).tinyrackTheme;
      BoxDecoration decoration(Key key) =>
          tester
                  .widget<DecoratedBox>(
                    find
                        .descendant(
                          of: find.byKey(key),
                          matching: find.byType(DecoratedBox),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration;
      for (final v in TRStatusVariant.values) {
        final badge = decoration(ValueKey(v));
        expect(badge.border, isNull);
        expect(
          badge.borderRadius,
          const BorderRadius.all(Radius.circular(TRGeneratedRadii.sm)),
        );
        final ink = tester
            .renderObject<RenderParagraph>(find.text(v.name))
            .text
            .style!
            .color!;
        expect(_contrast(ink, badge.color!), greaterThanOrEqualTo(4.5));
        final alert = decoration(ValueKey('alert-${v.name}'));
        expect((alert.border! as Border).top.color, colors.border);
      }
    });
  }

  test('neutral action steps are distinct and keep readable labels', () {
    for (final c in [TRGeneratedColors.light, TRGeneratedColors.dark]) {
      final fills = [
        c.actionNeutral,
        c.actionNeutralHover,
        c.actionNeutralPressed,
      ];
      expect({c.surface, ...fills}, hasLength(4));
      for (final fill in fills) {
        expect(_contrast(c.text, fill), greaterThanOrEqualTo(4.5));
      }
    }
  });
}
