import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';
import 'support/geometry.dart';

void main() {
  for (final direction in TextDirection.values) {
    for (final density in TRUiDensity.values) {
      testWidgets(
        'leading drag rail shares space and isolates gestures $direction $density',
        (t) async {
          var edits = 0;
          var moves = 0;
          await t.pumpWidget(
            MaterialApp(
              theme: TinyrackTheme.light(),
              home: Scaffold(
                body: Directionality(
                  textDirection: direction,
                  child: TRUiDensityScope(
                    density: density,
                    child: ReorderableListView.builder(
                      buildDefaultDragHandles: false,
                      itemCount: 2,
                      onReorderItem: (a, b) => moves++,
                      itemBuilder: (context, i) => TRNavigationRow(
                        key: ValueKey(i),
                        label: Text('Message $i'),
                        description: const Text('Pending'),
                        compact: true,
                        alignToControl: true,
                        selected: i == 1,
                        onPressed: () => edits++,
                        reorderHandle: (
                          index: i,
                          label: 'Move $i',
                          uiSize: TRUiDensityScope.secondaryActionSize(context),
                        ),
                        trailing: TRIconButton(
                          label: 'Options',
                          icon: const Icon(LucideIcons.ellipsis),
                          onPressed: () {},
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          final handle = find.byType(ReorderableDragStartListener).first;
          final r = t.getRect(find.byKey(const ValueKey(0)));
          final h = t.getRect(handle);
          final text = t.getRect(find.text('Message 0'));
          expectVerticallyCentered(
            r,
            t.getRect(find.byIcon(LucideIcons.gripVertical).first),
          );
          expect(h.height, r.height);
          expect(h.width, t.getSize(find.byType(TRIconButton).first).width);
          expect(
            direction == TextDirection.ltr
                ? text.left - h.right
                : h.left - text.right,
            closeTo(0, .1),
          );
          await t.tap(handle);
          await t.pumpAndSettle();
          expect(edits, 0);
          await t.tap(find.text('Message 0'));
          await t.pumpAndSettle();
          expect(edits, 1);
          await t.timedDrag(
            handle,
            Offset(0, r.height + 8),
            const Duration(milliseconds: 400),
          );
          await t.pumpAndSettle();
          expect(moves, 1);
          expect(edits, 1);
        },
      );
    }
  }
}
