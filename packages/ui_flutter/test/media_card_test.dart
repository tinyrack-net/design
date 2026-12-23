import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';
import 'support/geometry.dart';

void main() {
  for (final theme in [TinyrackTheme.light(), TinyrackTheme.dark()]) {
    for (final direction in TextDirection.values) {
      testWidgets(
        'media corner shares border center ${theme.brightness} $direction',
        (t) async {
          Rect? initial;
          for (final focused in [false, true]) {
            await t.pumpWidget(
              MaterialApp(
                theme: theme,
                home: Scaffold(
                  body: Directionality(
                    textDirection: direction,
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        spacing: TRLayoutGap.group,
                        children: [
                          const Text('Before'),
                          TRCard.media(
                            focused: focused,
                            child: const SizedBox(width: 180, height: 100),
                          ),
                          const Text('After'),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
            final card = find.byType(TRCard);
            final frame = t.getRect(card);
            initial ??= frame;
            expect(frame, initial);
            final clip = find.descendant(
              of: card,
              matching: find.byType(ClipRRect),
            );
            final inside = t.getRect(clip);
            final radius = t
                .widget<ClipRRect>(clip)
                .borderRadius
                .resolve(direction)
                .topLeft;
            expect(
              inside.left + radius.x,
              closeTo(frame.left + TRRadii.large.x, .001),
            );
            expect(
              inside.top + radius.y,
              closeTo(frame.top + TRRadii.large.y, .001),
            );
            expectEqualGaps([
              frame.top - t.getBottomLeft(find.text('Before')).dy,
              t.getTopLeft(find.text('After')).dy - frame.bottom,
            ]);
          }
        },
      );
    }
  }
}
