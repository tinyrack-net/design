import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

import 'support/geometry.dart';

Widget app(Widget composer, [TextDirection direction = TextDirection.ltr]) =>
    MaterialApp(
      theme: TinyrackTheme.dark(),
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 320,
            child: Directionality(
              textDirection: direction,
              child: TRUiDensityScope(
                density: TRUiDensity.comfortable,
                child: composer,
              ),
            ),
          ),
        ),
      ),
    );

void main() {
  testWidgets('busy without stop is not announced as Send', (tester) async {
    await tester.pumpWidget(
      app(TRChatComposer(adaptive: true, running: true, onSend: (_) {})),
    );
    expect(find.bySemanticsLabel('Send'), findsNothing);
    expect(find.bySemanticsLabel('Loading'), findsOneWidget);
  });
  for (final direction in TextDirection.values) {
    testWidgets(
      'adaptive 48 target preserves frame and neighbors $direction',
      (tester) async {
        final calls = <String>[];
        for (final expanded in [false, true]) {
          await tester.pumpWidget(
            app(
              TRChatComposer(
                adaptive: true,
                expanded: expanded,
                running: expanded,
                canSendEmpty: true,
                onSend: (_) => calls.add('send'),
                onStop: () => calls.add('stop'),
                leading: TRIconButton(
                  label: 'Add',
                  icon: const Icon(Icons.add),
                  onPressed: () {},
                ),
                accessory: const TRChatUsageMeter(value: .3, label: 'Context'),
                secondaryAction: TRIconButton(
                  label: 'Next',
                  icon: const Icon(Icons.more_horiz),
                  onPressed: () => calls.add('next'),
                ),
              ),
              direction,
            ),
          );
          await tester.pumpAndSettle();
          final frame = tester.getRect(find.byType(TRChatComposer));
          final target = find.byType(TRIconButton).last;
          final face = tester.getRect(
            find
                .descendant(
                  of: target,
                  matching: find.byWidgetPredicate(
                    (w) =>
                        w is AnimatedContainer && w.decoration is BoxDecoration,
                  ),
                )
                .first,
          );
          expect(tester.getRect(target), face.inflate(4));
          expect(
            tester
                .getSemantics(find.bySemanticsLabel(expanded ? 'Stop' : 'Send'))
                .rect
                .size,
            const Size.square(48),
          );
          final adjacent = tester.getRect(find.byType(TRIconButton).at(2));
          final editor = tester.getRect(find.byType(TRTextField));
          final targets = [
            for (var i = 0; i < 4; i++)
              tester.getRect(find.byType(TRIconButton).at(i)),
          ]..sort((a, b) => a.left.compareTo(b.left));
          for (final (index, hit) in targets.indexed) {
            expect(hit.size, const Size.square(48));
            expectVerticallyCentered(face, hit);
            expect(hit.overlaps(editor), isFalse);
            if (index > 0) expect(hit.overlaps(targets[index - 1]), isFalse);
          }
          final ltr = direction == TextDirection.ltr;
          expect(frame.size, Size(320, expanded ? 102 : 58));
          expect(editor.size, Size(expanded ? 302 : 118, 40));
          expect(face.size, const Size.square(40));
          expectEqualGaps([
            frame.bottom - face.bottom,
            ltr ? frame.right - face.right : face.left - frame.left,
          ]);
          expectVerticallyCentered(face, adjacent);
          expect(face.inflate(4).overlaps(adjacent), isFalse);
          expect(face.inflate(4).overlaps(editor), isFalse);
          await tester.tapAt(adjacent.center + Offset(ltr ? 19 : -19, 0));
          expect(calls.removeLast(), 'next');
          await tester.tapAt(face.center);
          expect(calls.removeLast(), expanded ? 'stop' : 'send');
          await tester.tapAt(face.center + Offset(ltr ? 24.5 : -24.5, 0));
          expect(calls, isEmpty);
          for (final x in [-23.5, 23.5]) {
            for (final y in [-23.5, 23.5]) {
              await tester.tapAt(face.center + Offset(x, y));
              expect(calls, [expanded ? 'stop' : 'send']);
              calls.clear();
            }
          }
        }
      },
      variant: TargetPlatformVariant({
        TargetPlatform.android,
        TargetPlatform.iOS,
      }),
    );
  }
  testWidgets('tight expanded row leaves the leading target intact', (
    tester,
  ) async {
    final calls = <String>[];
    await tester.pumpWidget(
      app(
        Center(
          child: SizedBox(
            width: 100,
            child: TRChatComposer(
              adaptive: true,
              canSendEmpty: true,
              onSend: (_) => calls.add('send'),
              leading: TRIconButton(
                label: 'Add',
                icon: const Icon(Icons.add),
                onPressed: () => calls.add('add'),
              ),
            ),
          ),
        ),
      ),
    );
    final add = tester.getRect(find.byType(TRIconButton).first);
    final send = tester.getRect(find.byType(TRIconButton).last);
    expect(send.left - add.right, 2);
    await tester.tapAt(add.centerRight - const Offset(1, 0));
    await tester.tapAt(send.center);
    expect(calls, ['add', 'send']);
  });
}
