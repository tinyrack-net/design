import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

import '../../support/geometry.dart';

void main() {
  for (final dir in TextDirection.values) {
    for (final density in TRUiDensity.values) {
      testWidgets('Request actions share the title rail $dir $density', (
        t,
      ) async {
        var taps = 0;
        Widget action(IconData icon) => TRIconButton(
          label: 'Action',
          appearance: TRAppearance.ghost,
          icon: Icon(icon),
          onPressed: () => taps++,
        );
        await t.pumpWidget(
          MaterialApp(
            theme: TinyrackTheme.light(),
            home: Scaffold(
              body: Directionality(
                textDirection: dir,
                child: TRUiDensityScope(
                  density: density,
                  child: SizedBox(
                    width: 360,
                    child: TRChatRequestCard(
                      icon: Icons.info,
                      title: 'Title',
                      secondaryActions: [action(Icons.skip_next)],
                      actions: [action(Icons.done)],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        final frame = t.getRect(find.byType(TRChatRequestCard));
        final title = t.getRect(find.text('Title'));
        final start = t.getRect(find.byIcon(Icons.skip_next));
        final end = t.getRect(find.byIcon(Icons.done));
        final (left, right) = dir == TextDirection.ltr
            ? (start, end)
            : (end, start);
        final target = t.getRect(find.byType(TRIconButton).first);
        final inset = (target.width - start.width) / 2;
        expectEqualGaps([left.left - frame.left, frame.right - right.right]);
        expect(
          left.left - frame.left,
          closeTo(math.max(inset, title.left - frame.left), .01),
        );

        await t.tapAt(target.centerLeft + const Offset(1, 0));
        expect(taps, 1);
      });
    }
  }
}
