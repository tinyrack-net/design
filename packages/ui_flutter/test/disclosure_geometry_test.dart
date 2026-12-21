import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'support/geometry.dart';

void main() {
  for (final direction in TextDirection.values) {
    testWidgets('Disclosure header and content align in a list ($direction)', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: TinyrackTheme.light(),
          home: Scaffold(
            body: Directionality(
              textDirection: direction,
              child: const TRListCard(
                children: [
                  TRCollapsible(
                    embedded: true,
                    trigger: Text('Title'),
                    content: Text('Body'),
                  ),
                  Text('Peer'),
                ],
              ),
            ),
          ),
        ),
      );
      final row = find.byType(TRCollapsible);
      final header = tester.getRect(row);
      final title = tester.getRect(find.text('Title'));
      expect(header.height, 56);
      expectEqualGaps([title.top - header.top, header.bottom - title.bottom]);
      expect(
        tester.getCenter(find.byIcon(LucideIcons.chevronDown)).dy,
        title.center.dy,
      );
      final surface = find.descendant(
        of: row,
        matching: find.byType(AnimatedContainer),
      );
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(title.center);
      await tester.pumpAndSettle();
      final hover = tester.getRect(surface);
      final card = tester.getRect(find.byType(TRListCard));
      expectEqualGaps([header.left - hover.left, hover.right - header.right]);
      expectEqualGaps([hover.left - card.left, card.right - hover.right]);
      expect(hover.top, header.top);
      expect(hover.bottom, header.bottom);
      expect(tester.getRect(find.text('Title')), title);
      await mouse.removePointer();
      await tester.tap(find.text('Title'));
      await tester.pumpAndSettle();
      final body = tester.getRect(find.text('Body'));
      expect(tester.getRect(find.text('Title')), title);
      expect(body.left, tester.getRect(find.text('Peer')).left);
      expect(body.right, tester.getRect(find.text('Peer')).right);
      expectEqualGaps([
        body.top - header.bottom,
        tester.getRect(row).bottom - body.bottom,
      ]);
    });
  }

  for (final density in TRUiDensity.values) {
    testWidgets('Stacked headers keep equal rails at $density and large type', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: TinyrackTheme.light(),
          home: Scaffold(
            body: TRUiDensityScope(
              density: density,
              child: const MediaQuery(
                data: MediaQueryData(textScaler: TextScaler.linear(1.5)),
                child: Column(
                  children: [
                    TRAccordion(
                      items: [
                        TRAccordionItem(
                          value: 'first',
                          trigger: Text('First'),
                          content: Text('Content'),
                        ),
                        TRAccordionItem(
                          value: 'next',
                          trigger: Text('Next'),
                          content: Text('Other'),
                        ),
                      ],
                    ),
                    TRCollapsible(
                      trigger: Text('Title'),
                      description: Text('Subtitle'),
                      content: Text('Details'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      final first = tester.getRect(find.text('First'));
      final next = tester.getRect(find.text('Next'));
      final title = tester.getRect(find.text('Title'));
      final subtitle = tester.getRect(find.text('Subtitle'));
      final row = tester.getRect(find.byType(TRCollapsible));
      expectEqualGaps([
        first.top - tester.getRect(find.byType(TRAccordion)).top,
        (next.top - first.bottom) / 2,
      ]);
      expectEqualGaps([title.top - row.top, row.bottom - subtitle.bottom]);
      expect(title.left, first.left);
      expect(subtitle.left, first.left);
      expect(subtitle.height, lessThan(title.height));
      await tester.tapAt(first.topCenter - const Offset(0, 10));
      await tester.pumpAndSettle();
      expect(find.text('Content'), findsOneWidget);
      expect(tester.getRect(find.text('First')), first);
    });
  }
  for (final width in [390.0, 1280.0]) {
    testWidgets('Chat target and detail rail at $width', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: TinyrackTheme.light(),
          home: Scaffold(
            body: MediaQuery(
              data: MediaQueryData(size: Size(width, 800)),
              child: const TRChatToolDisclosure(
                compact: true,
                icon: LucideIcons.terminal,
                label: 'Run',
                status: TRChatToolStatus.succeeded,
                statusLabel: 'Done',
                details: Text('Result'),
              ),
            ),
          ),
        ),
      );
      final row = find.byType(TRChatToolDisclosure);
      final header = tester.getRect(row);
      final label = tester.getRect(find.text('Run'));
      expect(header.height, width < 600 ? 48 : 40);
      final feedback = tester.getRect(
        find.descendant(of: row, matching: find.byType(AnimatedContainer)),
      );
      expectEqualGaps([
        header.left - feedback.left,
        feedback.right - header.right,
      ]);
      expectEqualGaps([label.top - header.top, header.bottom - label.bottom]);
      await tester.tap(find.text('Run'));
      await tester.pumpAndSettle();
      final details = tester.getRect(find.text('Result'));
      expect(details.left, label.left);
      expect(tester.getRect(row).bottom - details.bottom, 12);
    });
  }
}
